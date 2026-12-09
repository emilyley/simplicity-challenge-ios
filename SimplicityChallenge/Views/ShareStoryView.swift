import SwiftUI
import UIKit
import Photos

/// "Share to Stories" (screen 8b): a story-size card that points friends to the app.
/// One tap opens Instagram Stories with the card loaded. Until the Facebook App ID is set
/// (Instagram requires one for that), the tap saves the card to Photos and opens
/// Instagram's story camera, where it's the newest photo. "Save to Photos" is the backup.
struct ShareStorySheet: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showFallback = false
    @State private var status: String?

    var body: some View {
        let card = StoryCard(
            label: storyLabel,
            title: library.task(ref).title.noWidow,
            line: "15 minutes. Done and dusted.",
            streak: progress.data.streaksOn ? progress.streak : 0,
            color: library.color(ref)
        )
        VStack(spacing: 14) {
            Eyebrow("Share your win", color: Palette.gold)
                .padding(.top, 30)
            card
                .frame(width: 224, height: 398)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: Palette.navy.opacity(0.3), radius: 16, y: 10)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.rule, lineWidth: 1))
            VStack(spacing: Metrics.buttonGap) {
                Button("Share to Instagram Stories") { Task { await shareToInstagram(card) } }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Save to Photos") { Task { await saveOnly(card) } }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(.top, 6)
            Text(status ?? "We'll copy your App Store link for a link sticker.")
                .font(Typeface.body(13))
                .foregroundStyle(status == nil ? Palette.gray : Palette.doneDeep)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal, Metrics.margin)
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showFallback) {
            if let image {
                ShareFallback(image: image)
                    .presentationDetents([.medium])
            }
        }
    }

    /// "Day 4 · done" like the approved card; the date when the day has no number.
    private var storyLabel: String {
        switch ref {
        case .dated:
            if let range = library.label(ref).range(of: #"Day \d+"#, options: .regularExpression) {
                "\(library.label(ref)[range]) · done"
            } else {
                "\(ref.date?.formatted(.dateTime.month(.abbreviated).day()) ?? "Today") · done"
            }
        case .challenge(_, let day): "Day \(day) · done"
        }
    }

    /// The card at story size (1080 × 1920).
    @MainActor
    private func render(_ card: StoryCard) -> UIImage? {
        let renderer = ImageRenderer(content: card.frame(width: 360, height: 640))
        renderer.scale = 3
        image = renderer.uiImage
        return image
    }

    @MainActor
    private func shareToInstagram(_ card: StoryCard) async {
        guard let rendered = render(card), let png = rendered.pngData() else { return }

        // Best: straight into Stories with the card as the background (needs the App ID).
        if !AppConfig.facebookAppID.isEmpty,
           let url = URL(string: "instagram-stories://share?source_application=\(AppConfig.facebookAppID)") {
            UIPasteboard.general.setItems(
                [["com.instagram.sharedSticker.backgroundImage": png]],
                options: [.expirationDate: Date().addingTimeInterval(5 * 60)]
            )
            if await UIApplication.shared.open(url) {
                dismiss()
                // After Instagram has the image, leave the link on the clipboard for a link sticker.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    UIPasteboard.general.url = AppConfig.appStoreURL
                }
                return
            }
        }

        // Until then: save it, then open Instagram's story camera (it's the newest photo).
        guard await save(rendered) else { showFallback = true; return }
        UIPasteboard.general.url = AppConfig.appStoreURL
        if let camera = URL(string: "instagram://story-camera"), await UIApplication.shared.open(camera) {
            status = "Saved to Photos. In Instagram, swipe up to pick it."
        } else {
            status = "Saved to Photos. Instagram isn't installed, so here's the share sheet."
            showFallback = true
        }
    }

    @MainActor
    private func saveOnly(_ card: StoryCard) async {
        guard let rendered = render(card) else { return }
        if await save(rendered) {
            UIPasteboard.general.url = AppConfig.appStoreURL
            status = "Saved to Photos. Your App Store link is copied too."
        } else {
            status = "To save it, allow Photos in Settings → The Simplicity Challenge."
        }
    }

    /// Adds the image to Photos (asks once, add-only: we never see their photos).
    private func save(_ image: UIImage) async -> Bool {
        let access = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard access == .authorized || access == .limited else { return false }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            return true
        } catch {
            return false
        }
    }
}

/// When Instagram isn't installed: the usual share sheet.
private struct ShareFallback: View {
    let image: UIImage

    var body: some View {
        VStack(spacing: 16) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            ShareLink(
                item: Image(uiImage: image),
                message: Text("Join me on The Simplicity Challenge®: \(AppConfig.appStoreURL.absoluteString)"),
                preview: SharePreview("My Simplicity Challenge win", image: Image(uiImage: image))
            ) {
                Text("Share")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(Metrics.margin)
    }
}

/// The story card itself (approved design, screen map "Share to Stories"): scalloped blue
/// header with the logo, the check in the day's color inside the confetti ring, the label in
/// the day's color, the task, a playful line, the streak pill, a stripe band in the day's
/// color, then the navy "Join me" footer.
struct StoryCard: View {
    let label: String
    let title: String
    let line: String
    let streak: Int
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / 224   // designed at 224 wide; scales to any size
            VStack(spacing: 0) {
                SimplifiedLogo(height: 12 * k)
                    .padding(.top, 20 * k)
                    .padding(.bottom, 30 * k)
                    .frame(maxWidth: .infinity)
                    .background(Palette.sky)
                    .scallopedBottom(Palette.sky, radius: 5.7 * k)
                ZStack {
                    Confetti(settled: true, dot: 4 * k)
                        .frame(width: 118 * k, height: 118 * k)
                    Circle()
                        .fill(color)
                        .frame(width: 60 * k, height: 60 * k)
                        .overlay(Image(systemName: "checkmark").font(.system(size: 26 * k, weight: .bold)).foregroundStyle(.white))
                }
                .padding(.top, 2 * k)   // top dot clears the scallops
                Eyebrow(label, color: color, size: 8 * k)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14 * k)
                Text(title)
                    .font(Typeface.display(25 * k))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 18 * k)
                    .padding(.top, 6 * k)
                Text(line)
                    .font(Typeface.permission(11.5 * k))
                    .foregroundStyle(Palette.inkSoft)
                    .padding(.top, 8 * k)
                if streak > 0 {
                    Text("♥ \(streak) DAY STREAK")
                        .font(Typeface.label(7.5 * k))
                        .tracking(0.75 * k)
                        .foregroundStyle(Palette.doneDeep)
                        .padding(.horizontal, 10 * k)
                        .padding(.vertical, 5 * k)
                        .background(Palette.doneSoft, in: Capsule())
                        .padding(.top, 12 * k)
                }
                Spacer(minLength: 8 * k)
                Stripes(color: color, line: 1.5 * k, gap: 1.5 * k)   // equal lines and gaps
                    .frame(height: 7 * k)
                VStack(spacing: 5 * k) {
                    (Text("Join me on\nThe Simplicity Challenge")
                     + Text("®").font(Typeface.display(7 * k)).baselineOffset(6 * k))
                        .font(Typeface.display(14 * k))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    Text("ONE 15-MIN TASK A DAY · APP STORE")
                        .font(Typeface.label(6.5 * k))
                        .tracking(1.2 * k)
                        .foregroundStyle(Palette.carolina)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 13 * k)
                .padding(.bottom, 14 * k)
                .background(Palette.navy)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.white)
        }
    }
}
