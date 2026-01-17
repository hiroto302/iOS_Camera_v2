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
