import SwiftUI

struct LicenseGateView: View {
    @ObservedObject var manager: LicenseManager
    @State private var licenseKey = ""
    @State private var cardIsVisible = false
    @FocusState private var keyFieldFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.54))
                    .ignoresSafeArea()

                Circle()
                    .fill(AppTheme.accent.opacity(0.14))
                    .blur(radius: 70)
                    .frame(width: 320, height: 320)
                    .offset(x: -geometry.size.width * 0.34, y: -geometry.size.height * 0.30)
                    .accessibilityHidden(true)
                Circle()
                    .fill(Color(red: 0.35, green: 0.30, blue: 0.88).opacity(0.10))
                    .blur(radius: 82)
                    .frame(width: 300, height: 300)
                    .offset(x: geometry.size.width * 0.38, y: geometry.size.height * 0.34)
                    .accessibilityHidden(true)

                ScrollView(showsIndicators: false) {
                    card
                        .frame(maxWidth: 430)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 24)
                        .frame(minHeight: geometry.size.height)
                }
                .scrollDismissesKeyboard(.interactively)
                .onAppear {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.86)) {
                        cardIsVisible = true
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Verificação de licença ROOM")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(AppTheme.accent.opacity(0.23))
                    Image(systemName: "key.horizontal.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 48, height: 48)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.white.opacity(0.24), lineWidth: 0.8)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(manager.hasStoredSession ? "Verificação de licença" : "Ative sua licença")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("ROOM · ACESSO PROTEGIDO")
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(1.5)
                        .foregroundStyle(AppTheme.accent)
                }
                Spacer(minLength: 0)
            }

            Text(manager.hasStoredSession
                 ? "Conecte-se para confirmar sua sessão antes de continuar."
                 : "Informe sua chave. É necessária uma conexão com a internet para validar o acesso.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isStaticText)

            if manager.isChecking {
                HStack(spacing: 11) {
                    ProgressView()
                        .tint(AppTheme.accent)
                    Text(manager.hasStoredSession ? "Verificando sua sessão…" : "Validando licença…")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .center)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Verificando a licença online")
            }

            if let message = manager.errorMessage {
                Label(message, systemImage: "wifi.exclamationmark")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(red: 1, green: 0.62, blue: 0.72))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityAddTraits(.updatesFrequently)
            }

            if !manager.hasStoredSession {
                VStack(alignment: .leading, spacing: 8) {
                    Text("CHAVE DE LICENÇA")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(.white.opacity(0.64))

                    SecureField("Insira sua chave", text: $licenseKey)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .textContentType(.oneTimeCode)
                        .submitLabel(.go)
                        .focused($keyFieldFocused)
                        .onSubmit(activate)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(.white.opacity(0.15), lineWidth: 0.8)
                        }
                        .accessibilityLabel("Chave de licença")
                        .accessibilityHint("A chave é usada somente para validar sua licença e não é salva no dispositivo.")
                }
            }

            Button {
                keyFieldFocused = false
                if manager.hasStoredSession {
                    Task { await manager.retry() }
                } else {
                    activate()
                }
            } label: {
                HStack(spacing: 9) {
                    if manager.isChecking {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: manager.hasStoredSession ? "arrow.clockwise" : "checkmark.shield.fill")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text(manager.hasStoredSession ? "Tentar novamente" : "Validar licença")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent.opacity(0.95), AppTheme.accent.opacity(0.62)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.white.opacity(0.28), lineWidth: 0.8)
                }
            }
            .buttonStyle(.plain)
            .disabled(manager.isChecking || (!manager.hasStoredSession && licenseKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
            .opacity(manager.isChecking || (!manager.hasStoredSession && licenseKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ? 0.55 : 1)
            .accessibilityHint(manager.hasStoredSession ? "Tenta verificar a sessão novamente pela internet." : "Envia a chave para validação online.")

            HStack(spacing: 7) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(AppTheme.accent.opacity(0.88))
                Text("A chave não é armazenada. A sessão e o identificador aleatório do dispositivo ficam protegidos no Keychain.")
                    .foregroundStyle(.white.opacity(0.54))
            }
            .font(.system(size: 10, weight: .medium))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
        }
        .padding(22)
        .background {
            DiscordGlassBackground(
                radius: 28,
                tint: AppTheme.accent,
                focused: true,
                fill: 0.23,
                stroke: 0.5
            )
        }
        .overlay(alignment: .top) {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.62), AppTheme.accent.opacity(0.36), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 96, height: 1.5)
                .padding(.top, 1)
                .accessibilityHidden(true)
        }
        .shadow(color: AppTheme.accent.opacity(0.10), radius: 30, x: 0, y: 14)
        .scaleEffect(cardIsVisible ? 1 : 0.96)
        .opacity(cardIsVisible ? 1 : 0)
        .accessibilityElement(children: .contain)
    }

    private func activate() {
        keyFieldFocused = false
        Task {
            await manager.activate(key: licenseKey)
            if manager.isAuthorized {
                licenseKey = ""
            }
        }
    }
}
