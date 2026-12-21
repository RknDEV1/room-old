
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
    }
    .padding(.horizontal, 17)
    .padding(.top, 12)
    .padding(.bottom, 12)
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


// MARK: - Catálogo oficial

private struct RoomCatalogItem: Identifiable {
    let id: String
    let name: String
    let description: String
    let symbol: String
}

// MARK: - Funções

private struct RoomFunctionsScreen: View {
    // Os itens oficiais serão adicionados futuramente a partir do ZIP fornecido.
    private let items: [RoomCatalogItem] = []

    var body: some View {
        RoomCatalogScreen(
            title: "ROOM",
            subtitle: "FUNCTIONS",
            category: "Funções",
            symbol: "square.grid.2x2.fill",
            items: items
        )
    }
}

// MARK: - Partidas

private struct RoomMatchesScreen: View {
    // Os itens oficiais serão adicionados futuramente a partir do ZIP fornecido.
    private let items: [RoomCatalogItem] = []

    var body: some View {
        RoomCatalogScreen(
            title: "MATCHES",
            subtitle: "PARTIDAS",
            category: "Partidas",
            symbol: "gamecontroller.fill",
            items: items
        )
    }
}

// MARK: - Tela compartilhada do catálogo

private struct RoomCatalogScreen: View {
    let title: String
    let subtitle: String
    let category: String
    let symbol: String
    let items: [RoomCatalogItem]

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

                        Image(systemName: symbol)
                            .font(.system(size: 82, weight: .light))
                            .foregroundStyle(.white.opacity(0.10))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.trailing, 24)
                            .padding(.bottom, 22)

                        VStack(alignment: .leading, spacing: 5) {
                            Text(title)
                                .font(.system(size: 25, weight: .black))
                                .tracking(2)

                            Text(subtitle)
                                .font(.system(size: 10, weight: .bold))
                                .tracking(3)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                        .foregroundStyle(.white)
                        .padding(20)
                    }
                    .frame(height: 155)
                }

                DiscordSectionEyebrow(title: category)

                if items.isEmpty {
                    RoomCatalogEmptyState(category: category)
                } else {
                    ForEach(items) { item in
                        RoomPlaceholderCard(
                            symbol: item.symbol,
                            title: item.name,
                            subtitle: item.description
                        )
                    }
                }
            }
            .padding(.horizontal, 17)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Estado vazio do catálogo

private struct RoomCatalogEmptyState: View {
    let category: String

    var body: some View {
        VStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 66, height: 66)

                Circle()
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    .frame(width: 66, height: 66)

                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
            }

            Text("CATÁLOGO OFICIAL")
                .font(.system(size: 9, weight: .heavy))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.58))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(.white.opacity(0.07)))

            VStack(spacing: 6) {
                Text("Estamos preparando tudo")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)

                Text("O catálogo de \(category) será disponibilizado em uma futura atualização.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.52))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 27)
        .padding(.horizontal, 22)
        .discordGlass(radius: 20)
    }
}

// MARK: - Info

private struct RoomInfoScreen: View {
    let onOpenLogs: () -> Void
    let onChangeTheme: () -> Void

    @AppStorage(AppBannerSelection.storageKey)
    private var selectedBannerIndex = AppBannerSelection.defaultIndex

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

                DiscordSectionEyebrow(title: "GIF do banner")

                Text("Escolha o GIF que aparece no banner da tela inicial.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)

                bannerPicker

                DiscordSectionEyebrow(title: "Diagnóstico")

                Button(action: onOpenLogs) {
                    Label("Registros", systemImage: "doc.text.magnifyingglass")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(DiscordGlassButtonStyle(radius: 15))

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

    private var bannerPicker: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible())],
            spacing: 10
        ) {
            ForEach(AppBannerSelection.resourceNames.indices, id: \.self) { index in
                RoomBannerOption(
                    index: index,
                    resourceName: AppBannerSelection.resourceName(at: index),
                    isSelected: AppBannerSelection.normalizedIndex(selectedBannerIndex) == index
                ) {
                    UISelectionFeedbackGenerator().selectionChanged()
                    selectedBannerIndex = index
                }
            }
        }
        .padding(10)
        .discordGlass(radius: 18)
    }
}

private struct RoomBannerOption: View {
    let index: Int
    let resourceName: String
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    AnimatedGIFView(
                        resourceName: resourceName,
                        maximumPixelSize: 240
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 82)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(.white.opacity(0.12), lineWidth: 0.8)
                    }

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(.black.opacity(0.55), in: Circle())
                            .padding(6)
                    }
                }

                Text("GIF \(index + 1)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .background(
                .white.opacity(isSelected ? 0.14 : 0.055),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        .white.opacity(isSelected ? 0.48 : 0.10),
                        lineWidth: isSelected ? 1.4 : 0.8
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Banner GIF \(index + 1)")
        .accessibilityValue(isSelected ? "Selecionado" : "Disponível")
        .accessibilityHint("Seleciona este GIF para o banner da tela inicial.")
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
