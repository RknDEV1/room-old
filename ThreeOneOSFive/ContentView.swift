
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

    @State private var selectedTab: RoomMainTab = .functions
    @State private var showLogs = false
    @State private var swipeDirection: CGFloat = 1

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 0.012, green: 0.019, blue: 0.045)
                    .ignoresSafeArea()
                RadialGradient(
                    colors: [Color(red: 0.91, green: 0.025, blue: 0.48).opacity(0.16), .clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 460
                )
                .ignoresSafeArea()
                RadialGradient(
                    colors: [Color(red: 0.27, green: 0.36, blue: 0.72).opacity(0.14), .clear],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: 430
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    ZStack {
                        switch selectedTab {
                        case .functions:
                            RoomFunctionsScreen()
                        case .matches:
                            RoomMatchesScreen()
                        case .info:
                            RoomInfoScreen(onOpenLogs: { showLogs = true })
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
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .background(AppTheme.pageBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .simultaneousGesture(pagingGesture)
        .sheet(isPresented: $showLogs) {
            LogView()
        }
        .patchStorePresentation(patchStore)
        .repositoryStorePresentation(repositoryStore, patchStore: patchStore)
        .onAppear(perform: consumeExternalPatchImport)
        .onChange(of: patchDraftCoordinator.importRequest?.id) { _ in
            consumeExternalPatchImport()
        }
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
                            DiscordGlassBackground(
                                radius: 18,
                                tint: AppTheme.accent,
                                focused: true,
                                fill: 0.22,
                                stroke: 0.42
                            )
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background {
            DiscordGlassBackground(radius: 28, fill: 0.12, stroke: 0.34)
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

    private func consumeExternalPatchImport() {
        guard let request = patchDraftCoordinator.importRequest else { return }
        patchDraftCoordinator.clearImport()
        patchStore.importPackage(from: request.source)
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
            title: "Funções",
            subtitle: "Personalize sua experiência",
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
            title: "Partidas",
            subtitle: "Ferramentas para suas partidas",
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

    @AppStorage(AppBannerSelection.storageKey)
    private var selectedBannerIndex = AppBannerSelection.defaultIndex

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                DiscordBannerFrame(radius: 28) {
                    ZStack {
                        AnimatedGIFView(
                            resourceName: AppBannerSelection.resourceName(at: selectedBannerIndex),
                            maximumPixelSize: 960,
                            contentMode: .scaleAspectFill
                        )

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
                    .frame(maxWidth: .infinity)
                    .aspectRatio(2.0, contentMode: .fit)
                    .clipped()
                }

                HStack(alignment: .bottom, spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title.uppercased())
                            .font(.system(size: 27, weight: .heavy, design: .rounded))
                            .tracking(0.5)
                            .foregroundStyle(.white)

                        Text(subtitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }

                    Spacer(minLength: 8)

                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(AppTheme.accent)
                        .frame(width: 46, height: 46)
                        .background(.white.opacity(0.075), in: Circle())
                        .overlay {
                            Circle().strokeBorder(.white.opacity(0.20), lineWidth: 0.8)
                        }
                }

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
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Estado vazio do catálogo

private struct RoomCatalogEmptyState: View {
    let category: String

    var body: some View {
        VStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.14))
                    .frame(width: 66, height: 66)

                Circle()
                    .strokeBorder(AppTheme.accent.opacity(0.30), lineWidth: 1)
                    .frame(width: 66, height: 66)

                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(AppTheme.accent)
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
        .discordGlass(radius: 22, opacity: 0.15, tint: AppTheme.accent)
    }
}

// MARK: - Info

private struct RoomInfoScreen: View {
    let onOpenLogs: () -> Void

    @AppStorage(AppBannerSelection.storageKey)
    private var selectedBannerIndex = AppBannerSelection.defaultIndex

    @State private var showBannerPicker = false
    @State private var showPatchManager = false

    private var minimumOSVersion: String {
        let version = Bundle.main.infoDictionary?["MinimumOSVersion"] as? String ?? "16.0"
        return "iOS \(version) ou posterior"
    }

    private var isDeviceCompatible: Bool {
        let idiom = UIDevice.current.userInterfaceIdiom
        let supportedDevice = idiom == .phone || idiom == .pad
        let supportedOS = ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 16, minorVersion: 0, patchVersion: 0)
        )
        return supportedDevice && supportedOS
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 25, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [AppTheme.accent.opacity(0.72), AppTheme.accent.opacity(0.22)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .strokeBorder(.white.opacity(0.28), lineWidth: 0.8)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Compatibilidade e patches")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Compatibilidade do dispositivo e patches")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .discordGlass(radius: 23, opacity: 0.16, tint: AppTheme.accent)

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
                .discordGlass(radius: 20, opacity: 0.14)

                DiscordSectionEyebrow(title: "Compatibilidade")

                VStack(spacing: 0) {
                    RoomInfoRow(
                        symbol: "iphone.and.ipad",
                        title: "Dispositivos suportados",
                        value: "iPhone e iPad"
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: "gearshape",
                        title: "Sistema mínimo",
                        value: minimumOSVersion
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: isDeviceCompatible ? "checkmark.shield.fill" : "xmark.shield.fill",
                        title: "Este dispositivo",
                        value: isDeviceCompatible ? "Compatível" : "Não compatível"
                    )
                }
                .padding(.horizontal, 14)
                .discordGlass(radius: 20, opacity: 0.14)

                DiscordSectionEyebrow(title: "Patches")

                Text("ROOM está pronto para receber pacotes de patch .3105 por arquivo ou link compatível.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)

                patchManagerButton

                DiscordSectionEyebrow(title: "GIF do banner")

                Text("Escolha qual dos cinco GIFs aparece no banner da tela inicial.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)

                bannerPickerButton

                DiscordSectionEyebrow(title: "Diagnóstico")

                Button(action: onOpenLogs) {
                    Label("Registros", systemImage: "doc.text.magnifyingglass")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(DiscordGlassButtonStyle(radius: 18, tint: AppTheme.accent))
            }
            .padding(.horizontal, 17)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .sheet(isPresented: $showBannerPicker) {
            RoomBannerPickerScreen(selectedBannerIndex: $selectedBannerIndex)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var bannerPickerButton: some View {
        Button {
            DiscordVisualHaptics.tap()
            showBannerPicker = true
        } label: {
            HStack(spacing: 13) {
                Image(systemName: "photo.stack.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.accent.opacity(0.24), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Selecionar GIF do banner")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)

                    Text("GIF \(AppBannerSelection.normalizedIndex(selectedBannerIndex) + 1) selecionado")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.56))
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(DiscordGlassButtonStyle(radius: 20, tint: AppTheme.accent))
        .accessibilityLabel("Selecionar GIF do banner")
        .accessibilityValue("GIF \(AppBannerSelection.normalizedIndex(selectedBannerIndex) + 1) selecionado")
    }

    private var patchManagerButton: some View {
        Button {
            DiscordVisualHaptics.tap()
            showPatchManager = true
        } label: {
            HStack(spacing: 13) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.accent.opacity(0.24), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Abrir biblioteca de patches")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Importar e gerenciar patches recebidos")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.56))
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(DiscordGlassButtonStyle(radius: 20, tint: AppTheme.accent))
        .sheet(isPresented: $showPatchManager) {
            PatchProjectsView(onOpenLogs: onOpenLogs)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct RoomBannerPickerScreen: View {
    @Binding var selectedBannerIndex: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Escolha um dos cinco GIFs enviados para o banner.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.62))
                        .padding(.bottom, 4)

                    ForEach(AppBannerSelection.resourceNames.indices, id: \.self) { index in
                        let isSelected = AppBannerSelection.normalizedIndex(selectedBannerIndex) == index

                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            selectedBannerIndex = index
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Text(String(format: "%02d", index + 1))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                                    .frame(width: 42, height: 42)
                                    .background(AppTheme.accent.opacity(isSelected ? 0.42 : 0.15), in: Circle())

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("GIF \(index + 1)")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.white)

                                    Text(isSelected ? "Em uso no banner" : "Toque para selecionar")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.56))
                                }

                                Spacer(minLength: 8)

                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundStyle(isSelected ? AppTheme.accent : .white.opacity(0.34))
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .discordGlass(
                            radius: 20,
                            opacity: isSelected ? 0.22 : 0.13,
                            tint: AppTheme.accent,
                            focused: isSelected
                        )
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 28)
            }
            .background(AppTheme.pageBackground.ignoresSafeArea())
            .navigationTitle("Escolher banner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(AppTheme.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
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
