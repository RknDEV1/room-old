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
            shape.fill(Color(red: 0.072, green: 0.008, blue: 0.045).opacity(0.58))

            if let tint {
                shape.fill(tint.opacity(focused ? 0.18 : 0.08))
            }

            shape.fill(
                LinearGradient(
                    colors: [
                        AppTheme.accent.opacity(focused ? max(fill, 0.19) : max(fill * 0.42, 0.06)),
                        .clear,
                        .white.opacity(fill * 0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            shape.fill(
                LinearGradient(
                    colors: [
                        .white.opacity(focused ? 0.16 : 0.10),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            )

            shape.stroke(
                AppTheme.accent.opacity(focused ? 0.68 : max(stroke * 0.78, 0.12)),
                lineWidth: focused ? 1.1 : 0.7
            )

            if focused, let tint {
                shape.stroke(tint.opacity(0.55), lineWidth: 1.1)
            }
        }
        .compositingGroup()
        .shadow(
            color: .black.opacity(focused ? 0.34 : 0.22),
            radius: focused ? 18 : 14,
            x: 0,
            y: focused ? 8 : 6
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
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(
                .spring(response: 0.26, dampingFraction: 0.82),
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
                            AppTheme.accent.opacity(0.56),
                            .white.opacity(0.05),
                            AppTheme.accent.opacity(0.24)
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
        Text(title.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .tracking(1.6)
            .foregroundStyle(
                AppTheme.accent.opacity(0.88)
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 2)
            .padding(.top, 2)
    }
}
