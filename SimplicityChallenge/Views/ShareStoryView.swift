import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// "Share to Stories" (screen 8b): a story-size card that points friends to the app.
struct ShareStorySheet: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showFallback = false

    var body: some View {
        let card = StoryCard(
            label: storyLabel,
            title: library.task(ref).title,
            line: "15 minutes well spent.",
            streak: progress.data.streaksOn ? progress.streak : 0,
            color: library.color(ref)
        )
        VStack(spacing: 16) {
            Eyebrow("Share your win", color: Palette.gold)
                .padding(.top, 30)
            card
                .frame(width: 224, height: 398)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: Palette.navy.opacity(0.3), radius: 16, y: 10)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.rule, lineWidth: 1))
            Button("Share to Instagram Stories") { share(card) }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 6)
            Text("We'll copy your App Store link, so you can add a link sticker for friends.")
                .font(Typeface.body(13))
                .foregroundStyle(Palette.gray)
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

    private var storyLabel: String {
        switch ref {
        case .dated:
            library.label(ref).contains("Day")
                ? library.label(ref)
                : "\(ref.date?.formatted(.dateTime.month(.abbreviated).day()) ?? "Today") · done"
        case .challenge(let id, let day): "\(library.challenge(id)?.name ?? "Challenge") · Day \(day)"
        }
    }

    /// Renders the card at story size (1080 × 1920) and hands it to Instagram.
    @MainActor
    private func share(_ card: StoryCard) {
        let renderer = ImageRenderer(content: card.frame(width: 360, height: 640))
        renderer.scale = 3
        guard let rendered = renderer.uiImage, let png = rendered.pngData() else { return }
        image = rendered

        guard !AppConfig.facebookAppID.isEmpty,
              let url = URL(string: "instagram-stories://share?source_application=\(AppConfig.facebookAppID)") else {
            showFallback = true
            return
        }
        UIPasteboard.general.setItems(
            [[
                "com.instagram.sharedSticker.backgroundImage": png,
                UTType.url.identifier: AppConfig.appStoreURL.absoluteString
            ]],
            options: [.expirationDate: Date().addingTimeInterval(5 * 60)]
        )
        UIApplication.shared.open(url) { opened in
            if opened {
                dismiss()
                // After Instagram has the image, leave the link on the clipboard for a link sticker.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    UIPasteboard.general.url = AppConfig.appStoreURL
                }
            } else {
                showFallback = true
            }
        }
    }
}

/// When Instagram isn't installed (or before the Facebook App ID is set): the usual share sheet.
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

/// The story card itself. Clean and grown-up: scalloped blue header with the logo,
/// a check in the day's color, the task between gold hairlines, a navy "Join me" footer.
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
                SimplifiedLogo(height: 24 * k)
                    .padding(.top, 22 * k)
                    .padding(.bottom, 28 * k)
                    .frame(maxWidth: .infinity)
                    .background(Palette.sky)
                    .scallopedBottom(Palette.sky, radius: 5.7 * k)
                Circle()
                    .fill(color)
                    .frame(width: 44 * k, height: 44 * k)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 20 * k, weight: .bold)).foregroundStyle(.white))
                    .padding(.top, 58 * k)
                HairlineLabel(text: label, size: 8.5 * k, line: 22 * k)
                    .padding(.top, 20 * k)
                Text(title)
                    .font(Typeface.display(26 * k))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18 * k)
                    .padding(.top, 10 * k)
                Text(line)
                    .font(Typeface.permission(12 * k))
                    .foregroundStyle(Palette.inkSoft)
                    .padding(.top, 10 * k)
                if streak > 1 {
                    Eyebrow("\(streak) days in a row", size: 8 * k)
                        .padding(.top, 14 * k)
                }
                Spacer(minLength: 0)
                VStack(spacing: 5 * k) {
                    (Text("Join me on\nThe Simplicity Challenge")
                     + Text("®").font(Typeface.display(7 * k)).baselineOffset(6 * k))
                        .font(Typeface.display(14 * k))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    Text("ONE 15-MIN TASK A DAY · APP STORE")
                        .font(Typeface.label(7.5 * k))
                        .tracking(1.2 * k)
                        .foregroundStyle(Palette.carolina)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 14 * k)
                .padding(.bottom, 15 * k)
                .background(Palette.navy)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.white)
        }
    }
}
