import SwiftUI
import UIKit
import ImageIO

// MARK: - Persistent appearance

enum AppColorTheme {
    case pink

    static var selected: AppColorTheme { .pink }
    var preferredColorScheme: ColorScheme { .dark }

    var accent: Color { Color(red: 1.0, green: 0.13, blue: 0.70) }

    var pageBackground: Color { Color(red: 0.012, green: 0.019, blue: 0.045) }

    var cardBackground: Color { Color(red: 0.052, green: 0.066, blue: 0.105) }

    var secondarySurface: Color { Color(red: 0.078, green: 0.094, blue: 0.145) }

    var border: Color { Color.white.opacity(0.17) }
}

enum AppTheme {
    static var accent: Color { AppColorTheme.selected.accent }
    static var pageBackground: Color { AppColorTheme.selected.pageBackground }
    static var cardBackground: Color { AppColorTheme.selected.cardBackground }
    static var secondarySurface: Color { AppColorTheme.selected.secondarySurface }
    static var consoleBackground: Color { AppColorTheme.selected.secondarySurface }
    static var border: Color { AppColorTheme.selected.border }

    static let pageInset: CGFloat = 18
    static let rowIconSize: CGFloat = 17
    static let rowIconFrame: CGFloat = 34
    static let fileRowIconSize: CGFloat = 17
    static let fileRowIconFrame: CGFloat = 34
    static let fileRowHeight: CGFloat = 64
    static let appIconSize: CGFloat = 36
    static let emptyIconSize: CGFloat = 32
    static let selectionIconSize: CGFloat = 19
    static let contentCardCornerRadius: CGFloat = 22
    static let contentCardInset: CGFloat = 18
    static let contentCardPadding: CGFloat = 18
}

// MARK: - Shared surfaces and controls

struct AppCardBorder: View {
    var cornerRadius: CGFloat = AppTheme.contentCardCornerRadius

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(AppTheme.border, lineWidth: 0.8)
            .accessibilityHidden(true)
    }
}

struct AppCardSurface: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.contentCardCornerRadius
    var padding: CGFloat = AppTheme.contentCardPadding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                AppTheme.cardBackground,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay { AppCardBorder(cornerRadius: cornerRadius) }
            .shadow(color: .black.opacity(0.055), radius: 16, x: 0, y: 7)
    }
}

extension View {
    func appCardSurface(
        cornerRadius: CGFloat = AppTheme.contentCardCornerRadius,
        padding: CGFloat = AppTheme.contentCardPadding
    ) -> some View {
        modifier(AppCardSurface(cornerRadius: cornerRadius, padding: padding))
    }
}

struct AppPressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct AppSectionHeading: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct AppRowIcon: View {
    let systemName: String
    var tint: Color = AppTheme.accent
    var symbolSize: CGFloat = AppTheme.rowIconSize
    var frameSize: CGFloat = AppTheme.rowIconFrame

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(tint.opacity(0.13))
            Image(systemName: systemName)
                .font(.system(size: symbolSize, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }
}

struct AppSearchField: View {
    @Binding var text: String
    let prompt: String
    let clearLabel: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.accent.opacity(0.82))
                .accessibilityHidden(true)

            TextField(prompt, text: $text)
                .font(.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.tertiary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(
            AppTheme.secondarySurface,
            in: RoundedRectangle(cornerRadius: 15, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 0.7)
        }
        .padding(.horizontal, AppTheme.pageInset)
        .padding(.vertical, 9)
        .background(.bar)
    }
}

struct AppLogo: View {
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.accent.opacity(0.84),
                            Color(red: 0.30, green: 0.23, blue: 0.62).opacity(0.72)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: "sparkles")
                .font(.system(size: size * 0.43, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .white.opacity(0.38), radius: 8, x: 0, y: 0)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                .strokeBorder(.white.opacity(0.30), lineWidth: 0.8)
        }
        .accessibilityHidden(true)
    }
}

enum AppBannerSelection {
    static let storageKey = "appearance.selectedBannerIndex"
    static let defaultIndex = 0
    static let resourceNames = (1...2).map { String(format: "banner_%02d", $0) }

    static func normalizedIndex(_ index: Int) -> Int {
        let count = resourceNames.count
        return ((index % count) + count) % count
    }

    static func resourceName(at index: Int) -> String {
        resourceNames[normalizedIndex(index)]
    }
}

struct RoomBannerArtwork: View {
    @AppStorage(AppBannerSelection.storageKey)
    private var selectedBannerIndex = AppBannerSelection.defaultIndex

    var aspectRatio: CGFloat = 1.82
    var width: CGFloat? = nil
    var height: CGFloat? = nil
    var radius: CGFloat = 26
    var resourceName: String? = nil

    private var artwork: some View {
        ZStack {
            Color.black.opacity(0.24)

            AnimatedGIFView(
                resourceName: resourceName ?? AppBannerSelection.resourceName(at: selectedBannerIndex),
                maximumPixelSize: 960,
                contentMode: .scaleAspectFit
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            LinearGradient(
                colors: [.clear, .black.opacity(0.38)],
                startPoint: .center,
                endPoint: .bottom
            )

            Circle()
                .fill(AppTheme.accent.opacity(0.16))
                .frame(width: 170, height: 170)
                .blur(radius: 48)
                .offset(x: 145, y: -50)
                .blendMode(.screen)
        }
    }

    var body: some View {
        Group {
            if let height {
                DiscordBannerFrame(radius: radius) {
                    artwork
                        .frame(width: width, height: height)
                        .clipped()
                }
            } else {
                DiscordBannerFrame(radius: radius) {
                    artwork
                        .frame(maxWidth: .infinity)
                        .aspectRatio(aspectRatio, contentMode: .fit)
                        .clipped()
                }
            }
        }
        .accessibilityLabel("Banner animado selecionado")
    }
}

/// Renders an embedded GIF while keeping frame decoding off the main thread.
struct AnimatedGIFView: UIViewRepresentable {
    let resourceName: String
    var maximumPixelSize: Int = 720
    var contentMode: UIView.ContentMode = .scaleAspectFill

    final class Coordinator {
        var requestedKey: String?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = contentMode
        view.clipsToBounds = true
        view.backgroundColor = .clear
        view.accessibilityIgnoresInvertColors = true
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        let key = "\(resourceName)-\(maximumPixelSize)"
        guard context.coordinator.requestedKey != key else { return }
        context.coordinator.requestedKey = key
        uiView.stopAnimating()
        uiView.animationImages = nil
        uiView.image = nil

        let coordinator = context.coordinator
        DispatchQueue.global(qos: .userInitiated).async {
            let image = AnimatedGIFLoader.image(
                named: resourceName,
                maximumPixelSize: maximumPixelSize
            )
            DispatchQueue.main.async {
                guard coordinator.requestedKey == key else { return }
                guard let image else { return }
                if let frames = image.images, frames.count > 1 {
                    uiView.animationImages = frames
                    uiView.animationDuration = image.duration
                    uiView.animationRepeatCount = 0
                    uiView.startAnimating()
                } else {
                    uiView.image = image
                }
            }
        }
    }

    static func dismantleUIView(_ uiView: UIImageView, coordinator: Coordinator) {
        uiView.stopAnimating()
        uiView.animationImages = nil
    }
}

private enum AnimatedGIFLoader {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(named resourceName: String, maximumPixelSize: Int) -> UIImage? {
        let cacheKey = "\(resourceName)-\(maximumPixelSize)" as NSString
        if let cached = cache.object(forKey: cacheKey) { return cached }
        guard let url = Bundle.main.url(
            forResource: resourceName,
            withExtension: "gif",
            subdirectory: "Banners"
        ), let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }

        let frameCount = CGImageSourceGetCount(source)
        guard frameCount > 0 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        var frames: [UIImage] = []
        var totalDuration: TimeInterval = 0

        for index in 0..<frameCount {
            guard let cgFrame = CGImageSourceCreateThumbnailAtIndex(
                source,
                index,
                options as CFDictionary
            ) else { continue }
            frames.append(UIImage(cgImage: cgFrame))

            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as NSDictionary?
            let gifProperties = properties?[kCGImagePropertyGIFDictionary] as? NSDictionary
            let unclamped = (gifProperties?[kCGImagePropertyGIFUnclampedDelayTime] as? NSNumber)?.doubleValue
            let clamped = (gifProperties?[kCGImagePropertyGIFDelayTime] as? NSNumber)?.doubleValue
            totalDuration += max(unclamped ?? clamped ?? 0.08, 0.035)
        }

        guard let animated = UIImage.animatedImage(
            with: frames,
            duration: max(totalDuration, 0.1)
        ) else { return nil }
        cache.setObject(animated, forKey: cacheKey)
        return animated
    }
}
