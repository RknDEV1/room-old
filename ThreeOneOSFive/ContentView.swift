
import SwiftUI
import UIKit

private enum RoomMainTab: Int, CaseIterable, Identifiable {
    case functions
    case matches
    case info

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .functions: return "Funções"
        case .matches: return "Partidas"
        case .info: return "Info"
        }
    }

    var symbol: String {
        switch self {
        case .functions: return "square.grid.2x2.fill"
        case .matches: return "gamecontroller.fill"
        case .info: return "person.crop.circle.fill"
        }
    }
}

struct ContentView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var patchDraftCoordinator: PatchDraftCoordinator
    @EnvironmentObject private var patchStore: PatchProjectStore
    @EnvironmentObject private var repositoryStore: PackageRepositoryStore

    @AppStorage(AppColorTheme.storageKey)
    private var themeRawValue = AppColorTheme.default.rawValue

    @State private var selectedTab: RoomMainTab = .functions
    @State private var showSettings = false
    @State private var showLogs = false
    @State private var swipeDirection: CGFloat = 1

    private var selectedTheme: AppColorTheme {
        AppColorTheme(rawValue: themeRawValue) ?? .default
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.045, blue: 0.085),
                    Color(red: 0.012, green: 0.018, blue: 0.035)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ZStack {
                    switch selectedTab {
                    case .functions:
                        RoomFunctionsScreen()
                    case .matches:
                        RoomMatchesScreen()
                    case .info:
                        RoomInfoScreen(
                            onOpenSettings: { showSettings = true },
                            onOpenLogs: { showLogs = true },
                            onChangeTheme: cycleAppTheme
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(selectedTab)
                .transition(
                    .asymmetric(
                        insertion: .offset(x: swipeDirection * 35)
                            .combined(with: .opacity),
                        removal: .offset(x: -swipeDirection * 35)
                            .combined(with: .opacity)
                    )
                )

                tabBar
            }
        }
        .preferredColorScheme(selectedTheme.preferredColorScheme)
        .tint(selectedTheme.accent)
        .environment(\.cycleAppTheme, cycleAppTheme)
        .simultaneousGesture(pagingGesture)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showLogs) {
            LogView()
        }
        .patchStorePresentation(patchStore)
        .repositoryStorePresentation(repositoryStore, patchStore: patchStore)
    }

    private var header: some View {
        HStack(spacing: 12) {
            AppLogo(size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text("3105")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                Text("ROOM")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(2.2)
                    .foregroundStyle(.white.opacity(0.48))
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(
                        Circle().stroke(.white.opacity(0.12), lineWidth: 1)
                    )
            }
            .buttonStyle(DiscordGlassButtonStyle(radius: 21))
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }

    private var tabBar: some View {
        HStack(spacing: 8) {
            ForEach(RoomMainTab.allCases) { tab in
                Button {
                    select(tab)
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 18, weight: .semibold))

                        Text(tab.title)
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(
                        selectedTab == tab
                            ? .white
                            : .white.opacity(0.48)
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background {
                        if selectedTab == tab {
                            RoundedRectangle(
                                cornerRadius: 16,
                                style: .continuous
                            )
                            .fill(Color.white.opacity(0.12))
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 16,
                                    style: .continuous
                                )
                                .strokeBorder(
                                    Color.white.opacity(0.18),
                                    lineWidth: 0.8
                                )
                            }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background {
            DiscordGlassBackground(radius: 22, fill: 0.12)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private var pagingGesture: some Gesture {
        DragGesture(minimumDistance: 26)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                let width = UIScreen.main.bounds.width

                let fromEdge =
                    value.startLocation.x <= 32 ||
                    value.startLocation.x >= width - 32

                guard fromEdge else { return }
                guard abs(dx) > 56, abs(dx) > abs(dy) * 1.5 else {
                    return
                }

                let nextRawValue =
                    selectedTab.rawValue + (dx < 0 ? 1 : -1)

                guard let next = RoomMainTab(rawValue: nextRawValue) else {
                    return
                }

                swipeDirection = dx < 0 ? 1 : -1
                DiscordVisualHaptics.select()

                withAnimation(
                    reduceMotion
                        ? nil
                        : .spring(response: 0.36, dampingFraction: 0.86)
                ) {
                    selectedTab = next
                }
            }
    }

    private func select(_ tab: RoomMainTab) {
        guard selectedTab != tab else { return }

        swipeDirection = tab.rawValue > selectedTab.rawValue ? 1 : -1
        DiscordVisualHaptics.select()

        withAnimation(
            reduceMotion
                ? nil
                : .spring(response: 0.36, dampingFraction: 0.86)
        ) {
            selectedTab = tab
        }
    }

    private func cycleAppTheme() {
        let next = selectedTheme.next
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            themeRawValue = next.rawValue
        }
        DiscordVisualHaptics.select()
    }
}

// MARK: - Funções

private struct RoomFunctionsScreen: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                DiscordBannerFrame {
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(
                            colors: [
                                Color(red: 0.20, green: 0.30, blue: 0.58),
                                Color(red: 0.10, green: 0.12, blue: 0.27),
                                Color(red: 0.035, green: 0.045, blue: 0.085)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )

                        Circle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 190, height: 190)
                            .blur(radius: 2)
                            .offset(x: 210, y: -35)

                        VStack(alignment: .leading, spacing: 5) {
                            Text("ROOM")
                                .font(.system(size: 26, weight: .black))
                                .tracking(2)

                            Text("FUNCTIONS")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(3)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        .foregroundStyle(.white)
                        .padding(20)
                    }
                    .frame(height: 155)
                }

                DiscordSectionEyebrow(title: "Funções")

                RoomPlaceholderCard(
                    symbol: "square.grid.2x2.fill",
                    title: "Área de funções",
                    subtitle: "Novos recursos serão apresentados aqui."
                )

                RoomPlaceholderCard(
                    symbol: "sparkles",
                    title: "Em desenvolvimento",
                    subtitle: "Esta área está reservada para os próximos recursos."
                )
            }
            .padding(.horizontal, 17)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Partidas

private struct RoomMatchesScreen: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                DiscordBannerFrame {
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(
                            colors: [
                                Color(red: 0.25, green: 0.20, blue: 0.48),
                                Color(red: 0.10, green: 0.12, blue: 0.28),
                                Color(red: 0.035, green: 0.045, blue: 0.085)
                            ],
                            startPoint: .topTrailing,
                            endPoint: .bottomLeading
                        )

                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 82, weight: .light))
                            .foregroundStyle(.white.opacity(0.10))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.trailing, 24)
                            .padding(.bottom, 22)

                        VStack(alignment: .leading, spacing: 5) {
                            Text("MATCHES")
                                .font(.system(size: 25, weight: .black))
                                .tracking(2)

                            Text("PARTIDAS")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(3)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        .foregroundStyle(.white)
                        .padding(20)
                    }
                    .frame(height: 155)
                }

                DiscordSectionEyebrow(title: "Partidas")

                RoomPlaceholderCard(
                    symbol: "gamecontroller.fill",
                    title: "Área de partidas",
                    subtitle: "A interface de partidas será preparada aqui."
                )

                RoomPlaceholderCard(
                    symbol: "clock.fill",
                    title: "Em desenvolvimento",
                    subtitle: "Nenhuma operação de partida está ativa nesta versão."
                )
            }
            .padding(.horizontal, 17)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Info

private struct RoomInfoScreen: View {
    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void
    let onChangeTheme: () -> Void

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    AppLogo(size: 62)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("3105 ROOM")
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundStyle(.white)

                        Text("Informações do aplicativo")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                    }

                    Spacer()
                }
                .padding(16)
                .discordGlass(radius: 20)

                DiscordSectionEyebrow(title: "Dispositivo")

                VStack(spacing: 0) {
                    RoomInfoRow(
                        symbol: "iphone",
                        title: "Modelo",
                        value: UIDevice.current.model
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: "gearshape",
                        title: "Versão do iOS",
                        value: UIDevice.current.systemVersion
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: "person.text.rectangle",
                        title: "Nome do dispositivo",
                        value: UIDevice.current.name
                    )
                }
                .padding(.horizontal, 14)
                .discordGlass(radius: 18)

                DiscordSectionEyebrow(title: "Aplicativo")

                VStack(spacing: 0) {
                    RoomInfoRow(
                        symbol: "app",
                        title: "Versão",
                        value: appVersion
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: "number",
                        title: "Build",
                        value: buildNumber
                    )
                }
                .padding(.horizontal, 14)
                .discordGlass(radius: 18)

                DiscordSectionEyebrow(title: "Personalização")

                Button(action: onChangeTheme) {
                    Label("Alterar aparência", systemImage: "paintpalette")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(DiscordGlassButtonStyle(radius: 15))

                DiscordSectionEyebrow(title: "Aplicativo")

                VStack(spacing: 10) {
                    Button(action: onOpenSettings) {
                        Label("Configurações", systemImage: "gearshape.fill")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(DiscordGlassButtonStyle(radius: 15))

                    Button(action: onOpenLogs) {
                        Label("Registros", systemImage: "doc.text.magnifyingglass")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(DiscordGlassButtonStyle(radius: 15))
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)

                Text("3105 ROOM")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.35))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 17)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
    }
}

// MARK: - Shared visual components

private struct RoomPlaceholderCard: View {
    let symbol: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.52))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .discordGlass(radius: 18)
    }
}

private struct RoomInfoRow: View {
    let symbol: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 30)

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.68))

            Spacer()

            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.vertical, 15)
    }
}
