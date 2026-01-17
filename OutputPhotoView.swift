import SwiftUI
import Photos

/// 撮影後の写真プレビュー画面
///
/// 撮影した写真を表示し、保存または再撮影を選択できる画面です。
/// Portrait Effects Matte がある場合は、Matte プレビューの切り替えも可能です。
///
/// ## 主な機能
///
/// - 撮影した写真のプレビュー表示
/// - Portrait Effects Matte の切り替え表示
/// - 写真の保存（フォトライブラリへ）
/// - 再撮影（カメラ画面に戻る）
///
/// ## UI 構成
///
/// ```
/// ┌──────────────────────────┐
/// │      [画像プレビュー]      │
/// │                          │
/// │  [Matte 切り替えトグル]    │ (Matte がある場合のみ)
/// │                          │
/// │  [Retake] [Save Photo]   │
/// └──────────────────────────┘
/// ```
///
/// - Note: `CapturedPhotoData` を使用することで、Matte データの有無を自動判定できます。
struct OutputPhotoView: View {
    
    // MARK: - Properties
    
    /// 撮影された写真データ（Phase 3 対応版）
    ///
    /// `CapturedPhotoData` を使用することで、Matte データの有無を自動判定できます。
    /// `nil` の場合は旧実装の `capturedImage` を使用します。
    var photoData: CapturedPhotoData?
    
    /// 撮影された画像（旧実装との互換性維持）
    ///
    /// `CustomCameraView` から渡される画像データです。
    /// Phase 3 完了後は `photoData` に置き換えられます。
    @Binding var capturedImage: UIImage?
    
    // MARK: - State
    
    /// Matte を表示するかどうか
    ///
    /// `true` のときに Matte プレビューが表示されます。
    @State private var showingMatte = false
    
    /// 背景を緑色に変更した合成画像を表示するかどうか
    ///
    /// `true` のときに背景が緑色に置き換えられた画像が表示されます。
    @State private var showingGreenBackground = false
    
    /// 背景が緑色に置き換えられた合成画像
    ///
    /// Portrait Effects Matte を使用して生成された画像を保持します。
    @State private var greenBackgroundImage: UIImage?
    
    /// 人物がモノクロになった合成画像
    ///
    /// Portrait Effects Matte を使用して、人物部分だけをモノクロにした画像を保持します。
    @State private var monochromeSubjectImage: UIImage?
    
    /// モノクロ人物画像を表示するかどうか
    ///
    /// `true` のときに人物がモノクロになった画像が表示されます。
    @State private var showingMonochromeSubject = false
    
    /// 保存完了メッセージを表示するかどうか
    @State private var showingSaveMessage = false
    
    /// 保存エラーメッセージ
    @State private var saveErrorMessage: String?
    
    /// プレゼンテーションモード（画面を閉じるために使用）
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Initializers
    
    /// CapturedPhotoData を使用した初期化（Phase 3 対応版）
    ///
    /// - Parameters:
    ///   - photoData: 撮影された写真データ（Matte データを含む可能性あり）
    ///   - capturedImage: 表示用の UIImage（バインディング）
    init(photoData: CapturedPhotoData?, capturedImage: Binding<UIImage?>) {
        self.photoData = photoData
        self._capturedImage = capturedImage
    }
    
    /// UIImage のみを使用した初期化（旧実装との互換性維持）
    ///
    /// - Parameter capturedImage: 撮影された画像（バインディング）
    init(capturedImage: Binding<UIImage?>) {
        self.photoData = nil
        self._capturedImage = capturedImage
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ZStack {
                // 背景色
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    // 画像プレビュー
                    if showingMonochromeSubject, let monoImage = monochromeSubjectImage {
                        // 人物がモノクロになった画像を表示
                        Image(uiImage: monoImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else if showingGreenBackground, let greenImage = greenBackgroundImage {
                        // 背景が緑色に置き換えられた画像を表示
                        Image(uiImage: greenImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else if showingMatte, let photoData = photoData, let matteData = photoData.matteData,
                       let matteImage = UIImage(data: matteData) {
                        // Matte プレビュー表示
                        Image(uiImage: matteImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else if let image = capturedImage {
                        // 通常の画像表示
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else {
                        Text("画像がありません")
                            .foregroundColor(.white)
                    }
                    
                    // Matte 切り替えトグル（Matte がある場合のみ）
                    if let photoData = photoData, photoData.hasMatteData {
                        Toggle(isOn: $showingMatte) {
                            HStack {
                                Image(systemName: showingMatte ? "person.fill.viewfinder" : "photo.fill")
                                    .font(.title2)
                                Text(showingMatte ? "Portrait Effects Matte を表示中" : "元画像を表示中")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: .blue))
                        .padding(.horizontal, 40)
                        .padding(.vertical, 10)
                        .background(Color.gray.opacity(0.3))
                        .cornerRadius(15)
                        .onChange(of: showingMatte) { newValue in
                            // Matte 表示に切り替えたら、他のエフェクト表示をオフにする
                            if newValue {
                                showingGreenBackground = false
                                showingMonochromeSubject = false
                            }
                        }
                        
                        // 背景を緑色に変更するボタン
                        Button(action: {
                            applyGreenBackground()
                        }) {
                            HStack {
                                Image(systemName: showingGreenBackground ? "checkmark.circle.fill" : "paintpalette.fill")
                                    .font(.title2)
                                Text(showingGreenBackground ? "緑色の背景を表示中" : "背景を緑色に変更")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 15)
                            .background(showingGreenBackground ? Color.green.opacity(0.7) : Color.green.opacity(0.5))
                            .cornerRadius(15)
                        }
                        .disabled(greenBackgroundImage == nil && !canGenerateGreenBackground())
                        
                        // 人物をモノクロに変更するボタン
                        Button(action: {
                            applyMonochromeToSubject()
                        }) {
                            HStack {
                                Image(systemName: showingMonochromeSubject ? "checkmark.circle.fill" : "person.fill")
                                    .font(.title2)
                                Text(showingMonochromeSubject ? "モノクロ人物を表示中" : "人物をモノクロに変更")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 15)
                            .background(showingMonochromeSubject ? Color.gray.opacity(0.9) : Color.gray.opacity(0.5))
                            .cornerRadius(15)
                        }
                        .disabled(monochromeSubjectImage == nil && !canGenerateMonochromeSubject())
                    }
                    
                    // ボタン群
                    HStack(spacing: 30) {
                        // Retake ボタン
                        Button(action: {
                            dismiss()
                        }) {
                            VStack {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 30))
                                Text("Retake")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.gray.opacity(0.3))
                            .cornerRadius(10)
                        }
                        
                        // Save Photo ボタン
                        Button(action: {
                            savePhoto()
                        }) {
                            VStack {
                                Image(systemName: "square.and.arrow.down")
                                    .font(.system(size: 30))
                                Text("Save Photo")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                    }
                    .padding(.bottom, 30)
                }
                
                // 保存完了メッセージ
                if showingSaveMessage {
                    VStack {
                        Spacer()
                        Text("✅ 写真を保存しました")
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.green.opacity(0.8))
                            .cornerRadius(10)
                            .padding(.bottom, 100)
                    }
                    .transition(.move(edge: .bottom))
                }
                
                // エラーメッセージ
                if let errorMessage = saveErrorMessage {
                    VStack {
                        Spacer()
                        Text("❌ \(errorMessage)")
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.red.opacity(0.8))
                            .cornerRadius(10)
                            .padding(.bottom, 100)
                    }
                    .transition(.move(edge: .bottom))
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    // MARK: - Methods
    
    /// 背景を緑色に変更できるかチェック
    ///
    /// Matte データと元画像が両方揃っている場合に `true` を返します。
    ///
    /// - Returns: 緑背景の生成が可能な場合は `true`
    private func canGenerateGreenBackground() -> Bool {
        guard let photoData = photoData,
              photoData.hasMatteData,
              capturedImage != nil else {
            return false
        }
        return true
    }
    
    /// 背景を緑色に変更した画像を生成・表示
    ///
    /// Portrait Effects Matte を使用して、人物以外の背景を緑色に置き換えます。
    ///
    /// ## 処理フロー
    ///
    /// 1. Matte データと元画像の存在確認
    /// 2. `MatteImageProcessor.compositeImageWithMatte` を使用して合成
    /// 3. 結果を `greenBackgroundImage` に保存
    /// 4. 表示フラグを切り替え
    ///
    /// - Note: 緑色（.green）を背景色として使用します。
    private func applyGreenBackground() {
        // すでに生成済みの場合は表示を切り替えるだけ
        if let _ = greenBackgroundImage {
            showingGreenBackground.toggle()
            if showingGreenBackground {
                showingMatte = false
                showingMonochromeSubject = false
            }
            return
        }
        
        // 必要なデータが揃っているか確認
        guard let image = capturedImage,
              let photoData = photoData,
              let matte = photoData.matte else {
            print("❌ Cannot generate green background: Missing image or matte data")
            return
        }
        
        print("🎨 Generating green background...")
        
        // 背景を緑色に置き換え
        greenBackgroundImage = MatteImageProcessor.compositeImageWithMatte(
            originalImage: image,
            matte: matte,
            backgroundColor: .green
        )
        
        if greenBackgroundImage != nil {
            showingGreenBackground = true
            showingMatte = false
            showingMonochromeSubject = false
            print("✅ Green background successfully generated!")
        } else {
            print("❌ Failed to generate green background image")
        }
    }
    
    /// モノクロ人物画像を生成できるかチェック
    ///
    /// Matte データと元画像が両方揃っている場合に `true` を返します。
    ///
    /// - Returns: モノクロ人物画像の生成が可能な場合は `true`
    private func canGenerateMonochromeSubject() -> Bool {
        guard let photoData = photoData,
              photoData.hasMatteData,
              capturedImage != nil else {
            return false
        }
        return true
    }
    
    /// 人物をモノクロにした画像を生成・表示
    ///
    /// Portrait Effects Matte を使用して、人物部分だけをモノクロに変換します。
    /// 背景はカラーのまま残ります。
    ///
    /// ## 処理フロー
    ///
    /// 1. Matte データと元画像の存在確認
    /// 2. `MatteImageProcessor.applyMonochromeToSubject` を使用して人物をモノクロ化
    /// 3. 結果を `monochromeSubjectImage` に保存
    /// 4. 表示フラグを切り替え
    ///
    /// - Note: 人物部分（Matteの白い部分）だけがモノクロになります。
    private func applyMonochromeToSubject() {
        // すでに生成済みの場合は表示を切り替えるだけ
        if let _ = monochromeSubjectImage {
            showingMonochromeSubject.toggle()
            if showingMonochromeSubject {
                showingMatte = false
                showingGreenBackground = false
            }
            return
        }
        
        // 必要なデータが揃っているか確認
        guard let image = capturedImage,
              let photoData = photoData,
              let matte = photoData.matte else {
            print("❌ Cannot generate monochrome subject: Missing image or matte data")
            return
        }
        
        print("🎨 Generating monochrome subject image...")
        
        // 人物をモノクロに変換
        monochromeSubjectImage = MatteImageProcessor.applyMonochromeToSubject(
            originalImage: image,
            matte: matte
        )
        
        if monochromeSubjectImage != nil {
            showingMonochromeSubject = true
            showingMatte = false
            showingGreenBackground = false
            print("✅ Monochrome subject image successfully generated!")
        } else {
            print("❌ Failed to generate monochrome subject image")
        }
    }
    
    /// 写真をフォトライブラリに保存
    ///
    /// 撮影した写真をデバイスのフォトライブラリに保存します。
    ///
    /// ## 処理フロー
    ///
    /// 1. 写真の存在確認
    /// 2. `PHPhotoLibrary.requestAuthorization` で権限確認
    /// 3. 保存実行
    /// 4. 成功/失敗メッセージを表示
    ///
    /// - Note: 初回実行時はフォトライブラリへのアクセス許可が求められます。
    private func savePhoto() {
        guard let image = capturedImage else {
            saveErrorMessage = "画像がありません"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                saveErrorMessage = nil
            }
            return
        }
        
        PHPhotoLibrary.requestAuthorization { status in
            if status == .authorized {
                PHPhotoLibrary.shared().performChanges({
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }) { success, error in
                    DispatchQueue.main.async {
                        if success {
                            // 保存成功
                            withAnimation {
                                showingSaveMessage = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                withAnimation {
                                    showingSaveMessage = false
                                }
                            }
                        } else {
                            // 保存失敗
                            saveErrorMessage = "保存に失敗しました"
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                saveErrorMessage = nil
                            }
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    saveErrorMessage = "写真へのアクセスが許可されていません"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        saveErrorMessage = nil
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    OutputPhotoView(capturedImage: .constant(UIImage(systemName: "photo")))
}
