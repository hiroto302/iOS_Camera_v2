import AVFoundation
import CoreImage
import UIKit

/// Portrait Effects Matte を画像に変換・処理するユーティリティクラス
///
/// `AVPortraitEffectsMatte` から `UIImage` への変換や、
/// Matte データの可視化、元画像との合成などを提供します。
///
/// ## 主な機能
///
/// - Matte データを UIImage に変換
/// - Matte データをグレースケール画像として可視化
/// - 元画像と Matte を合成して背景を置き換え
///
/// ## 使用例
///
/// ```swift
/// if let matteImage = MatteImageProcessor.visualizeMatte(portraitMatte) {
///     // Matte 画像を表示
/// }
/// ```
///
/// - Note: すべてのメソッドは `static` であり、インスタンス化する必要はありません。
class MatteImageProcessor {
    
    // MARK: - Matte 画像変換
    
    /// AVPortraitEffectsMatte を UIImage に変換
    ///
    /// Portrait Effects Matte の `CVPixelBuffer` を `UIImage` に変換します。
    ///
    /// - Parameter matte: 変換する `AVPortraitEffectsMatte`
    /// - Returns: 変換された `UIImage`、失敗時は `nil`
    ///
    /// ## 処理フロー
    ///
    /// 1. `CVPixelBuffer` から `CIImage` を生成
    /// 2. `CIImage` から `CGImage` に変換
    /// 3. `CGImage` から `UIImage` を生成
    ///
    /// - Note: グレースケール画像（1チャンネル、8ビット）として出力されます。
    static func convertMatteToImage(_ matte: AVPortraitEffectsMatte) -> UIImage? {
        let ciImage = CIImage(cvPixelBuffer: matte.mattingImage)
        return convertCIImageToUIImage(ciImage)
    }
    
    /// Matte データを可視化（グレースケール画像）
    ///
    /// Portrait Effects Matte をグレースケール画像として視覚的に表示します。
    ///
    /// - Parameter matte: 可視化する `AVPortraitEffectsMatte`
    /// - Returns: グレースケールの `UIImage`、失敗時は `nil`
    ///
    /// ## Matte の値の意味
    ///
    /// - **白（255）**: 前景（人物）
    /// - **黒（0）**: 背景
    /// - **グレー**: エッジのグラデーション
    ///
    /// - Note: `convertMatteToImage` と同じ結果を返しますが、可読性のためにエイリアスとして提供されています。
    static func visualizeMatte(_ matte: AVPortraitEffectsMatte) -> UIImage? {
        return convertMatteToImage(matte)
    }
    
    // MARK: - 元画像との合成
    
    /// 元画像と Matte を合成して背景を置き換え
    ///
    /// Portrait Effects Matte を使用して、人物を抽出し、背景を指定した色に置き換えます。
    ///
    /// - Parameters:
    ///   - originalImage: 元の写真
    ///   - matte: Portrait Effects Matte
    ///   - backgroundColor: 背景色（デフォルト: 黒）
    /// - Returns: 合成された `UIImage`、失敗時は `nil`
    ///
    /// ## 処理フロー
    ///
    /// 1. 元画像と Matte を `CIImage` に変換
    /// 2. Matte を元画像のサイズにリサイズ
    /// 3. `CIBlendWithMask` フィルターを使用して合成
    /// 4. 背景色を適用
    ///
    /// ## 使用例
    ///
    /// ```swift
    /// let compositeImage = MatteImageProcessor.compositeImageWithMatte(
    ///     originalImage: photo,
    ///     matte: portraitMatte,
    ///     backgroundColor: .systemBlue
    /// )
    /// ```
    ///
    /// - Note: Matte と元画像のサイズが異なる場合、自動的にリサイズされます。
    static func compositeImageWithMatte(
        originalImage: UIImage,
        matte: AVPortraitEffectsMatte,
        backgroundColor: UIColor = .black
    ) -> UIImage? {
        guard let originalCIImage = CIImage(image: originalImage) else {
            print("❌ Failed to create CIImage from original image")
            return nil
        }
        
        let matteCIImage = CIImage(cvPixelBuffer: matte.mattingImage)
        
        // Matte を元画像のサイズにリサイズ
        let scaleX = originalCIImage.extent.width / matteCIImage.extent.width
        let scaleY = originalCIImage.extent.height / matteCIImage.extent.height
        let resizedMatte = matteCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // 背景色を CIColor に変換
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        backgroundColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let backgroundCIColor = CIColor(red: red, green: green, blue: blue, alpha: alpha)
        
        // 背景色の画像を生成
        let backgroundImage = CIImage(color: backgroundCIColor)
            .cropped(to: originalCIImage.extent)
        
        // CIBlendWithMask を使用して合成
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            print("❌ CIBlendWithMask filter not available")
            return nil
        }
        
        blendFilter.setValue(originalCIImage, forKey: kCIInputImageKey)
        blendFilter.setValue(backgroundImage, forKey: kCIInputBackgroundImageKey)
        blendFilter.setValue(resizedMatte, forKey: kCIInputMaskImageKey)
        
        guard let outputImage = blendFilter.outputImage else {
            print("❌ Failed to generate composite image")
            return nil
        }
        
        return convertCIImageToUIImage(outputImage)
    }
    
    // MARK: - ヘルパーメソッド
    
    /// CIImage を UIImage に変換
    ///
    /// `CIImage` から `UIImage` への変換を行います。
    ///
    /// - Parameter ciImage: 変換する `CIImage`
    /// - Returns: 変換された `UIImage`、失敗時は `nil`
    ///
    /// ## 処理の詳細
    ///
    /// - `CIContext` を使用して `CGImage` に変換
    /// - `CGImage` から `UIImage` を生成
    ///
    /// - Note: この処理は CPU 負荷が高い可能性があるため、バックグラウンドスレッドでの実行を推奨します。
    private static func convertCIImageToUIImage(_ ciImage: CIImage) -> UIImage? {
        let context = CIContext(options: nil)
        
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            print("❌ Failed to create CGImage from CIImage")
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
    
    // MARK: - 人物エフェクト
    
    /// 人物のみをモノクロにする
    ///
    /// Portrait Effects Matte を使用して、人物部分だけをモノクロに変換します。
    /// 背景はカラーのまま残ります。
    ///
    /// - Parameters:
    ///   - originalImage: 元の写真
    ///   - matte: Portrait Effects Matte
    /// - Returns: 人物がモノクロになった画像、失敗時は `nil`
    ///
    /// ## 動作の仕組み
    ///
    /// 1. 元画像全体をモノクロに変換
    /// 2. Matte マスクを使って人物部分だけモノクロを適用
    /// 3. 背景はカラーの元画像を保持
    ///
    /// ## 使用例
    ///
    /// ```swift
    /// let monoImage = MatteImageProcessor.applyMonochromeToSubject(
    ///     originalImage: photo,
    ///     matte: portraitMatte
    /// )
    /// ```
    ///
    /// - Note: `CIPhotoEffectMono` フィルターを使用してモノクロ変換を行います。
    static func applyMonochromeToSubject(
        originalImage: UIImage,
        matte: AVPortraitEffectsMatte
    ) -> UIImage? {
        guard let originalCIImage = CIImage(image: originalImage) else {
            print("❌ Failed to create CIImage from original image")
            return nil
        }
        
        let matteCIImage = CIImage(cvPixelBuffer: matte.mattingImage)
        
        // Matte を元画像のサイズにリサイズ
        let scaleX = originalCIImage.extent.width / matteCIImage.extent.width
        let scaleY = originalCIImage.extent.height / matteCIImage.extent.height
        let resizedMatte = matteCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // モノクロフィルターを適用
        guard let monoFilter = CIFilter(name: "CIPhotoEffectMono") else {
            print("❌ CIPhotoEffectMono filter not available")
            return nil
        }
        monoFilter.setValue(originalCIImage, forKey: kCIInputImageKey)
        
        guard let monoImage = monoFilter.outputImage else {
            print("❌ Failed to generate monochrome image")
            return nil
        }
        
        // CIBlendWithMask を使用して合成
        // 人物部分（白）にモノクロを適用、背景部分（黒）はカラーのまま
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            print("❌ CIBlendWithMask filter not available")
            return nil
        }
        
        blendFilter.setValue(monoImage, forKey: kCIInputImageKey)          // モノクロ画像
        blendFilter.setValue(originalCIImage, forKey: kCIInputBackgroundImageKey) // 元画像（カラー）
        blendFilter.setValue(resizedMatte, forKey: kCIInputMaskImageKey)         // Matteマスク
        
        guard let outputImage = blendFilter.outputImage else {
            print("❌ Failed to blend images")
            return nil
        }
        
        print("✅ Monochrome effect applied to subject")
        return convertCIImageToUIImage(outputImage)
    }
    
    // MARK: - Semantic Segmentation エフェクト（Phase 3.7）
    
    /// 髪の色を変更する
    ///
    /// Semantic Segmentation Matte（髪のマット）を使用して、髪の色だけを変更します。
    ///
    /// - Parameters:
    ///   - originalImage: 元の写真
    ///   - hairMatte: 髪のセマンティックセグメンテーションマット
    ///   - targetColor: 変更後の髪の色（デフォルト: ピンク）
    ///   - intensity: 色の適用強度（0.0〜1.0、デフォルト: 0.7）
    /// - Returns: 髪の色が変更された画像、失敗時は `nil`
    ///
    /// ## 動作の仕組み
    ///
    /// 1. 髪のマットを元画像のサイズにリサイズ
    /// 2. 髪の部分を指定色で塗りつぶした画像を作成
    /// 3. マットを使用して元画像と合成
    /// 4. 強度パラメータで元の色とブレンド
    ///
    /// ## 使用例
    ///
    /// ```swift
    /// let pinkHairImage = MatteImageProcessor.changeHairColor(
    ///     originalImage: photo,
    ///     hairMatte: hairSegmentationMatte,
    ///     targetColor: .systemPink,
    ///     intensity: 0.7
    /// )
    /// ```
    ///
    /// - Note: `CIColorMatrix` フィルターを使用して色変更を行います。
    static func changeHairColor(
        originalImage: UIImage,
        hairMatte: AVSemanticSegmentationMatte,
        targetColor: UIColor = .systemPink,
        intensity: CGFloat = 0.7
    ) -> UIImage? {
        guard let originalCIImage = CIImage(image: originalImage) else {
            print("❌ Failed to create CIImage from original image")
            return nil
        }
        
        let hairMatteCIImage = CIImage(cvPixelBuffer: hairMatte.mattingImage)
        
        // Matte を元画像のサイズにリサイズ
        let scaleX = originalCIImage.extent.width / hairMatteCIImage.extent.width
        let scaleY = originalCIImage.extent.height / hairMatteCIImage.extent.height
        let resizedHairMatte = hairMatteCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // 指定色の画像を生成
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        targetColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let colorCIColor = CIColor(red: red, green: green, blue: blue, alpha: alpha)
        
        let colorImage = CIImage(color: colorCIColor)
            .cropped(to: originalCIImage.extent)
        
        // CIBlendWithMask を使用して髪の部分に色を適用
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            print("❌ CIBlendWithMask filter not available")
            return nil
        }
        
        blendFilter.setValue(colorImage, forKey: kCIInputImageKey)           // 色画像
        blendFilter.setValue(originalCIImage, forKey: kCIInputBackgroundImageKey) // 元画像
        blendFilter.setValue(resizedHairMatte, forKey: kCIInputMaskImageKey)      // 髪マット
        
        guard let coloredHairImage = blendFilter.outputImage else {
            print("❌ Failed to apply color to hair")
            return nil
        }
        
        // 強度パラメータでブレンド（元の色と新しい色の混合）
        guard let dissolveFilter = CIFilter(name: "CIDissolveTransition") else {
            print("❌ CIDissolveTransition filter not available")
            return nil
        }
        
        dissolveFilter.setValue(originalCIImage, forKey: kCIInputImageKey)
        dissolveFilter.setValue(coloredHairImage, forKey: "inputTargetImage")
        dissolveFilter.setValue(NSNumber(value: intensity), forKey: "inputTime")
        
        guard let outputImage = dissolveFilter.outputImage else {
            print("❌ Failed to blend with intensity")
            return nil
        }
        
        print("✅ Hair color changed successfully")
        return convertCIImageToUIImage(outputImage)
    }
    
    /// 肌を明るくする（美肌効果の基本版）
    ///
    /// Semantic Segmentation Matte（肌のマット）を使用して、肌の部分だけを明るくします。
    ///
    /// - Parameters:
    ///   - originalImage: 元の写真
    ///   - skinMatte: 肌のセマンティックセグメンテーションマット
    ///   - brightness: 明るさの調整値（-1.0〜1.0、デフォルト: 0.2）
    /// - Returns: 肌が明るくなった画像、失敗時は `nil`
    ///
    /// ## 動作の仕組み
    ///
    /// 1. 肌のマットを元画像のサイズにリサイズ
    /// 2. `CIColorControls` フィルターで明るさを調整
    /// 3. マットを使用して肌部分だけに適用
    ///
    /// - Note: `brightness` は -1.0（暗い）〜 1.0（明るい）の範囲で指定します。
    static func brightenSkin(
        originalImage: UIImage,
        skinMatte: AVSemanticSegmentationMatte,
        brightness: CGFloat = 0.2
    ) -> UIImage? {
        guard let originalCIImage = CIImage(image: originalImage) else {
            print("❌ Failed to create CIImage from original image")
            return nil
        }
        
        let skinMatteCIImage = CIImage(cvPixelBuffer: skinMatte.mattingImage)
        
        // Matte を元画像のサイズにリサイズ
        let scaleX = originalCIImage.extent.width / skinMatteCIImage.extent.width
        let scaleY = originalCIImage.extent.height / skinMatteCIImage.extent.height
        let resizedSkinMatte = skinMatteCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // 明るさを調整したフィルターを適用
        guard let brightnessFilter = CIFilter(name: "CIColorControls") else {
            print("❌ CIColorControls filter not available")
            return nil
        }
        
        brightnessFilter.setValue(originalCIImage, forKey: kCIInputImageKey)
        brightnessFilter.setValue(NSNumber(value: brightness), forKey: kCIInputBrightnessKey)
        
        guard let brightenedImage = brightnessFilter.outputImage else {
            print("❌ Failed to brighten image")
            return nil
        }
        
        // CIBlendWithMask を使用して肌部分だけに適用
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            print("❌ CIBlendWithMask filter not available")
            return nil
        }
        
        blendFilter.setValue(brightenedImage, forKey: kCIInputImageKey)       // 明るい画像
        blendFilter.setValue(originalCIImage, forKey: kCIInputBackgroundImageKey) // 元画像
        blendFilter.setValue(resizedSkinMatte, forKey: kCIInputMaskImageKey)      // 肌マット
        
        guard let outputImage = blendFilter.outputImage else {
            print("❌ Failed to blend brightened skin")
            return nil
        }
        
        print("✅ Skin brightening applied successfully")
        return convertCIImageToUIImage(outputImage)
    }
    
    /// 歯をホワイトニングする
    ///
    /// Semantic Segmentation Matte（歯のマット）を使用して、歯を白くします。
    ///
    /// - Parameters:
    ///   - originalImage: 元の写真
    ///   - teethMatte: 歯のセマンティックセグメンテーションマット
    ///   - whitening: ホワイトニングの強度（0.0〜1.0、デフォルト: 0.5）
    /// - Returns: 歯が白くなった画像、失敗時は `nil`
    ///
    /// ## 動作の仕組み
    ///
    /// 1. 歯のマットを元画像のサイズにリサイズ
    /// 2. 明るさと彩度を調整して白さを強調
    /// 3. マットを使用して歯部分だけに適用
    ///
    /// - Note: `whitening` は 0.0（変化なし）〜 1.0（最大白さ）の範囲で指定します。
    static func whitenTeeth(
        originalImage: UIImage,
        teethMatte: AVSemanticSegmentationMatte,
        whitening: CGFloat = 0.5
    ) -> UIImage? {
        guard let originalCIImage = CIImage(image: originalImage) else {
            print("❌ Failed to create CIImage from original image")
            return nil
        }
        
        let teethMatteCIImage = CIImage(cvPixelBuffer: teethMatte.mattingImage)
        
        // Matte を元画像のサイズにリサイズ
        let scaleX = originalCIImage.extent.width / teethMatteCIImage.extent.width
        let scaleY = originalCIImage.extent.height / teethMatteCIImage.extent.height
        let resizedTeethMatte = teethMatteCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // 明るさと彩度を調整（白く見えるように）
        guard let colorFilter = CIFilter(name: "CIColorControls") else {
            print("❌ CIColorControls filter not available")
            return nil
        }
        
        colorFilter.setValue(originalCIImage, forKey: kCIInputImageKey)
        colorFilter.setValue(NSNumber(value: whitening * 0.3), forKey: kCIInputBrightnessKey) // 明るく
        colorFilter.setValue(NSNumber(value: 1.0 - whitening * 0.3), forKey: kCIInputSaturationKey) // 彩度を下げる
        
        guard let whitenedImage = colorFilter.outputImage else {
            print("❌ Failed to whiten image")
            return nil
        }
        
        // CIBlendWithMask を使用して歯部分だけに適用
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            print("❌ CIBlendWithMask filter not available")
            return nil
        }
        
        blendFilter.setValue(whitenedImage, forKey: kCIInputImageKey)         // 白い画像
        blendFilter.setValue(originalCIImage, forKey: kCIInputBackgroundImageKey) // 元画像
        blendFilter.setValue(resizedTeethMatte, forKey: kCIInputMaskImageKey)     // 歯マット
        
        guard let outputImage = blendFilter.outputImage else {
            print("❌ Failed to blend whitened teeth")
            return nil
        }
        
        print("✅ Teeth whitening applied successfully")
        return convertCIImageToUIImage(outputImage)
    }
    
    // MARK: - データ変換
    
    /// AVPortraitEffectsMatte を Data 形式に変換
    ///
    /// Matte 画像を PNG 形式の `Data` に変換します。
    ///
    /// - Parameter matte: 変換する `AVPortraitEffectsMatte`
    /// - Returns: PNG 形式の `Data`、失敗時は `nil`
    ///
    /// ## 用途
    ///
    /// - ファイル保存
    /// - ネットワーク送信
    /// - データモデルへの格納
    ///
    /// - Note: PNG 形式で保存されるため、圧縮による品質劣化はありません。
    static func convertMatteToData(_ matte: AVPortraitEffectsMatte) -> Data? {
        guard let image = convertMatteToImage(matte) else {
            print("❌ Failed to convert matte to UIImage")
            return nil
        }
        
        return image.pngData()
    }
}
