import Foundation
import AVFoundation

/// 撮影した写真データを保持する構造体
///
/// カメラで撮影した写真のオリジナル画像データと、
/// Portrait Effects Matte データを一緒に保持します。
///
/// ## 主な用途
///
/// - 撮影データの一元管理
/// - Matte データの有無を判定
/// - プレビュー画面へのデータ受け渡し
///
/// ## 使用例
///
/// ```swift
/// let photoData = CapturedPhotoData(
///     imageData: originalImageData,
///     matteData: matteImageData,
///     matte: portraitEffectsMatte
/// )
///
/// if photoData.hasMatteData {
///     // Matte プレビューを表示
/// }
/// ```
///
/// - Note: Matte データはオプショナルであり、非対応デバイスでは `nil` になります。
struct CapturedPhotoData {
    
    // MARK: - Properties
    
    /// オリジナルの写真データ
    ///
    /// 撮影された元の画像を JPEG または HEIF 形式で保持します。
    let imageData: Data
    
    /// Portrait Effects Matte データ（オプション）
    ///
    /// Portrait Effects Matte が利用可能な場合に設定されます。
    /// グレースケール画像データ（PNG 形式）として保持されます。
    ///
    /// - Note: デバイスが非対応の場合や、Matte が取得できなかった場合は `nil` になります。
    let matteData: Data?
    
    /// AVPortraitEffectsMatte オブジェクト（オプション）
    ///
    /// Portrait Effects Matte の元のオブジェクトを保持します。
    /// これにより、背景合成などの高度な処理が可能になります。
    ///
    /// - Note: Phase 3.5 で追加。背景置き換え機能に必要です。
    let matte: AVPortraitEffectsMatte?
    
    /// Semantic Segmentation Matte の辞書（オプション）
    ///
    /// 髪、肌、歯などの部位ごとのマットデータを保持します。
    /// キーは `AVSemanticSegmentationMatte.MatteType`、値は `AVSemanticSegmentationMatte` です。
    ///
    /// ## 含まれる可能性のあるタイプ
    ///
    /// - `.hair`: 髪のマット
    /// - `.skin`: 肌のマット
    /// - `.teeth`: 歯のマット
    ///
    /// - Note: Phase 3.7 で追加。人物の部位ごとのエフェクト機能に必要です。
    let semanticSegmentationMattes: [AVSemanticSegmentationMatte.MatteType: AVSemanticSegmentationMatte]?
    
    // MARK: - Computed Properties
    
    /// Matte データが利用可能かどうか
    ///
    /// `matte` が `nil` でない場合に `true` を返します。
    ///
    /// ## 使用例
    ///
    /// ```swift
    /// if photoData.hasMatteData {
    ///     // Matte プレビュー UI を表示
    /// }
    /// ```
    ///
    /// - Returns: Matte データが存在する場合は `true`、それ以外は `false`
    var hasMatteData: Bool {
        return matte != nil
    }
    
    /// 髪のマットが利用可能かどうか
    ///
    /// Semantic Segmentation Matte の中に髪のマットが存在する場合に `true` を返します。
    ///
    /// - Returns: 髪のマットが存在する場合は `true`、それ以外は `false`
    var hasHairMatte: Bool {
        return semanticSegmentationMattes?[.hair] != nil
    }
    
    /// 肌のマットが利用可能かどうか
    ///
    /// Semantic Segmentation Matte の中に肌のマットが存在する場合に `true` を返します。
    ///
    /// - Returns: 肌のマットが存在する場合は `true`、それ以外は `false`
    var hasSkinMatte: Bool {
        return semanticSegmentationMattes?[.skin] != nil
    }
    
    /// 歯のマットが利用可能かどうか
    ///
    /// Semantic Segmentation Matte の中に歯のマットが存在する場合に `true` を返します。
    ///
    /// - Returns: 歯のマットが存在する場合は `true`、それ以外は `false`
    var hasTeethMatte: Bool {
        return semanticSegmentationMattes?[.teeth] != nil
    }
}
