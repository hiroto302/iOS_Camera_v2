# Portrait Effects Matte 実装タスク

## 🎯 プロジェクトの目的

Portrait Effects Matte を利用したカメラ撮影を実現し、Matte データをプレビュー表示する。

---

## 📋 実装手順

### Phase 1: デバイス対応確認機能の実装

Portrait Effects Matte に対応しているかを確認する機能を実装します。

#### Task 1.1: デバイス対応チェック機能の追加

**ファイル**: `CameraService.swift`

**実装内容**:
```swift
/// Portrait Effects Matte に対応しているかチェックする
func checkPortraitEffectsMatteSupport() -> Bool
```

**詳細**:
- 現在のデバイス (`device`) が Portrait Effects Matte に対応しているか確認
- `output.isPortraitEffectsMatteDeliverySupported` をチェック
- True/False を返す

**対応デバイス**:
- `.builtInDualWideCamera` (背面カメラ)
- `.builtInTrueDepthCamera` (前面カメラ - Face ID搭載デバイス)

**期待される結果**:
- iPadのカメラが対応している場合: `true`
- 非対応の場合: `false`

---

#### Task 1.2: デバイス情報表示UIの追加

**ファイル**: `CustomCameraView.swift`

**実装内容**:
- カメラ起動時に Portrait Effects Matte 対応状況を表示
- デバイス名とカメラタイプを表示
- 対応/非対応を視覚的に表示（アイコンまたはカラー）

**UI配置**:
- トップコントロールの下に情報バナーを追加
- または、設定画面に詳細情報タブを追加

**表示内容例**:
```
✅ Portrait Effects Matte: 対応
📷 デバイス: Dual Wide Camera (背面)
```

または

```
❌ Portrait Effects Matte: 非対応
📷 デバイス: Wide Angle Camera (背面)
```

---

#### Task 1.3: デバイス切り替え時の対応状況更新

**ファイル**: `CameraService.swift`, `CustomCameraView.swift`

**実装内容**:
- カメラ切り替え時に対応状況を再チェック
- UI に反映

**注意点**:
- 前面カメラと背面カメラで対応状況が異なる可能性がある
- デバイスによっては片方のみ対応している

---

### Phase 2: Portrait Effects Matte 撮影機能の実装

#### Task 2.1: セッション設定の有効化

**ファイル**: `CameraService.swift` - `setupCamera()` メソッド

**実装内容**:
既にコメントアウトされているコードを有効化・改良

```swift
// コメントアウトを解除して改良
if output.isDepthDataDeliverySupported {
    session.sessionPreset = .photo
    output.isDepthDataDeliveryEnabled = true
    output.isPortraitEffectsMatteDeliveryEnabled = output.isPortraitEffectsMatteDeliverySupported
    output.enabledSemanticSegmentationMatteTypes = output.availableSemanticSegmentationMatteTypes
}
```

**詳細**:
- `isDepthDataDeliverySupported` をチェック
- Depth Data 配信を有効化
- Portrait Effects Matte 配信を有効化
- Semantic Segmentation Matte も有効化（髪、肌、歯など）

---

#### Task 2.2: 撮影設定の更新

**ファイル**: `CameraService.swift` - `capturePhoto()` メソッド

**実装内容**:
コメントアウトされているコードを有効化

```swift
if self.output.isDepthDataDeliverySupported {
    settings.isPortraitEffectsMatteDeliveryEnabled = true
    settings.isDepthDataDeliveryEnabled = true
    settings.embedsDepthDataInPhoto = true
    settings.embedsPortraitEffectsMatteInPhoto = true
}
```

**注意点**:
- デバイス非対応時はこの設定をスキップ
- エラーハンドリングを追加

---

#### Task 2.3: Matte データの取得

**ファイル**: `CameraView.swift` - `Coordinator` クラス

**実装内容**:
`photoOutput(_:didFinishProcessingPhoto:error:)` デリゲートメソッドを拡張

**現状**:
```swift
func photoOutput(_ output: AVCapturePhotoOutput, 
                didFinishProcessingPhoto photo: AVCapturePhoto, 
                error: Error?) {
    guard let imageData = photo.fileDataRepresentation() else { return }
    parent.didFinishCapturing(imageData)
}
```

**改良後**:
```swift
func photoOutput(_ output: AVCapturePhotoOutput, 
                didFinishProcessingPhoto photo: AVCapturePhoto, 
                error: Error?) {
    // 通常の画像データ
    guard let imageData = photo.fileDataRepresentation() else { return }
    
    // Portrait Effects Matte データの取得
    var matteData: Data? = nil
    if let portraitMatte = photo.portraitEffectsMatte {
        // Matte を画像データに変換
        matteData = convertMatteToImageData(portraitMatte)
    }
    
    // データを渡す（構造体またはタプルで渡す）
    parent.didFinishCapturing(imageData, matteData)
}
```

---

### Phase 3: Matte データのプレビュー表示

#### Task 3.1: Matte データ変換ユーティリティの作成

**新規ファイル**: `MatteImageProcessor.swift`

**実装内容**:
```swift
import AVFoundation
import CoreImage
import UIKit

/// Portrait Effects Matte を画像に変換するユーティリティクラス
class MatteImageProcessor {
    
    /// AVPortraitEffectsMatte を UIImage に変換
    static func convertMatteToImage(_ matte: AVPortraitEffectsMatte) -> UIImage?
    
    /// Matte データを可視化（グレースケール画像）
    static func visualizeMatte(_ matte: AVPortraitEffectsMatte) -> UIImage?
    
    /// 元画像と Matte を合成
    static func compositeImageWithMatte(
        originalImage: UIImage, 
        matte: AVPortraitEffectsMatte,
        backgroundColor: UIColor = .black
    ) -> UIImage?
}
```

**詳細**:
- `AVPortraitEffectsMatte` から `CVPixelBuffer` を取得
- `CIImage` に変換
- グレースケール画像として可視化
- オプション: 元画像と合成して背景を置き換え

---

#### Task 3.2: データモデルの更新

**新規ファイル**: `CapturedPhotoData.swift`

**実装内容**:


#### Task 3.3: プレビュー画面の拡張

**ファイル**: `OutputPhotoView.swift`

**実装内容**:
- タブまたはスイッチで「元画像」と「Matte」を切り替え表示
- Matte がない場合は切り替えUIを非表示

**UI構成案**:
```swift
struct OutputPhotoView: View {
    let photoData: CapturedPhotoData
    @State private var showingMatte = false
    
    var body: some View {
        VStack {
            // 画像表示
            if showingMatte, let matteData = photoData.matteData {
                Image(uiImage: UIImage(data: matteData)!)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(uiImage: UIImage(data: photoData.imageData)!)
                    .resizable()
                    .scaledToFit()
            }
            
            // 切り替えボタン（Matte がある場合のみ）
            if photoData.hasMatteData {
                Toggle("Matte を表示", isOn: $showingMatte)
                    .padding()
            }
            
            // 既存のボタン群
            HStack {
                // Retake, Save ボタンなど
            }
        }
    }
}
```

---

#### Task 3.4: CustomCameraView の更新

**ファイル**: `CustomCameraView.swift`

**実装内容**:
- `outputPhoto` の型を `Data?` から `CapturedPhotoData?` に変更
- `CameraView` の `didFinishCapturing` クロージャーを更新

**変更箇所例**:
```swift
// Before
@State private var outputPhoto: Data? = nil

// After
@State private var outputPhoto: CapturedPhotoData? = nil

// CameraView の呼び出し
CameraView(cameraService: cameraService) { imageData, matteData in
    outputPhoto = CapturedPhotoData(
        imageData: imageData, 
        matteData: matteData
    )
}
```

---

### Phase 4: デバッグ・検証

#### Task 4.1: ログ出力の追加

**実装内容**:
- Matte データのサイズ、解像度をログ出力
- 対応デバイスかどうかのログ
- セッション設定の詳細ログ

**例**:
```swift
print("📷 Portrait Effects Matte Support: \(output.isPortraitEffectsMatteDeliverySupported)")
print("📐 Matte Size: \(matte.pixelFormatType)")
print("🖼️ Matte Dimensions: \(CVPixelBufferGetWidth(matte.mattingImage)) x \(CVPixelBufferGetHeight(matte.mattingImage))")
```

---

#### Task 4.2: エラーハンドリングの強化

**実装内容**:
- Matte データ取得失敗時の処理
- 非対応デバイスでの撮影時のフォールバック
- ユーザーへのエラーメッセージ表示

---

#### Task 4.3: 実機テスト

**テスト項目**:
- [ ] デバイス対応状況の確認
- [ ] 前面カメラでの Matte 取得
- [ ] 背面カメラでの Matte 取得
- [ ] Matte プレビューの表示
- [ ] Matte がない場合の動作
- [ ] カメラ切り替え時の動作
- [ ] メモリ使用量の確認

---

### Phase 5: UI/UX の改善（オプション）

#### Task 5.1: Matte プレビューの強化

**実装案**:
- スライダーで元画像と Matte のブレンド度を調整
- 背景色の変更（黒、白、カスタムカラー）
- Matte の品質表示

---

#### Task 5.2: 設定画面の追加

**実装内容**:
- Portrait Effects Matte のオン/オフ切り替え
- Semantic Segmentation Matte の種類選択
  - Hair (髪)
  - Skin (肌)
  - Teeth (歯)
  - Glasses (メガネ)

---

## 📝 実装チェックリスト

### Phase 1: デバイス対応確認
- [x] Task 1.1: `checkPortraitEffectsMatteSupport()` メソッドの実装
- [x] Task 1.2: デバイス情報表示 UI の追加
- [x] Task 1.3: カメラ切り替え時の更新処理

### Phase 2: 撮影機能
- [x] Task 2.1: `setupCamera()` のコメント解除・改良
- [x] Task 2.2: `capturePhoto()` の設定有効化
- [x] Task 2.3: Matte データ取得処理の追加

### Phase 3: プレビュー表示
- [x] Task 3.1: `MatteImageProcessor.swift` の作成
- [x] Task 3.2: `CapturedPhotoData.swift` の作成
- [x] Task 3.3: `OutputPhotoView.swift` の拡張
- [x] Task 3.4: `CustomCameraView.swift` の更新

### Phase 3.5: Matte データで背景を変更する
- [x] Task 3.5.1: 背景を緑色にする
  - [x] `CapturedPhotoData` に `AVPortraitEffectsMatte` プロパティを追加
  - [x] `CustomCameraView` で Matte オブジェクトを保持するように変更
  - [x] `OutputPhotoView` に緑色背景変更ボタンを追加
  - [x] `applyGreenBackground()` メソッドの実装
  
### Phase 3.6: Matte データで人物を変更する
    - [x] Task 3.6.1: 人物のモノクロ化（シンプル）
      - [x] `MatteImageProcessor.applyMonochromeToSubject()` メソッドの実装
      - [x] `OutputPhotoView` にモノクロ化ボタンを追加
      - [x] `applyMonochromeToSubject()` UI処理メソッドの実装
<!--    - [ ] Task 3.6.2: 人物のセピア調変換-->
<!--    - [ ] Task 3.6.3: 人物の彩度調整（スライダー付き）-->

### Phase 3.7
    - [x] Task 3.7.1: Semantic Segmentation Matte の取得（肌・髪・歯）
    - [x] Task 3.7.2: 髪の色を変更する機能
    - [x] Task 3.7.3: 肌を明るくする機能（美肌効果）
    - [x] Task 3.7.4: 歯をホワイトニングする機能
<!--    - [ ] Task 3.7.2: 美肌効果（基本版）-->
<!--    - [ ] Task 3.7.3: 美肌効果（高度版：明るさ+スムージング）-->
<!--    - [ ] Task 3.7.4: 歯のホワイトニング-->
<!--    - [ ] Task 3.7.5: エフェクト選択UI（タブまたはピッカー）-->

### Phase 4: デバッグ・検証
- [x] Task 4.1: ログ出力の追加
- [ ] Task 4.2: エラーハンドリングの強化
- [ ] Task 4.3: 実機テスト

### Phase 5: UI/UX 改善（オプション）
- [ ] Task 5.1: Matte プレビューの強化
- [ ] Task 5.2: 設定画面の追加

---

## 🔍 技術的な注意点

### Portrait Effects Matte とは

Portrait Effects Matte は、人物の被写体マスクデータです。以下の情報を含みます：

- **前景（人物）**: 白（または高い値）
- **背景**: 黒（または低い値）
- **エッジ**: グラデーション（アンチエイリアス）

**用途**:
- 背景ぼかし
- 背景置き換え
- ポートレートエフェクト

### 対応デバイス

**iPad**:
- iPad Pro (2018以降、Face ID搭載モデル) - 前面カメラ
- iPad Pro (2020以降、LiDARスキャナ搭載) - 背面カメラ

**確認方法**:
```swift
let device = AVCaptureDevice.default(.builtInTrueDepthCamera, for: .video, position: .front)
// または
let device = AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: .back)
```

### AVPortraitEffectsMatte の構造

```swift
class AVPortraitEffectsMatte {
    var mattingImage: CVPixelBuffer  // ピクセルバッファ
    var pixelFormatType: OSType      // フォーマット（通常は kCVPixelFormatType_OneComponent8）
    
    // 解像度を変更
    func matte(byApplyingExifOrientation:) -> AVPortraitEffectsMatte
}
```

**重要**:
- `mattingImage` は `CVPixelBuffer` 形式
- グレースケール画像（1チャンネル、8ビット）
- 元画像と同じアスペクト比だが、解像度は異なる場合がある

### CIFilter での処理例

```swift
let ciImage = CIImage(cvPixelBuffer: matte.mattingImage)
let filter = CIFilter(name: "CIColorInvert")
filter?.setValue(ciImage, forKey: kCIInputImageKey)
let outputImage = filter?.outputImage
```

---

## 📚 参考資料

### Apple 公式ドキュメント

- [AVPortraitEffectsMatte](https://developer.apple.com/documentation/avfoundation/avportraiteffectsmatte)
- [AVCapturePhotoOutput](https://developer.apple.com/documentation/avfoundation/avcapturephotooutput)
- [AVCapturePhoto](https://developer.apple.com/documentation/avfoundation/avcapturephoto)
- [Capturing Photos with Depth](https://developer.apple.com/documentation/avfoundation/cameras_and_media_capture/capturing_photos_with_depth)

### サンプルコード

- [Apple Sample: AVCam](https://developer.apple.com/documentation/avfoundation/cameras_and_media_capture/avcam_building_a_camera_app)
- [Depth API Sample Code](https://developer.apple.com/documentation/avfoundation/cameras_and_media_capture/photo_capture/capturing_photos_with_depth)

---

## 🎯 最初のマイルストーン

**目標**: iPadのカメラが Portrait Effects Matte に対応しているか確認できる

**完了条件**:
1. アプリ起動時に対応状況が表示される
2. カメラ切り替え時に対応状況が更新される
3. ログに詳細情報が出力される

**推奨実装順序**:
1. Task 1.1 (対応チェック機能)
2. Task 4.1 (ログ出力)
3. Task 1.2 (UI表示)

**次のマイルストーン**: Matte データの取得と表示

---

**作成日**: 2026年1月16日
**最終更新**: 2026年1月16日
