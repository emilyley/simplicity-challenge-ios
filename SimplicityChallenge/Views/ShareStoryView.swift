import SwiftUI
import UIKit
import Photos

/// "Share to Stories" (screen 8b): a story-size card that points friends to the app.
/// One tap opens Instagram Stories with the card loaded. Until the Facebook App ID is set
/// (Instagram requires one for that), the tap saves the card to Photos and opens
/// Instagram's story camera, where it's the newest photo. "Save to Photos" is the backup.
struct ShareStorySheet: View {
    let ref: TaskRef
    /// A finished challenge pack: "Summer Prep · done" / "Finished Summer Prep" (Dec 9).
    var packName: String? = nil
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showFallback = false
    @State private var status: String?

    var body: some View {
        let task = library.task(ref)
        let card = StoryCard(
            label: packName.map { "\($0) · done" } ?? storyLabel,
            title: (packName.map { "Finished \($0)." } ?? task.doneLine ?? task.title).noWidow,
            streak: progress.data.streaksOn ? progress.streak : 0,
            color: roundColor
        )
        VStack(spacing: 16) {
            Eyebrow("Share your win", color: Palette.goldInk)
                .padding(.top, 30)
            card
                .frame(width: 252, height: 448)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            // Soft sky under the navy card: not navy on navy, and quieter than the old blue (Emily, Dec 17).
            Button("Share to Instagram Stories") { Task { await shareToInstagram(card) } }
                .buttonStyle(PrimaryButtonStyle(fill: Palette.sky, ink: Palette.brand))   // quiet sky, not blue or navy (Emily, Dec 17)
                .padding(.top, 6)
            Text(status ?? "We'll copy the App Store link, so you can add\na link sticker for friends.")
                .font(Typeface.body(12.5))
                .foregroundStyle(status == nil ? Palette.gray : Palette.brand)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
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

    /// A Bonus Round task shares in its round's color (1-Hour Sprint carolina, Holiday Prep
    /// evergreen), so it matches the card it came from (Emily, Dec 18). Daily tasks stay navy.
    private var roundColor: Color? {
        if case .challenge(let id, _) = ref { return library.challenge(id)?.color }
        return nil
    }

    /// No day numbers on the card (Emily, Dec 9: someone starting in December isn't on
    /// "Day 343"). The streak pill is the only number.
    private var storyLabel: String {
        switch ref {
        case .dated: return "Done today"
        case .challenge: return "\(library.label(ref).components(separatedBy: " · ").first ?? "Challenge") · done"
        }
    }

    /// The card at story size (1080 × 1920).
    @MainActor
    private func render(_ card: StoryCard) -> UIImage? {
        // Laid out at the full 1080 × 1920 (the card scales itself), rendered at 2x, so the
        // PNG Instagram gets is double story resolution and never soft (Emily, Dec 17).
        let renderer = ImageRenderer(content: card.frame(width: 1080, height: 1920)
            .environment(\.displayScale, 1))
        renderer.proposedSize = ProposedViewSize(width: 1080, height: 1920)
        renderer.scale = 2   // 2160 × 3840: Instagram's own downscale stays crisp (Emily, Dec 17)
        renderer.isOpaque = true
        guard let cg = renderer.cgImage else { return nil }
        image = UIImage(cgImage: cg, scale: 1, orientation: .up)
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

/// The story card (approved Dec 9, screen 8b): all navy, no logo. The app-icon check, a gold
/// hairline label, the task in white Butler (past tense, first person), the streak pill, then
/// "Join me on The Simplicity Challenge®" and a quiet @simplified. Instagram's safe zones (top
/// 15%, bottom 20%) stay empty, which leaves room for a link sticker.
struct StoryCard: View {
    let label: String
    let title: String
    let streak: Int
    /// A Bonus Round's color; nil is the navy daily card. On a round color every line is white.
    var color: Color? = nil

    var body: some View {
        let onColor = color != nil
        let hair = onColor ? Color.white.opacity(0.7) : Color(hex: 0xC9A24A)
        let soft = onColor ? Color.white.opacity(0.92) : Color(hex: 0xC9DFF0)
        GeometryReader { geo in
            let k = geo.size.width / 252   // designed at 252 × 448; scales to story size
            VStack(spacing: 0) {
                IconCheck(size: 90 * k)
                    .padding(.top, 78 * k)
                HStack(spacing: 8 * k) {
                    Rectangle().fill(hair).frame(width: 22 * k, height: max(1, k))
                    Eyebrow(label, color: onColor ? .white : Color(hex: 0xD9B860), size: 8.5 * k)
                    Rectangle().fill(hair).frame(width: 22 * k, height: max(1, k))
                }
                .padding(.top, 16 * k)
                Text(title)
                    .font(Typeface.display(24 * k))
                    .lineSpacing(-1 * k)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 20 * k)
                    .padding(.top, 11 * k)
                if streak > 0 {
                    HStack(spacing: 4 * k) {
                        Image(systemName: "trophy.fill").font(.system(size: 8 * k))
                        Text("\(streak) DAY STREAK")
                    }
                    .font(Typeface.label(8 * k))
                    .tracking(0.8 * k)
                    .foregroundStyle(Palette.goldInk)
                    .padding(.horizontal, 9 * k)
                    .padding(.vertical, 6 * k)
                    .background(Palette.goldSoft, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color(hex: 0xC9A24A), lineWidth: 1.5 * k))
                    .padding(.top, 14 * k)
                }
                (Text("Join me on\nThe Simplicity Challenge")
                 + Text("®").font(Typeface.display(7 * k)).baselineOffset(6 * k))
                    .font(Typeface.display(13.5 * k))
                    .lineSpacing(2 * k)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(soft)
                    .padding(.top, 18 * k)
                // What it is, in one dainty line, for friends seeing it for the first time (Emily, Dec 15).
                Text("ONE TASK A DAY · 15 MIN · $0 · ALL YEAR")
                    .font(Typeface.figtree(6.5 * k, weight: .regular))
                    .tracking(1.3 * k)
                    .foregroundStyle(soft.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 9 * k)
                Text("@simplified")
                    .font(Typeface.body(9 * k))
                    .foregroundStyle(onColor ? Color.white.opacity(0.85) : Color(hex: 0x8FB3D3))
                    .padding(.top, 8 * k)
                Spacer(minLength: 0)   // the bottom 20% stays empty for a link sticker
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(color ?? Palette.brand)
        }
    }
}

// MARK: - Monthly recap (screen 24)

/// On the 1st, last month's recap slides up: "January, simplified." with tasks done, the best
/// run of days and stickers, sized for Instagram Stories (a small Wrapped, 12 times a year).
struct MonthRecapSheet: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: UIImage?
    @State private var showFallback = false

    var body: some View {
        let recap = progress.recap(for: progress.lastMonth)
        let card = RecapCard(recap: recap)
        VStack(spacing: 16) {
            Eyebrow("Your " + recap.month.formatted(.dateTime.month(.wide)), color: Palette.goldInk)
                .padding(.top, 30)
            card
                .frame(width: 252, height: 448)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Button("Share to Instagram Stories") { Task { await share(card) } }
                .buttonStyle(PrimaryButtonStyle(fill: Palette.sky, ink: Palette.brand))   // quiet sky, not blue or navy (Emily, Dec 17)
                .padding(.top, 6)
            Button("Close") { dismiss() }
                .buttonStyle(TextLinkStyle(minHeight: 36))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Metrics.margin)
        .presentationDragIndicator(.visible)
        .onAppear { progress.markRecapShown() }
        .sheet(isPresented: $showFallback) {
            if let shareImage {
                ShareLink(item: Image(uiImage: shareImage),
                          message: Text("Join me on The Simplicity Challenge®: \(AppConfig.appStoreURL.absoluteString)"),
                          preview: SharePreview("My month, simplified", image: Image(uiImage: shareImage))) {
                    Text("Share")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(Metrics.margin)
                .presentationDetents([.height(140)])
            }
        }
    }

    @MainActor
    private func share(_ card: RecapCard) async {
        let renderer = ImageRenderer(content: card.frame(width: 1080, height: 1920).environment(\.displayScale, 1))
        renderer.proposedSize = ProposedViewSize(width: 1080, height: 1920)
        renderer.scale = 2   // 2160 × 3840: Instagram's own downscale stays crisp (Emily, Dec 17)
        renderer.isOpaque = true
        guard let cg = renderer.cgImage else { return }
        let image = UIImage(cgImage: cg, scale: 1, orientation: .up)
        shareImage = image
        if !AppConfig.facebookAppID.isEmpty, let png = image.pngData(),
           let url = URL(string: "instagram-stories://share?source_application=\(AppConfig.facebookAppID)") {
            UIPasteboard.general.setItems([["com.instagram.sharedSticker.backgroundImage": png]],
                                          options: [.expirationDate: Date().addingTimeInterval(5 * 60)])
            if await UIApplication.shared.open(url) {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { UIPasteboard.general.url = AppConfig.appStoreURL }
                return
            }
        }
        showFallback = true
    }
}

/// The recap story card: carolina, "January, simplified." in white Butler, three numbers in
/// Brandon with gold labels, then "Join me on The Simplicity Challenge®" and @simplified.
struct RecapCard: View {
    let recap: ProgressStore.MonthRecap

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / 252
            VStack(spacing: 0) {
                IconCheck(size: 70 * k)
                    .padding(.top, 72 * k)
                Text(recap.month.formatted(.dateTime.month(.wide)) + ",\nsimplified.")
                    .font(Typeface.display(30 * k))
                    .lineSpacing(-1 * k)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 16 * k)
                HStack(alignment: .top, spacing: 0) {   // numbers line up; every label is two lines (Dec 15)
                    stat("\(recap.tasks)", "Tasks\ndone", k)
                    stat("\(recap.bestStreak)", "Best\nstreak", k)
                    stat("\(recap.stickers)", "Gold stars\nearned", k)
                }
                .padding(.horizontal, 18 * k)
                .padding(.top, 22 * k)
                (Text("Join me on\nThe Simplicity Challenge")
                 + Text("®").font(Typeface.display(7 * k)).baselineOffset(6 * k))
                    .font(Typeface.display(13.5 * k))
                    .lineSpacing(2 * k)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.top, 22 * k)
                Text("@simplified")
                    .font(Typeface.body(9 * k))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 8 * k)
                Spacer(minLength: 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color(hex: 0x3E9FD6))   // carolina, not navy (Emily, Dec 17)
        }
    }

    private func stat(_ value: String, _ label: String, _ k: CGFloat) -> some View {
        VStack(spacing: 5 * k) {
            Text(value)
                .font(.custom("BrandonGrotesque-Bold", size: 30 * k))
                .foregroundStyle(.white)
                .monospacedDigit()
            Text(label.uppercased())
                .font(.custom("BrandonGrotesque-Bold", size: 7.5 * k))
                .tracking(1.2 * k)
                .foregroundStyle(.white.opacity(0.9))   // gold won't read on carolina
                .multilineTextAlignment(.center)
                .fixedSize()
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }
}
