import SwiftUI
import UIKit

enum DiscordVisualHaptics {
    static func select() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func tap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
}

struct DiscordCutCornerShape: Shape {
    var cut: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        let c = min(cut, min(rect.width, rect.height) / 3)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        p.closeSubpath()
        return p
    }
}

struct DiscordGlassBackground: View {
    var radius: CGFloat = 18
    var cut: CGFloat = 0
    var tint: Color? = nil
    var focused = false
    var fill: Double = 0.14
    var stroke: Double = 0.20

    @ViewBuilder
    var body: some View {
        if cut > 0 {
            glass(shape: DiscordCutCornerShape(cut: cut))
        } else {
            glass(shape: RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }

    private func glass<S: Shape>(shape: S) -> some View {
        ZStack {
            shape.fill(.ultraThinMaterial)
            shape.fill(Color(red: 0.025, green: 0.038, blue: 0.078).opacity(0.34))

            if let tint {
                shape.fill(tint.opacity(focused ? 0.16 : 0.045))
            }

            shape.fill(
                LinearGradient(
                    colors: [
                        AppTheme.accent.opacity(focused ? max(fill * 0.78, 0.16) : max(fill * 0.18, 0.025)),
                        .clear,
                        .white.opacity(fill * 0.30)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            shape.fill(
                LinearGradient(
                    colors: [
                        .white.opacity(focused ? 0.24 : 0.14),
                        .white.opacity(0.025),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            )

            shape.stroke(
                LinearGradient(
                    colors: [
                        .white.opacity(focused ? 0.48 : 0.27),
                        .white.opacity(0.07),
                        AppTheme.accent.opacity(focused ? 0.48 : max(stroke * 0.42, 0.08))
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: focused ? 1.1 : 0.7
            )

            if focused, let tint {
                shape.stroke(tint.opacity(0.55), lineWidth: 1.1)
            }
        }
        .compositingGroup()
        .shadow(
            color: .black.opacity(focused ? 0.40 : 0.27),
            radius: focused ? 22 : 16,
            x: 0,
            y: focused ? 10 : 7
        )
    }
}

private struct DiscordGlassSurfaceModifier: ViewModifier {
    var radius: CGFloat
    var cut: CGFloat
    var opacity: Double
    var tint: Color?
    var focused: Bool

    func body(content: Content) -> some View {
        content.background {
            DiscordGlassBackground(
                radius: radius,
                cut: cut,
                tint: tint,
                focused: focused,
                fill: opacity
            )
        }
    }
}

extension View {
    func discordGlass(
        radius: CGFloat = 18,
        cut: CGFloat = 0,
        opacity: Double = 0.14,
        tint: Color? = nil,
        focused: Bool = false
    ) -> some View {
        modifier(
            DiscordGlassSurfaceModifier(
                radius: radius,
                cut: cut,
                opacity: opacity,
                tint: tint,
                focused: focused
            )
        )
    }
}

struct DiscordGlassButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var radius: CGFloat = 16
    var cut: CGFloat = 0
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                DiscordGlassBackground(
                    radius: radius,
                    cut: cut,
                    tint: tint ?? AppTheme.accent,
                    focused: configuration.isPressed,
                    fill: configuration.isPressed ? 0.22 : 0.12
                )
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(
                reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.82),
                value: configuration.isPressed
            )
    }
}

struct DiscordBannerFrame<Content: View>: View {
    var radius: CGFloat = 26
    @ViewBuilder var content: Content

    var body: some View {
        content
            .clipShape(
                RoundedRectangle(
                    cornerRadius: radius,
                    style: .continuous
                )
            )
            .overlay(alignment: .bottom) {
                LinearGradient(
                    colors: [.clear, .black.opacity(0.58)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 72)
                .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: radius,
                    style: .continuous
                )
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.42),
                            .white.opacity(0.06),
                            AppTheme.accent.opacity(0.36)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
            }
            .compositingGroup()
            .shadow(
                color: .black.opacity(0.42),
                radius: 26,
                x: 0,
                y: 12
            )
    }
}

struct DiscordSectionEyebrow: View {
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Capsule()
                .fill(AppTheme.accent.opacity(0.36))
                .frame(width: 24, height: 1)

            Text(title.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.6)
                .foregroundStyle(AppTheme.accent.opacity(0.9))
                .fixedSize()

            Capsule()
                .fill(AppTheme.accent.opacity(0.36))
                .frame(width: 24, height: 1)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }
}
