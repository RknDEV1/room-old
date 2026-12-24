
import SwiftUI
import UIKit

private enum RoomMainTab: Int, CaseIterable, Identifiable {
    case functions
    case skin
    case info

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .functions: return "Funções"
        case .skin: return "Skin"
        case .info: return "Info"
        }
    }

    var symbol: String {
        switch self {
        case .functions: return "scope"
        case .skin: return "tshirt.fill"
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
                        case .skin:
                            RoomSkinScreen()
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
                    .frame(height: 62)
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
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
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


// MARK: - Funções

private struct RoomFunctionsScreen: View {
    var body: some View {
        PatchFunctionsCatalogView()
    }
}

// MARK: - Skin

private struct RoomSkinScreen: View {
    var body: some View {
        SkinPatchCatalogView()
    }
}

// MARK: - Info

private struct RoomInfoScreen: View {
    let onOpenLogs: () -> Void
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var licenseManager: LicenseManager

    @AppStorage(AppBannerSelection.storageKey)
    private var selectedBannerIndex = AppBannerSelection.defaultIndex

    @State private var showBannerPicker = false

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

    private var isExploitCompatible: Bool {
        appState.kernelExploitApplicable
    }

    private var exploitExecutionStatus: String {
        guard isExploitCompatible else { return "Não compatível" }
        if appState.kernelExploitRunning { return "Executando…" }

        switch appState.exploitStatus {
        case .notStarted:
            return "Pronto para iniciar"
        case .success(let method):
            return "Ativo · \(method)"
        case .failed(_, _):
            return "Falha ao executar"
        case .unsupported(_):
            return "Não compatível"
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 11) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 25, weight: .semibold))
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

                    VStack(spacing: 4) {
                        Text("Compatibilidade")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Dispositivo e exploit")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }

                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .padding(.horizontal, 16)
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

                DiscordSectionEyebrow(title: "Verificação de licença")

                if let license = licenseManager.profile {
                    VStack(spacing: 0) {
                        RoomInfoRow(
                            symbol: "checkmark.shield.fill",
                            title: "Estado",
                            value: "Ativa",
                            valueColor: AppTheme.accent
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "hourglass",
                            title: "Expiração · restante",
                            value: "\(formattedLicenseDate(license.expiresAt)) · \(licenseRemainingTime(license))"
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "person.crop.circle",
                            title: "Conta",
                            value: licenseAccountLabel(license)
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "key.fill",
                            title: "Chave",
                            value: license.maskedKey
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "iphone",
                            title: "Modelo do dispositivo",
                            value: AppInfo.displayMachineName
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "calendar.badge.plus",
                            title: "Ativação",
                            value: formattedLicenseDate(license.activatedAt)
                        )

                        Divider().overlay(.white.opacity(0.08))

                        RoomInfoRow(
                            symbol: "clock",
                            title: "Último login",
                            value: formattedLicenseDate(license.lastLoginAt)
                        )
                    }
                    .padding(.horizontal, 14)
                    .discordGlass(radius: 20, opacity: 0.14)

                    Button {
                        Task { await licenseManager.logout() }
                    } label: {
                        Label("Sair da licença", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(DiscordGlassButtonStyle(radius: 18, tint: AppTheme.accent))
                    .accessibilityHint("Encerra a sessão e volta à verificação de licença.")
                } else {
                    Text("Nenhuma licença ativa encontrada.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.62))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .discordGlass(radius: 18, opacity: 0.14)
                }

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

                DiscordSectionEyebrow(title: "Exploit")

                VStack(spacing: 0) {
                    RoomInfoRow(
                        symbol: isExploitCompatible ? "checkmark.shield.fill" : "xmark.shield.fill",
                        title: "Compatibilidade",
                        value: isExploitCompatible ? "Compatível" : "Não compatível",
                        valueColor: isExploitCompatible ? AppTheme.accent : .white.opacity(0.65)
                    )

                    Divider().overlay(.white.opacity(0.08))

                    RoomInfoRow(
                        symbol: appState.exploitStatus.isSuccess ? "bolt.fill" : "shield.lefthalf.filled",
                        title: "Estado",
                        value: exploitExecutionStatus,
                        valueColor: appState.exploitStatus.isSuccess ? AppTheme.accent : .white
                    )
                }
                .padding(.horizontal, 14)
                .discordGlass(radius: 20, opacity: 0.14)

                DiscordSectionEyebrow(title: "GIF do banner")

                Text("Escolha qual dos dois GIFs aparece no banner da tela inicial.")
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
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $showBannerPicker) {
            RoomBannerPickerScreen(selectedBannerIndex: $selectedBannerIndex)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private func formattedLicenseDate(_ value: String) -> String {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = fractional.date(from: value) ?? {
            let standard = ISO8601DateFormatter()
            standard.formatOptions = [.withInternetDateTime]
            return standard.date(from: value)
        }()
        return date?.formatted(date: .abbreviated, time: .shortened) ?? value
    }

    private func licenseAccountLabel(_ license: RoomLicense) -> String {
        guard let label = license.label?.trimmingCharacters(in: .whitespacesAndNewlines),
              !label.isEmpty else {
            return "Conta \(license.maskedKey)"
        }
        return label
    }

    private func licenseRemainingTime(_ license: RoomLicense) -> String {
        let seconds = max(0, Int((license.expirationDate?.timeIntervalSinceNow) ?? license.remainingSeconds))
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)min" }
        if minutes > 0 { return "\(minutes)min" }
        return "Menos de 1 min"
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
}

private struct RoomBannerPickerScreen: View {
    @Binding var selectedBannerIndex: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Escolha um dos dois GIFs enviados para o banner.")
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

// MARK: - Info visual components

private struct RoomInfoRow: View {
    let symbol: String
    let title: String
    let value: String
    var valueColor: Color = .white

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
                .foregroundStyle(valueColor)
                .lineLimit(1)
        }
        .padding(.vertical, 15)
    }
}
