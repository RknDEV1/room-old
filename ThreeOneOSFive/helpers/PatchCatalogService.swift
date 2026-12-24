import CryptoKit
import Foundation
import SwiftUI

struct PatchCatalogItem: Identifiable {
    let project: PatchProject
    let displayName: String
    let description: String
    let symbol: String
    let antennaMode: Bool?
    let exclusiveSlot: String?

    var id: UUID { project.id }
}

struct PatchCatalogUnavailableItem: Identifiable {
    let filename: String
    let displayName: String
    let description: String
    let symbol: String
    let antennaMode: Bool?
    let message: String

    var id: String { filename }
}

struct PatchCatalogLoadResult {
    let items: [PatchCatalogItem]
    let unavailableItems: [PatchCatalogUnavailableItem]
}

private enum PatchCatalogLoadingFailure: Error {
    case resourcesMissing
    case manifestUnavailable
    case packageUnavailable
    case packageFormatInvalid
    case keyMismatch
    case packageValidationFailed

    var userMessage: String {
        switch self {
        case .resourcesMissing:
            return "Os recursos do catálogo não foram encontrados nesta instalação."
        case .manifestUnavailable:
            return "O manifesto de ativação não está disponível nesta instalação."
        case .packageUnavailable:
            return "O arquivo não foi incluído neste build."
        case .packageFormatInvalid:
            return "O arquivo não passou pela validação de formato."
        case .keyMismatch:
            return "A chave local não corresponde ao arquivo."
        case .packageValidationFailed:
            return "O arquivo não passou pela validação do app."
        }
    }
}

enum PatchCatalogService {
    private struct Definition {
        let filename: String
        let displayName: String
        let description: String
        let symbol: String
        let antennaMode: Bool?
        let exclusiveSlot: String?
    }

    private static let definitions: [Definition] = [
        Definition(
            filename: "hs-pescoco-melhorado.3105",
            displayName: "Neckline Prime",
            description: "Pescoço · edição premium",
            symbol: "scope",
            antennaMode: nil,
            exclusiveSlot: nil
        ),
        Definition(
            filename: "hs-alto-pescoco.3105",
            displayName: "High Collar",
            description: "Alto-pescoço · visual clean",
            symbol: "scope",
            antennaMode: nil,
            exclusiveSlot: nil
        ),
        Definition(
            filename: "hs-cabeca.3105",
            displayName: "Headshot",
            description: "Foco total na cabeça",
            symbol: "scope",
            antennaMode: nil,
            exclusiveSlot: nil
        ),
        Definition(
            filename: "hs-pescoco-lado.3105",
            displayName: "Side Profile",
            description: "Perfil lateral · HS",
            symbol: "scope",
            antennaMode: nil,
            exclusiveSlot: nil
        ),
        Definition(
            filename: "hs-alto.3105",
            displayName: "Apex",
            description: "Modo alto clássico",
            symbol: "scope",
            antennaMode: false,
            exclusiveSlot: "hs-alto"
        ),
        Definition(
            filename: "hs-alto-antena.3105",
            displayName: "Apex Antena",
            description: "Versão alta com Antena",
            symbol: "scope",
            antennaMode: true,
            exclusiveSlot: "hs-alto"
        )
    ]

    private static let skinDefinitions: [Definition] = [
        Definition(filename: "Maduro Nike.3105", displayName: "Maduro Street", description: "Pegada esportiva", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Gordo.3105", displayName: "Gordo Classic", description: "Edição clássica", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Zelika Gordo.3105", displayName: "Zelika Heavy", description: "Variante Zelika", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Javier Miller.3105", displayName: "Javier Miller Signature", description: "Assinatura Miller", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Goku.3105", displayName: "Goku Saiyajin", description: "Vibe Saiyajin", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Maduro Preso-2.3105", displayName: "Maduro Detido II", description: "Segunda versão", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil),
        Definition(filename: "Presidente Del Salvador.3105", displayName: "El Presidente", description: "Edição presidencial", symbol: "tshirt.fill", antennaMode: nil, exclusiveSlot: nil)
    ]

    static func load() -> PatchCatalogLoadResult {
        load(definitions: definitions, folderName: "PatchCatalog")
    }

    static func loadSkins() -> PatchCatalogLoadResult {
        load(definitions: skinDefinitions, folderName: "SkinCatalog")
    }

    private static func load(
        definitions: [Definition],
        folderName: String
    ) -> PatchCatalogLoadResult {
        var items: [PatchCatalogItem] = []
        var unavailableItems: [PatchCatalogUnavailableItem] = []

        let resourcesURL = Bundle.main.resourceURL
        let folderURL = resourcesURL?.appendingPathComponent(folderName, isDirectory: true)
        let manifestURL = folderURL?.appendingPathComponent("PatchCatalogKeys.plist")
        var keys: [String: Data]?
        var manifestFailure: PatchCatalogLoadingFailure?

        guard let folderURL, let manifestURL,
              FileManager.default.fileExists(atPath: folderURL.path),
              FileManager.default.fileExists(atPath: manifestURL.path) else {
            manifestFailure = .resourcesMissing
            return unavailableReport(for: definitions, failure: .resourcesMissing)
        }

        do {
            let manifestData = try Data(contentsOf: manifestURL)
            guard let parsed = try PropertyListSerialization.propertyList(
                from: manifestData,
                options: [],
                format: nil
            ) as? [String: Data] else {
                throw PatchCatalogLoadingFailure.manifestUnavailable
            }
            keys = parsed
        } catch {
            manifestFailure = .manifestUnavailable
        }

        for definition in definitions {
            do {
                guard let keys else {
                    throw manifestFailure ?? PatchCatalogLoadingFailure.manifestUnavailable
                }
                let packageURL = folderURL.appendingPathComponent(definition.filename)
                guard FileManager.default.fileExists(atPath: packageURL.path) else {
                    throw PatchCatalogLoadingFailure.packageUnavailable
                }
                let data = try Data(contentsOf: packageURL, options: .mappedIfSafe)
                let summary: PatchPackageSummary
                do {
                    summary = try PatchPackageCodec.inspect(data)
                } catch {
                    throw PatchCatalogLoadingFailure.packageFormatInvalid
                }
                guard let contentKey = keys[definition.filename],
                      contentKey.count == 32,
                      Data(SHA256.hash(data: contentKey)) == summary.keyFingerprint else {
                    throw PatchCatalogLoadingFailure.keyMismatch
                }
                let decoded: DecodedPatchPackage
                do {
                    decoded = try PatchPackageCodec.decode(data, contentKey: contentKey)
                } catch {
                    throw PatchCatalogLoadingFailure.packageValidationFailed
                }
                items.append(PatchCatalogItem(
                    project: decoded.project,
                    displayName: definition.displayName,
                    description: definition.description,
                    symbol: definition.symbol,
                    antennaMode: definition.antennaMode,
                    exclusiveSlot: definition.exclusiveSlot
                ))
            } catch let failure as PatchCatalogLoadingFailure {
                unavailableItems.append(unavailableItem(for: definition, failure: failure))
            } catch {
                unavailableItems.append(unavailableItem(for: definition, failure: .packageValidationFailed))
            }
        }

        return PatchCatalogLoadResult(items: items, unavailableItems: unavailableItems)
    }

    private static func unavailableReport(
        for definitions: [Definition],
        failure: PatchCatalogLoadingFailure
    ) -> PatchCatalogLoadResult {
        PatchCatalogLoadResult(
            items: [],
            unavailableItems: definitions.map { unavailableItem(for: $0, failure: failure) }
        )
    }

    private static func unavailableItem(
        for definition: Definition,
        failure: PatchCatalogLoadingFailure
    ) -> PatchCatalogUnavailableItem {
        PatchCatalogUnavailableItem(
            filename: definition.filename,
            displayName: definition.displayName,
            description: definition.description,
            symbol: definition.symbol,
            antennaMode: definition.antennaMode,
            message: failure.userMessage
        )
    }
}

struct PatchFunctionsCatalogView: View {
    var body: some View {
        PatchFunctionsCatalogScreen()
    }
}

struct SkinPatchCatalogView: View {
    var body: some View {
        SkinPatchCatalogScreen()
    }
}

private struct RoomCatalogHero: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let bannerHeight: CGFloat

    var body: some View {
        VStack(spacing: 13) {
            RoomBannerArtwork(height: bannerHeight, radius: 20)

            VStack(spacing: 5) {
                Text(eyebrow.uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(1.8)
                    .foregroundStyle(AppTheme.accent)

                Text(title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.62))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(13)
        .frame(maxWidth: .infinity)
        .discordGlass(radius: 25, opacity: 0.13, tint: AppTheme.accent)
    }
}

private struct RoomCatalogSectionTitle: View {
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Capsule()
                .fill(.white.opacity(0.16))
                .frame(maxWidth: .infinity)
                .frame(height: 1)

            Text(title.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.7)
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize()

            Capsule()
                .fill(.white.opacity(0.16))
                .frame(maxWidth: .infinity)
                .frame(height: 1)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 3)
    }
}

private struct SkinPatchCatalogScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var catalog: [PatchCatalogItem] = []
    @State private var unavailableItems: [PatchCatalogUnavailableItem] = []
    @State private var activeIDs: Set<UUID> = []
    @State private var workingIDs: Set<UUID> = []
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let contentWidth = min(max(geometry.size.width - 32, 0), 540)
                let bannerHeight = min(max(contentWidth / 1.82, 132), 194)

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .center, spacing: 16) {
                        RoomCatalogHero(
                            eyebrow: "COLEÇÃO ROOM",
                            title: "Seu visual, seu estilo.",
                            subtitle: "Skins com backup e restauração.",
                            bannerHeight: bannerHeight
                        )

                        if isLoading {
                            ProgressView("Carregando skins…")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                                .discordGlass(radius: 20, opacity: 0.12)
                        } else {
                            VStack(alignment: .center, spacing: 12) {
                                RoomCatalogSectionTitle(title: "Skins")

                                ForEach(catalog) { item in
                                    PatchCatalogActivationRow(
                                        item: item,
                                        activeIDs: $activeIDs,
                                        workingIDs: $workingIDs,
                                        isBlockedByVariant: false
                                    )
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .discordGlass(radius: 19, opacity: 0.13, tint: AppTheme.accent)
                                }

                                ForEach(unavailableItems) { item in
                                    PatchCatalogUnavailableRow(item: item)
                                }

                                Text("Ative para aplicar com backup. Desative para restaurar.")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.56))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(13)
                                    .discordGlass(radius: 17, opacity: 0.09)
                            }
                        }
                    }
                    .frame(width: contentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 22)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(AppTheme.pageBackground)
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 0.22),
                value: activeIDs
            )
            .tint(AppTheme.accent)
            .navigationTitle("Skin")
            .navigationBarTitleDisplayMode(.inline)
            .task { await loadCatalog() }
        }
    }

    @MainActor
    private func loadCatalog() async {
        isLoading = true
        let result = await Task.detached(priority: .userInitiated) {
            let report = PatchCatalogService.loadSkins()
            let active = Set(report.items.compactMap { item in
                DevicePatchService.latestReceipt(projectID: item.id) == nil ? nil : item.id
            })
            return (report, active)
        }.value
        catalog = result.0.items
        unavailableItems = result.0.unavailableItems
        activeIDs = result.1
        isLoading = false
    }
}

private struct PatchFunctionsCatalogScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appLanguage) private var language
    @AppStorage("room.functions.antenna-variants")
    private var antennaVariantsEnabled = false

    @State private var catalog: [PatchCatalogItem] = []
    @State private var unavailableItems: [PatchCatalogUnavailableItem] = []
    @State private var activeIDs: Set<UUID> = []
    @State private var workingIDs: Set<UUID> = []
    @State private var isLoading = true
    @State private var showAntennaBlockedAlert = false
    @State private var activeHSNames: [String] = []

    private var visibleItems: [PatchCatalogItem] {
        catalog.filter { item in
            item.antennaMode == nil || item.antennaMode == antennaVariantsEnabled
        }
    }

    private var visibleUnavailableItems: [PatchCatalogUnavailableItem] {
        unavailableItems.filter { item in
            item.antennaMode == nil || item.antennaMode == antennaVariantsEnabled
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let contentWidth = min(max(geometry.size.width - 32, 0), 540)
                let bannerHeight = min(max(contentWidth / 1.82, 132), 194)

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .center, spacing: 16) {
                        RoomCatalogHero(
                            eyebrow: "LOADOUT ROOM",
                            title: "Monte seu setup.",
                            subtitle: "Funções com backup e restauração.",
                            bannerHeight: bannerHeight
                        )

                        Toggle(isOn: Binding(
                            get: { antennaVariantsEnabled },
                            set: setAntennaMode
                        )) {
                            Label("Antena", systemImage: "antenna.radiowaves.left.and.right")
                                .font(.subheadline.weight(.semibold))
                        }
                        .tint(AppTheme.accent)
                        .disabled(isLoading || (catalog.isEmpty && unavailableItems.isEmpty))
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .discordGlass(radius: 19, opacity: 0.14, tint: AppTheme.accent)

                        Text(antennaVariantsEnabled
                             ? "Exibindo HS Alto + Antena no lugar de HS Alto."
                             : "Exibindo HS Alto. Ative Antena para usar a variante correspondente.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.52))
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 3)
                            .padding(.top, -8)

                        if isLoading {
                            ProgressView("Carregando patches…")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                                .discordGlass(radius: 20, opacity: 0.12)
                        } else {
                            VStack(alignment: .center, spacing: 12) {
                                RoomCatalogSectionTitle(title: "Funções")

                                ForEach(visibleItems) { item in
                                    PatchCatalogActivationRow(
                                        item: item,
                                        activeIDs: $activeIDs,
                                        workingIDs: $workingIDs,
                                        isBlockedByVariant: isBlockedByVariant(item)
                                    )
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .discordGlass(radius: 19, opacity: 0.13, tint: AppTheme.accent)
                                }

                                ForEach(visibleUnavailableItems) { item in
                                    PatchCatalogUnavailableRow(item: item)
                                }

                                Text("Ative para aplicar com backup. Desative para restaurar.")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.56))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(13)
                                    .discordGlass(radius: 17, opacity: 0.09)
                            }
                        }
                    }
                    .frame(width: contentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 22)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(AppTheme.pageBackground)
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 0.22),
                value: antennaVariantsEnabled
            )
            .tint(AppTheme.accent)
            .navigationTitle("Funções")
            .navigationBarTitleDisplayMode(.inline)
            .task { await loadCatalog() }
            .alert("Desative os patches HS primeiro", isPresented: $showAntennaBlockedAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Para trocar o modo Antena sem deixar um patch ativo oculto, desligue: \(activeHSNames.joined(separator: ", ")).")
            }
        }
    }

    @MainActor
    private func loadCatalog() async {
        isLoading = true
        let result = await Task.detached(priority: .userInitiated) {
            let report = PatchCatalogService.load()
            let active = Set(report.items.compactMap { item in
                DevicePatchService.latestReceipt(projectID: item.id) == nil ? nil : item.id
            })
            return (report, active)
        }.value
        catalog = result.0.items
        unavailableItems = result.0.unavailableItems
        activeIDs = result.1
        isLoading = false
    }

    private func setAntennaMode(_ enabled: Bool) {
        guard enabled != antennaVariantsEnabled else { return }
        let activePatches = catalog.filter {
            $0.exclusiveSlot != nil
                && (activeIDs.contains($0.id) || workingIDs.contains($0.id))
        }
        guard activePatches.isEmpty else {
            activeHSNames = activePatches.map(\.displayName)
            showAntennaBlockedAlert = true
            return
        }
        antennaVariantsEnabled = enabled
    }

    private func isBlockedByVariant(_ item: PatchCatalogItem) -> Bool {
        guard !activeIDs.contains(item.id), let slot = item.exclusiveSlot else { return false }
        return catalog.contains { other in
            other.id != item.id
                && other.exclusiveSlot == slot
                && (activeIDs.contains(other.id) || workingIDs.contains(other.id))
        }
    }
}

private struct PatchCatalogUnavailableRow: View {
    let item: PatchCatalogUnavailableItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.48))
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.78))
                Text(item.description)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
                Text(item.message)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.50))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(AppTheme.accent.opacity(0.78))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .discordGlass(radius: 19, opacity: 0.10)
        .accessibilityElement(children: .combine)
    }
}

private struct PatchCatalogActivationRow: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let item: PatchCatalogItem
    @Binding var activeIDs: Set<UUID>
    @Binding var workingIDs: Set<UUID>
    let isBlockedByVariant: Bool

    @State private var isWorking = false
    @State private var showRestoreConfirmation = false
    @State private var showProgress = false
    @State private var awaitingChangedRestoreApproval = false
    @State private var restoreChangedPaths: [String] = []
    @State private var restoreChangedTargets: [PatchTargetChange] = []
    @State private var progressTitle = "Operação de patch"
    @State private var progressEntries: [PatchProgressEntry] = []
    @State private var progressStatus: PatchProgressStatus = .working

    private var isActive: Bool { activeIDs.contains(item.id) }

    var body: some View {
        Toggle(isOn: Binding(
            get: { isActive },
            set: handleToggle
        )) {
            HStack(spacing: 12) {
                Image(systemName: item.symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 13))

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.displayName)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(item.description)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(statusText)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(isActive ? AppTheme.accent : .white.opacity(0.56))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .disabled(isWorking || awaitingChangedRestoreApproval || (isBlockedByVariant && !isActive))
        .tint(AppTheme.accent)
        .confirmationDialog(
            "Desativar \(item.displayName)?",
            isPresented: $showRestoreConfirmation,
            titleVisibility: .visible
        ) {
            Button("Restaurar backup", role: .destructive) {
                prepareRestore()
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("O app verificará as alterações e restaurará os arquivos salvos no backup.")
        }
        .sheet(isPresented: $showProgress) {
            PatchProgressPopup(
                title: progressTitle,
                entries: progressEntries,
                status: progressStatus,
                isWorking: isWorking,
                awaitingRestoreApproval: awaitingChangedRestoreApproval,
                changedPaths: restoreChangedPaths,
                onConfirmRestore: {
                    restore(
                        allowChangedTargets: true,
                        expectedChanges: restoreChangedTargets
                    )
                },
                onCancelRestore: cancelChangedRestore
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .interactiveDismissDisabled(isWorking || awaitingChangedRestoreApproval)
        }
        .accessibilityHint(isBlockedByVariant && !isActive
                           ? "Desative a variante atualmente ativa desse patch HS antes de ativar esta."
                           : "Ative para aplicar com backup; desative para restaurar o backup.")
    }

    private var statusText: String {
        if isWorking { return "Processando…" }
        if isBlockedByVariant && !isActive { return "Desative a outra variante antes de ativar" }
        return isActive ? "Ativo · backup disponível" : "Toque para ativar com backup"
    }

    private func handleToggle(_ enabled: Bool) {
        guard enabled != isActive, !isWorking else { return }
        if enabled {
            apply()
        } else {
            showRestoreConfirmation = true
        }
    }

    private func apply() {
        guard !isWorking else { return }
        beginProgress(
            title: "Ativando \(item.displayName)",
            openingMessage: "Iniciando ativação e validação do patch."
        )
        let project = item.project
        let projectID = item.id

        Task.detached(priority: .userInitiated) {
            do {
                _ = try DevicePatchService.apply(project: project) { event in
                    reportProgress(event)
                }
                await MainActor.run {
                    activeIDs.insert(projectID)
                    finishProgress(
                        succeeded: true,
                        message: "Ativação concluída. Os arquivos foram verificados e o backup foi mantido para restauração."
                    )
                }
            } catch {
                let message = localizedMessage(for: error)
                await MainActor.run {
                    finishProgress(succeeded: false, message: "A ativação falhou: \(message)")
                }
            }
        }
    }

    private func prepareRestore() {
        guard let receipt = DevicePatchService.latestReceipt(projectID: item.id) else {
            activeIDs.remove(item.id)
            return
        }
        beginProgress(
            title: "Desativando \(item.displayName)",
            openingMessage: "Iniciando inspeção dos arquivos antes da restauração."
        )

        Task.detached(priority: .userInitiated) {
            do {
                let inspection = try DevicePatchService.inspectRestore(receipt: receipt) { event in
                    reportProgress(event)
                }
                if inspection.changedTargets.isEmpty {
                    reportProgressMessage("Inspeção concluída: não há alterações posteriores nos arquivos do patch.")
                    reportProgressMessage("Iniciando restauração dos arquivos originais do backup.")
                    try DevicePatchService.restore(receipt: receipt) { event in
                        reportProgress(event)
                    }
                    await MainActor.run {
                        activeIDs.remove(item.id)
                        finishProgress(
                            succeeded: true,
                            message: "Desativação concluída. Todos os arquivos do backup foram restaurados e verificados."
                        )
                    }
                } else {
                    await MainActor.run {
                        restoreChangedPaths = inspection.changedTargets.map(\.displayPath)
                        restoreChangedTargets = inspection.changedTargets
                        awaitingChangedRestoreApproval = true
                        isWorking = false
                        reportProgressMessage(
                            "Foram detectadas alterações posteriores. Revise a lista antes de autorizar a restauração."
                        )
                    }
                }
            } catch {
                let message = localizedMessage(for: error)
                await MainActor.run {
                    finishProgress(succeeded: false, message: "A restauração falhou: \(message)")
                }
            }
        }
    }

    private func restore(
        allowChangedTargets: Bool,
        expectedChanges: [PatchTargetChange]? = nil
    ) {
        guard let receipt = DevicePatchService.latestReceipt(projectID: item.id) else {
            activeIDs.remove(item.id)
            return
        }
        awaitingChangedRestoreApproval = false
        isWorking = true
        reportProgressMessage("Restauração autorizada. Preparando backup e restaurando os arquivos em ordem segura.")

        Task.detached(priority: .userInitiated) {
            do {
                try DevicePatchService.restore(
                    receipt: receipt,
                    allowChangedTargets: allowChangedTargets,
                    expectedChanges: expectedChanges,
                    progress: reportProgress
                )
                await MainActor.run {
                    activeIDs.remove(item.id)
                    finishProgress(
                        succeeded: true,
                        message: "Desativação concluída. Todos os arquivos do backup foram restaurados e verificados."
                    )
                }
            } catch {
                let message = localizedMessage(for: error)
                await MainActor.run {
                    finishProgress(succeeded: false, message: "A restauração falhou: \(message)")
                }
            }
        }
    }

    private func cancelChangedRestore() {
        awaitingChangedRestoreApproval = false
        isWorking = false
        workingIDs.remove(item.id)
        progressStatus = .cancelled
        reportProgressMessage("Restauração cancelada. Nenhum arquivo foi alterado; o patch permanece ativo.")
    }

    private func beginProgress(title: String, openingMessage: String) {
        progressTitle = title
        progressEntries = []
        restoreChangedPaths = []
        restoreChangedTargets = []
        progressStatus = .working
        awaitingChangedRestoreApproval = false
        isWorking = true
        workingIDs.insert(item.id)
        reportProgressMessage(openingMessage)
        withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.88)) {
            showProgress = true
        }
    }

    private func finishProgress(succeeded: Bool, message: String) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            isWorking = false
            awaitingChangedRestoreApproval = false
            workingIDs.remove(item.id)
            progressStatus = succeeded ? .success : .failure
        }
        reportProgressMessage(message)
    }

    private func reportProgress(_ event: PatchTransactionProgress) {
        switch event {
        case .validating:
            reportProgressMessage("Validando pacote, caminhos e destinos do patch.")
        case .creatingBackups(let total):
            reportProgressMessage("Preparando backup transacional de \(total) arquivo(s).")
        case .backupCreated(let index, let total, let path, let originalExisted):
            let detail = originalExisted
                ? "Backup \(index)/\(total) salvo: \(path)."
                : "Backup \(index)/\(total) registrado: \(path) não existia e será removido ao restaurar."
            reportProgressMessage(detail)
        case .creatingDirectory(let path):
            reportProgressMessage("Criando diretório necessário: \(path).")
        case .createdDirectory(let path):
            reportProgressMessage("Diretório criado: \(path).")
        case .applyingFile(let index, let total, let path):
            reportProgressMessage("Aplicando arquivo \(index)/\(total): \(path).")
        case .appliedFile(let index, let total, let path):
            reportProgressMessage("Arquivo \(index)/\(total) aplicado e digest verificado: \(path).")
        case .checkingRestore(let total):
            reportProgressMessage("Verificando alterações em \(total) arquivo(s) antes de restaurar.")
        case .checkingRestoreFile(let index, let total, let path):
            reportProgressMessage("Inspecionando arquivo \(index)/\(total): \(path).")
        case .restoringFile(let index, let total, let path):
            reportProgressMessage("Restaurando arquivo \(index)/\(total): \(path).")
        case .restoredFile(let index, let total, let path):
            reportProgressMessage("Arquivo \(index)/\(total) restaurado do backup: \(path).")
        }
    }

    private func reportProgressMessage(_ message: String) {
        let entry = PatchProgressEntry(
            time: Date().formatted(date: .omitted, time: .standard),
            message: message
        )
        let append = {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.20)) {
                progressEntries.append(entry)
            }
        }
        if Thread.isMainThread {
            append()
        } else {
            DispatchQueue.main.async(execute: append)
        }
    }

    private func localizedMessage(for error: Error) -> String {
        guard let patchError = error as? PatchPackageError else {
            return "Não foi possível aplicar ou restaurar este patch."
        }
        if let argument = patchError.localizationArgument {
            return language.text(patchError.localizationKey, argument)
        }
        return language.text(patchError.localizationKey)
    }
}

private enum PatchProgressStatus: Equatable {
    case working
    case success
    case failure
    case cancelled
}

private struct PatchProgressEntry: Identifiable {
    let id = UUID()
    let time: String
    let message: String
}

private struct PatchProgressPopup: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let title: String
    let entries: [PatchProgressEntry]
    let status: PatchProgressStatus
    let isWorking: Bool
    let awaitingRestoreApproval: Bool
    let changedPaths: [String]
    let onConfirmRestore: () -> Void
    let onCancelRestore: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 13) {
                    statusIndicator
                        .frame(width: 42, height: 42)
                        .background(AppTheme.accent.opacity(0.15), in: Circle())

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(statusDescription)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .discordGlass(radius: 20, opacity: 0.18, tint: AppTheme.accent)

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(entries) { entry in
                                HStack(alignment: .top, spacing: 9) {
                                    Text(entry.time)
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .frame(width: 60, alignment: .leading)
                                    Text(entry.message)
                                        .font(.caption)
                                        .foregroundStyle(.primary.opacity(0.88))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .id(entry.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                    }
                    .discordGlass(radius: 20, opacity: 0.12, tint: AppTheme.accent)
                    .onChange(of: entries.count) { _ in
                        guard let lastID = entries.last?.id else { return }
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.20)) {
                            proxy.scrollTo(lastID, anchor: .bottom)
                        }
                    }
                }

                if awaitingRestoreApproval {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Arquivos alterados após a ativação", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.yellow)
                        Text("Restaurar mesmo assim substituirá esses arquivos pela cópia do backup.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(changedPaths.joined(separator: "\n"))
                            .font(.caption2.monospaced())
                            .foregroundStyle(.primary.opacity(0.82))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 10) {
                            Button("Cancelar", role: .cancel, action: onCancelRestore)
                                .buttonStyle(.bordered)
                                .tint(.white.opacity(0.8))
                            Button("Restaurar mesmo assim", role: .destructive, action: onConfirmRestore)
                                .buttonStyle(DiscordGlassButtonStyle(radius: 15, tint: AppTheme.accent))
                        }
                    }
                    .padding(14)
                    .discordGlass(radius: 20, opacity: 0.18, tint: AppTheme.accent, focused: true)
                } else if !isWorking {
                    Button(status == .success ? "Concluído" : "Fechar") {
                        dismiss()
                    }
                    .buttonStyle(DiscordGlassButtonStyle(radius: 16, tint: AppTheme.accent))
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
            .background(AppTheme.pageBackground.ignoresSafeArea())
            .navigationTitle("Progresso")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var statusIndicator: some View {
        if awaitingRestoreApproval {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.yellow)
        } else if isWorking {
            ProgressView().tint(AppTheme.accent)
        } else {
            Image(systemName: statusSymbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(statusColor)
                .transition(.opacity)
        }
    }

    private var statusDescription: String {
        if awaitingRestoreApproval { return "Aguardando sua confirmação" }
        if isWorking { return "Etapas em andamento · consulte o log abaixo" }
        switch status {
        case .working: return "Operação em andamento"
        case .success: return "Operação concluída com sucesso"
        case .failure: return "A operação não foi concluída"
        case .cancelled: return "Restauração cancelada"
        }
    }

    private var statusSymbol: String {
        switch status {
        case .working: return "ellipsis"
        case .success: return "checkmark.circle.fill"
        case .failure: return "xmark.circle.fill"
        case .cancelled: return "xmark.circle"
        }
    }

    private var statusColor: Color {
        switch status {
        case .working: return AppTheme.accent
        case .success: return .green
        case .failure: return .red
        case .cancelled: return .secondary
        }
    }
}
