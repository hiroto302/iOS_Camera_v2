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
    
    /// 髪の色が変更された合成画像
    ///
    /// Semantic Segmentation Matte（髪）を使用して生成された画像を保持します。
    @State private var coloredHairImage: UIImage?
    
    /// 髪の色変更画像を表示するかどうか
    ///
    /// `true` のときに髪の色が変更された画像が表示されます。
    @State private var showingColoredHair = false
    
    /// 肌が明るくなった合成画像
    ///
    /// Semantic Segmentation Matte（肌）を使用して生成された画像を保持します。
    @State private var brightenedSkinImage: UIImage?
    
    /// 肌明るくした画像を表示するかどうか
    ///
    /// `true` のときに肌が明るくなった画像が表示されます。
    @State private var showingBrightenedSkin = false
    
    /// 歯がホワイトニングされた合成画像
    ///
    /// Semantic Segmentation Matte（歯）を使用して生成された画像を保持します。
    @State private var whitenedTeethImage: UIImage?
    
    /// 歯ホワイトニング画像を表示するかどうか
    ///
    /// `true` のときに歯がホワイトニングされた画像が表示されます。
    @State private var showingWhitenedTeeth = false
    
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
                
                HStack(spacing: 0) {
                    // 左側：画像プレビュー領域（拡大）
                    ZStack {
                        if showingWhitenedTeeth, let whitenedImage = whitenedTeethImage {
                            // 歯がホワイトニングされた画像を表示
                            Image(uiImage: whitenedImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if showingBrightenedSkin, let brightenedImage = brightenedSkinImage {
                            // 肌が明るくなった画像を表示
                            Image(uiImage: brightenedImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if showingColoredHair, let hairImage = coloredHairImage {
                            // 髪の色が変更された画像を表示
                            Image(uiImage: hairImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if showingMonochromeSubject, let monoImage = monochromeSubjectImage {
                            // 人物がモノクロになった画像を表示
                            Image(uiImage: monoImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if showingGreenBackground, let greenImage = greenBackgroundImage {
                            // 背景が緑色に置き換えられた画像を表示
                            Image(uiImage: greenImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if showingMatte, let photoData = photoData, let matteData = photoData.matteData,
                           let matteImage = UIImage(data: matteData) {
                            // Matte プレビュー表示
                            Image(uiImage: matteImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if let image = capturedImage {
                            // 通常の画像表示
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            Text("画像がありません")
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                    
                    // 右側：コントロールパネル
                    VStack(spacing: 12) {
                        Text("Effects")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .padding(.top, 20)
                        
                        ScrollView {
                            VStack(spacing: 12) {
                                // Matte 切り替えトグル（Matte がある場合のみ）
                                if let photoData = photoData, photoData.hasMatteData {
                                    Toggle(isOn: $showingMatte) {
                                        HStack {
                                            Image(systemName: showingMatte ? "person.fill.viewfinder" : "photo.fill")
                                                .font(.title3)
                                            Text(showingMatte ? "Matte ON" : "Matte OFF")
                                                .font(.subheadline)
                                        }
                                        .foregroundColor(.white)
                                    }
                                    .toggleStyle(SwitchToggleStyle(tint: .blue))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(Color.gray.opacity(0.3))
                                    .cornerRadius(12)
                                    .onChange(of: showingMatte) { newValue in
                                        if newValue {
                                            resetAllEffectsExcept(.matte)
                                        }
                                    }
                                    
                                    Divider()
                                        .background(Color.white.opacity(0.3))
                                        .padding(.vertical, 4)
                                    
                                    // 背景を緑色に変更するボタン
                                    EffectButton(
                                        isActive: showingGreenBackground,
                                        icon: showingGreenBackground ? "checkmark.circle.fill" : "paintpalette.fill",
                                        title: "Green BG",
                                        color: .green,
                                        action: applyGreenBackground,
                                        isDisabled: greenBackgroundImage == nil && !canGenerateGreenBackground()
                                    )
                                    
                                    // 人物をモノクロに変更するボタン
                                    EffectButton(
                                        isActive: showingMonochromeSubject,
                                        icon: showingMonochromeSubject ? "checkmark.circle.fill" : "person.fill",
                                        title: "Monochrome",
                                        color: .gray,
                                        action: applyMonochromeToSubject,
                                        isDisabled: monochromeSubjectImage == nil && !canGenerateMonochromeSubject()
                                    )
                                    
                                    // 髪の色変更ボタン（髪のマットがある場合のみ）
                                    if photoData.hasHairMatte {
                                        EffectButton(
                                            isActive: showingColoredHair,
                                            icon: showingColoredHair ? "checkmark.circle.fill" : "sparkles",
                                            title: "Hair Color",
                                            color: .pink,
                                            action: changeHairColor,
                                            isDisabled: coloredHairImage == nil && !canGenerateColoredHair()
                                        )
                                    }
                                    
                                    // 肌を明るくするボタン（肌のマットがある場合のみ）
                                    if photoData.hasSkinMatte {
                                        EffectButton(
                                            isActive: showingBrightenedSkin,
                                            icon: showingBrightenedSkin ? "checkmark.circle.fill" : "sun.max.fill",
                                            title: "Brighten Skin",
                                            color: .orange,
                                            action: brightenSkin,
                                            isDisabled: brightenedSkinImage == nil && !canGenerateBrightenedSkin()
                                        )
                                    }
                                    
                                    // 歯をホワイトニングするボタン（歯のマットがある場合のみ）
                                    if photoData.hasTeethMatte {
                                        EffectButton(
                                            isActive: showingWhitenedTeeth,
                                            icon: showingWhitenedTeeth ? "checkmark.circle.fill" : "mouth.fill",
                                            title: "Whiten Teeth",
                                            color: .cyan,
                                            action: whitenTeeth,
                                            isDisabled: whitenedTeethImage == nil && !canGenerateWhitenedTeeth()
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal, 8)
                        }
                        
                        Spacer()
                        
                        Divider()
                            .background(Color.white.opacity(0.3))
                        
                        // ボタン群
                        VStack(spacing: 12) {
                            // Save Photo ボタン
                            Button(action: {
                                savePhoto()
                            }) {
                                HStack {
                                    Image(systemName: "square.and.arrow.down")
                                        .font(.title3)
                                    Text("Save Photo")
                                        .font(.headline)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(10)
                            }
                            
                            // Retake ボタン
                            Button(action: {
                                dismiss()
                            }) {
                                HStack {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.title3)
                                    Text("Retake")
                                        .font(.headline)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.5))
                                .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 20)
                    }
                    .frame(width: 280)
                    .background(Color.black.opacity(0.8))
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
        .navigationViewStyle(StackNavigationViewStyle())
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
                resetAllEffectsExcept(.greenBackground)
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
            resetAllEffectsExcept(.greenBackground)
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
                resetAllEffectsExcept(.monochromeSubject)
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
            resetAllEffectsExcept(.monochromeSubject)
            print("✅ Monochrome subject image successfully generated!")
        } else {
            print("❌ Failed to generate monochrome subject image")
        }
    }
    
    // MARK: - Semantic Segmentation エフェクト（Phase 3.7）
    
    /// 髪の色変更画像を生成できるかチェック
    ///
    /// 髪のマットと元画像が両方揃っている場合に `true` を返します。
    ///
    /// - Returns: 髪の色変更画像の生成が可能な場合は `true`
    private func canGenerateColoredHair() -> Bool {
        guard let photoData = photoData,
              photoData.hasHairMatte,
              capturedImage != nil else {
            return false
        }
        return true
    }
    
    /// 髪の色を変更した画像を生成・表示
    ///
    /// Semantic Segmentation Matte（髪）を使用して、髪の色を変更します。
    ///
    /// ## 処理フロー
    ///
    /// 1. 髪のマットと元画像の存在確認
    /// 2. `MatteImageProcessor.changeHairColor` を使用して髪の色を変更
    /// 3. 結果を `coloredHairImage` に保存
    /// 4. 表示フラグを切り替え
    ///
    /// - Note: デフォルトでピンク色に変更されます。
    private func changeHairColor() {
        // すでに生成済みの場合は表示を切り替えるだけ
        if let _ = coloredHairImage {
            showingColoredHair.toggle()
            if showingColoredHair {
                resetAllEffectsExcept(.coloredHair)
            }
            return
        }
        
        // 必要なデータが揃っているか確認
        guard let image = capturedImage,
              let photoData = photoData,
              let hairMatte = photoData.semanticSegmentationMattes?[.hair] else {
            print("❌ Cannot change hair color: Missing image or hair matte data")
            return
        }
        
        print("💇 Changing hair color...")
        
        // 髪の色を変更（デフォルト: ピンク）
        coloredHairImage = MatteImageProcessor.changeHairColor(
            originalImage: image,
            hairMatte: hairMatte,
            targetColor: .systemPink,
            intensity: 0.7
        )
        
        if coloredHairImage != nil {
            showingColoredHair = true
            resetAllEffectsExcept(.coloredHair)
            print("✅ Hair color changed successfully!")
        } else {
            print("❌ Failed to change hair color")
        }
    }
    
    /// 肌明るくした画像を生成できるかチェック
    ///
    /// 肌のマットと元画像が両方揃っている場合に `true` を返します。
    ///
    /// - Returns: 肌明るくした画像の生成が可能な場合は `true`
    private func canGenerateBrightenedSkin() -> Bool {
        guard let photoData = photoData,
              photoData.hasSkinMatte,
              capturedImage != nil else {
            return false
        }
        return true
    }
    
    /// 肌を明るくした画像を生成・表示
    ///
    /// Semantic Segmentation Matte（肌）を使用して、肌を明るくします。
    ///
    /// ## 処理フロー
    ///
    /// 1. 肌のマットと元画像の存在確認
    /// 2. `MatteImageProcessor.brightenSkin` を使用して肌を明るく
    /// 3. 結果を `brightenedSkinImage` に保存
    /// 4. 表示フラグを切り替え
    private func brightenSkin() {
        // すでに生成済みの場合は表示を切り替えるだけ
        if let _ = brightenedSkinImage {
            showingBrightenedSkin.toggle()
            if showingBrightenedSkin {
                resetAllEffectsExcept(.brightenedSkin)
            }
            return
        }
        
        // 必要なデータが揃っているか確認
        guard let image = capturedImage,
              let photoData = photoData,
              let skinMatte = photoData.semanticSegmentationMattes?[.skin] else {
            print("❌ Cannot brighten skin: Missing image or skin matte data")
            return
        }
        
        print("✨ Brightening skin...")
        
        // 肌を明るくする
        brightenedSkinImage = MatteImageProcessor.brightenSkin(
            originalImage: image,
            skinMatte: skinMatte,
            brightness: 0.2
        )
        
        if brightenedSkinImage != nil {
            showingBrightenedSkin = true
            resetAllEffectsExcept(.brightenedSkin)
            print("✅ Skin brightened successfully!")
        } else {
            print("❌ Failed to brighten skin")
        }
    }
    
    /// 歯ホワイトニング画像を生成できるかチェック
    ///
    /// 歯のマットと元画像が両方揃っている場合に `true` を返します。
    ///
    /// - Returns: 歯ホワイトニング画像の生成が可能な場合は `true`
    private func canGenerateWhitenedTeeth() -> Bool {
        guard let photoData = photoData,
              photoData.hasTeethMatte,
              capturedImage != nil else {
            return false
        }
        return true
    }
    
    /// 歯をホワイトニングした画像を生成・表示
    ///
    /// Semantic Segmentation Matte（歯）を使用して、歯を白くします。
    ///
    /// ## 処理フロー
    ///
    /// 1. 歯のマットと元画像の存在確認
    /// 2. `MatteImageProcessor.whitenTeeth` を使用して歯をホワイトニング
    /// 3. 結果を `whitenedTeethImage` に保存
    /// 4. 表示フラグを切り替え
    private func whitenTeeth() {
        // すでに生成済みの場合は表示を切り替えるだけ
        if let _ = whitenedTeethImage {
            showingWhitenedTeeth.toggle()
            if showingWhitenedTeeth {
                resetAllEffectsExcept(.whitenedTeeth)
            }
            return
        }
        
        // 必要なデータが揃っているか確認
        guard let image = capturedImage,
              let photoData = photoData,
              let teethMatte = photoData.semanticSegmentationMattes?[.teeth] else {
            print("❌ Cannot whiten teeth: Missing image or teeth matte data")
            return
        }
        
        print("😁 Whitening teeth...")
        
        // 歯をホワイトニング
        whitenedTeethImage = MatteImageProcessor.whitenTeeth(
            originalImage: image,
            teethMatte: teethMatte,
            whitening: 0.5
        )
        
        if whitenedTeethImage != nil {
            showingWhitenedTeeth = true
            resetAllEffectsExcept(.whitenedTeeth)
            print("✅ Teeth whitened successfully!")
        } else {
            print("❌ Failed to whiten teeth")
        }
    }
    
    /// エフェクトの種類を定義
    private enum EffectType {
        case matte
        case greenBackground
        case monochromeSubject
        case coloredHair
        case brightenedSkin
        case whitenedTeeth
    }
    
    /// 指定したエフェクト以外をすべてオフにする
    ///
    /// 複数のエフェクトが同時に表示されないように制御します。
    ///
    /// - Parameter activeEffect: 表示を維持するエフェクトタイプ
    private func resetAllEffectsExcept(_ activeEffect: EffectType) {
        if activeEffect != .matte {
            showingMatte = false
        }
        if activeEffect != .greenBackground {
            showingGreenBackground = false
        }
        if activeEffect != .monochromeSubject {
            showingMonochromeSubject = false
        }
        if activeEffect != .coloredHair {
            showingColoredHair = false
        }
        if activeEffect != .brightenedSkin {
            showingBrightenedSkin = false
        }
        if activeEffect != .whitenedTeeth {
            showingWhitenedTeeth = false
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

// MARK: - Helper Views

/// エフェクトボタンのコンパクト版
struct EffectButton: View {
    let isActive: Bool
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    let isDisabled: Bool
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.body)
                    .frame(width: 20)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(isActive ? color.opacity(0.9) : color.opacity(0.5))
            .cornerRadius(10)
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1.0)
    }
}

// MARK: - Preview

#Preview {
    OutputPhotoView(capturedImage: .constant(UIImage(systemName: "photo")))
}
