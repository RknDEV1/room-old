import SwiftUI
import UIKit
import ImageIO

// MARK: - Persistent appearance

enum AppColorTheme: String, CaseIterable, Identifiable {
    case black
    case gray
    case white
    case pink

    static let storageKey = "appearance.colorTheme"
    static let `default` = AppColorTheme.gray

    var id: String { rawValue }
    var titleKey: String { "appearance.theme_\(rawValue)" }
    var next: AppColorTheme {
        guard let index = Self.allCases.firstIndex(of: self) else { return .black }
        return Self.allCases[(index + 1) % Self.allCases.count]
    }

    var preferredColorScheme: ColorScheme {
        switch self {
        case .black, .gray: return .dark
        case .white, .pink: return .light
        }
    }

    var accent: Color {
        switch self {
        case .black: return Color(red: 0.94, green: 0.94, blue: 0.94)
        case .gray: return Color(red: 0.78, green: 0.78, blue: 0.78)
        case .white: return Color(red: 0.20, green: 0.20, blue: 0.20)
        case .pink: return Color(red: 0.76, green: 0.23, blue: 0.43)
        }
    }

    var pageBackground: Color {
        switch self {
        case .black: return Color(red: 0.035, green: 0.035, blue: 0.035)
        case .gray: return Color(red: 0.105, green: 0.105, blue: 0.105)
        case .white: return Color(red: 0.955, green: 0.955, blue: 0.955)
        case .pink: return Color(red: 1.0, green: 0.95, blue: 0.968)
        }
    }

    var cardBackground: Color {
        switch self {
        case .black: return Color(red: 0.085, green: 0.085, blue: 0.085)
        case .gray: return Color(red: 0.155, green: 0.155, blue: 0.155)
        case .white: return Color.white
        case .pink: return Color(red: 1.0, green: 0.985, blue: 0.991)
        }
    }

    var secondarySurface: Color {
        switch self {
        case .black: return Color(red: 0.13, green: 0.13, blue: 0.13)
        case .gray: return Color(red: 0.20, green: 0.20, blue: 0.20)
        case .white: return Color(red: 0.91, green: 0.91, blue: 0.91)
        case .pink: return Color(red: 0.98, green: 0.89, blue: 0.925)
        }
    }

    var border: Color {
        switch self {
        case .black, .gray: return Color.white.opacity(0.11)
        case .white: return Color.black.opacity(0.075)
        case .pink: return Color(red: 0.67, green: 0.24, blue: 0.42).opacity(0.13)
        }
    }

    static var selected: AppColorTheme {
        guard let rawValue = UserDefaults.standard.string(forKey: storageKey),
              let theme = AppColorTheme(rawValue: rawValue) else {
            return .default
        }
        return theme
    }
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

private struct AppThemeCycleActionKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var cycleAppTheme: () -> Void {
        get { self[AppThemeCycleActionKey.self] }
        set { self[AppThemeCycleActionKey.self] = newValue }
    }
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
        Group {
            if let icon = UIImage(named: "AppIcon60x60")
                ?? Bundle.main.path(forResource: "AppIcon60x60@2x", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
                ?? UIImage(named: "AppIcon") {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "slider.horizontal.3")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(AppColorTheme.selected.preferredColorScheme == .dark ? .black : .white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
        .accessibilityHidden(true)
    }
}

enum AppBannerSelection {
    static let storageKey = "appearance.selectedBannerIndex"
    static let defaultIndex = 0
    static let resourceNames = (1...5).map { String(format: "banner_%02d", $0) }

    static func normalizedIndex(_ index: Int) -> Int {
        let count = resourceNames.count
        return ((index % count) + count) % count
    }

    static func resourceName(at index: Int) -> String {
        resourceNames[normalizedIndex(index)]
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
