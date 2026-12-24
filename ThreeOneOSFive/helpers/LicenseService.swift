import Foundation
import Combine
import Security
import UIKit

// MARK: - API models

struct RoomLicense: Decodable {
    let status: String
    let label: String?
    let maskedKey: String
    let activatedAt: String
    let expiresAt: String
    let lastLoginAt: String
    let deviceName: String
    let remainingSeconds: Double

    var expirationDate: Date? { LicenseDate.parse(expiresAt) }
    var activationDate: Date? { LicenseDate.parse(activatedAt) }
    var lastLoginDate: Date? { LicenseDate.parse(lastLoginAt) }
}

private struct LicenseEnvelope: Decodable {
    let license: RoomLicense
}

private struct LicenseTokenEnvelope: Decodable {
    let accessToken: String
    let accessExpiresAt: String
    let refreshToken: String
    let refreshExpiresAt: String
    let license: RoomLicense
}

private struct ActivationBody: Encodable {
    let key: String
    let deviceId: String
    let deviceName: String
}

private struct RefreshBody: Encodable {
    let refreshToken: String
    let deviceId: String
}

private struct LogoutResponse: Decodable {
    let ok: Bool
}

private struct LicenseSession: Codable {
    let accessToken: String
    let accessExpiresAt: String
    let refreshToken: String
    let refreshExpiresAt: String

    init(_ response: LicenseTokenEnvelope) {
        accessToken = response.accessToken
        accessExpiresAt = response.accessExpiresAt
        refreshToken = response.refreshToken
        refreshExpiresAt = response.refreshExpiresAt
    }

    var accessExpiration: Date? { LicenseDate.parse(accessExpiresAt) }
    var refreshExpiration: Date? { LicenseDate.parse(refreshExpiresAt) }
}

private enum LicenseDate {
    static func parse(_ value: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }
}

// MARK: - HTTP client

private enum LicenseAPIError: Error {
    case unauthorized
    case rejected
    case unavailable

    var userMessage: String {
        switch self {
        case .unauthorized:
            return "A sessão não é mais válida. Informe sua chave para ativar novamente."
        case .rejected:
            return "Não foi possível validar essa licença. Confira a chave e tente novamente."
        case .unavailable:
            return "Não foi possível conectar ao serviço de licenças. Verifique sua conexão e tente novamente."
        }
    }
}

private enum LicenseAPI {
    private static let baseURL = URL(string: "https://roomkeys-lgffbycm.manus.space")!

    static func activate(key: String, deviceID: String, deviceName: String) async throws -> LicenseTokenEnvelope {
        try await send(
            path: "/api/license/v1/activate",
            method: "POST",
            body: try JSONEncoder().encode(ActivationBody(key: key, deviceId: deviceID, deviceName: deviceName))
        )
    }

    static func refresh(token: String, deviceID: String) async throws -> LicenseTokenEnvelope {
        try await send(
            path: "/api/license/v1/refresh",
            method: "POST",
            body: try JSONEncoder().encode(RefreshBody(refreshToken: token, deviceId: deviceID))
        )
    }

    static func me(accessToken: String) async throws -> RoomLicense {
        let envelope: LicenseEnvelope = try await send(
            path: "/api/license/v1/me",
            method: "GET",
            bearer: accessToken
        )
        return envelope.license
    }

    static func logout(accessToken: String) async throws {
        let _: LogoutResponse = try await send(
            path: "/api/license/v1/logout",
            method: "POST",
            bearer: accessToken
        )
    }

    private static func send<Response: Decodable>(
        path: String,
        method: String,
        body: Data? = nil,
        bearer: String? = nil
    ) async throws -> Response {
        var request = URLRequest(url: baseURL.appendingPathComponent(String(path.dropFirst())))
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let bearer {
            request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw LicenseAPIError.unavailable
            }
            guard (200..<300).contains(http.statusCode) else {
                if http.statusCode == 401 || http.statusCode == 403 {
                    throw LicenseAPIError.unauthorized
                }
                if http.statusCode == 400 || http.statusCode == 422 {
                    throw LicenseAPIError.rejected
                }
                throw LicenseAPIError.unavailable
            }
            return try JSONDecoder().decode(Response.self, from: data)
        } catch let error as LicenseAPIError {
            throw error
        } catch {
            throw LicenseAPIError.unavailable
        }
    }
}

// MARK: - Secure local storage

private enum LicenseKeychain {
    private static let service = "com.apple.mobile.MobileHouseArrest.room-license"
    private static let sessionAccount = "license-session"
    private static let deviceAccount = "random-device-id"

    static func loadSession() throws -> LicenseSession? {
        guard let data = try read(account: sessionAccount) else { return nil }
        do {
            return try JSONDecoder().decode(LicenseSession.self, from: data)
        } catch {
            try delete(account: sessionAccount)
            return nil
        }
    }

    static func saveSession(_ session: LicenseSession) throws {
        let data = try JSONEncoder().encode(session)
        try write(data, account: sessionAccount)
    }

    static func deleteSession() throws {
        try delete(account: sessionAccount)
    }

    static func deviceID() throws -> String {
        if let data = try read(account: deviceAccount),
           let value = String(data: data, encoding: .utf8),
           UUID(uuidString: value) != nil {
            return value
        }
        let value = UUID().uuidString
        try write(Data(value.utf8), account: deviceAccount)
        return value
    }

    private static func read(account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw LicenseStorageError.keychain
        }
        return data
    }

    private static func write(_ data: Data, account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw LicenseStorageError.keychain
        }

        var newItem = query
        attributes.forEach { newItem[$0.key] = $0.value }
        guard SecItemAdd(newItem as CFDictionary, nil) == errSecSuccess else {
            throw LicenseStorageError.keychain
        }
    }

    private static func delete(account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LicenseStorageError.keychain
        }
    }
}

private enum LicenseStorageError: Error {
    case keychain
}

// MARK: - App-facing license state

@MainActor
final class LicenseManager: ObservableObject {
    @Published private(set) var isAuthorized = false
    @Published private(set) var isChecking = true
    @Published private(set) var hasStoredSession = false
    @Published private(set) var profile: RoomLicense?
    @Published private(set) var errorMessage: String?

    private var started = false
    private var requestInProgress = false
    private var expirationTask: Task<Void, Never>?
    private var sessionRefreshTask: Task<Void, Never>?
    private var session: LicenseSession?
    private var deviceID: String?

    func start() async {
        guard !started else { return }
        started = true
        isChecking = true
        do {
            session = try LicenseKeychain.loadSession()
            hasStoredSession = session != nil
            deviceID = try LicenseKeychain.deviceID()
        } catch {
            session = nil
            hasStoredSession = false
            errorMessage = "Não foi possível acessar o armazenamento seguro deste dispositivo. Tente novamente."
            isChecking = false
            return
        }

        guard session != nil else {
            isChecking = false
            return
        }
        await validateStoredSession()
    }

    func validateOnForeground() async {
        guard started, !requestInProgress else { return }
        await validateStoredSession()
    }

    func retry() async {
        guard !requestInProgress else { return }
        errorMessage = nil
        isChecking = true
        if session != nil {
            await validateStoredSession()
        } else {
            isChecking = false
        }
    }

    func activate(key: String) async {
        guard !requestInProgress else { return }
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            errorMessage = "Digite sua chave de licença para continuar."
            return
        }

        requestInProgress = true
        isChecking = true
        errorMessage = nil
        defer {
            requestInProgress = false
            isChecking = false
        }

        do {
            let id = try ensureDeviceID()
            let response = try await LicenseAPI.activate(
                key: trimmedKey,
                deviceID: id,
                deviceName: AppInfo.displayMachineName
            )
            try accept(profile: response.license, session: LicenseSession(response))
        } catch let error as LicenseAPIError {
            isAuthorized = false
            profile = nil
            errorMessage = error.userMessage
        } catch {
            isAuthorized = false
            profile = nil
            errorMessage = "Não foi possível salvar a sessão com segurança. Tente novamente."
        }
    }

    func logout() async {
        expirationTask?.cancel()
        expirationTask = nil
        sessionRefreshTask?.cancel()
        sessionRefreshTask = nil
        let oldSession = session
        isAuthorized = false
        profile = nil
        session = nil
        hasStoredSession = false
        errorMessage = nil
        isChecking = false
        try? LicenseKeychain.deleteSession()

        if let oldSession {
            try? await LicenseAPI.logout(accessToken: oldSession.accessToken)
        }
    }

    private func validateStoredSession() async {
        guard !requestInProgress else { return }
        guard let current = session else {
            isAuthorized = false
            isChecking = false
            return
        }
        requestInProgress = true
        isChecking = true
        errorMessage = nil
        isAuthorized = false
        defer {
            requestInProgress = false
            isChecking = false
        }

        do {
            let id = try ensureDeviceID()
            let license: RoomLicense
            var acceptedSession = current
            if let expiry = current.accessExpiration, expiry <= Date() {
                let refreshed = try await LicenseAPI.refresh(token: current.refreshToken, deviceID: id)
                acceptedSession = LicenseSession(refreshed)
                license = refreshed.license
            } else {
                do {
                    license = try await LicenseAPI.me(accessToken: current.accessToken)
                } catch let error as LicenseAPIError {
                    guard case .unauthorized = error else { throw error }
                    let refreshed = try await LicenseAPI.refresh(token: current.refreshToken, deviceID: id)
                    acceptedSession = LicenseSession(refreshed)
                    license = refreshed.license
                }
            }
            try accept(profile: license, session: acceptedSession)
        } catch let error as LicenseAPIError {
            if case .unauthorized = error {
                clearStoredSession()
                errorMessage = "Sua sessão ou licença expirou. Informe sua chave para ativar novamente."
            } else {
                errorMessage = error.userMessage
            }
            isAuthorized = false
            profile = nil
        } catch {
            errorMessage = "Não foi possível acessar o armazenamento seguro deste dispositivo. Tente novamente."
            isAuthorized = false
            profile = nil
        }
    }

    private func accept(profile: RoomLicense, session: LicenseSession) throws {
        guard profile.status.lowercased() == "active",
              let expiration = profile.expirationDate,
              expiration > Date() else {
            clearStoredSession()
            errorMessage = "Esta licença expirou ou não está mais ativa. Informe uma chave válida."
            isAuthorized = false
            self.profile = nil
            return
        }
        try LicenseKeychain.saveSession(session)
        self.session = session
        hasStoredSession = true
        self.profile = profile
        errorMessage = nil
        isAuthorized = true
        monitorExpiration()
    }

    private func ensureDeviceID() throws -> String {
        if let deviceID { return deviceID }
        let value = try LicenseKeychain.deviceID()
        deviceID = value
        return value
    }

    private func clearStoredSession() {
        expirationTask?.cancel()
        expirationTask = nil
        sessionRefreshTask?.cancel()
        sessionRefreshTask = nil
        try? LicenseKeychain.deleteSession()
        session = nil
        hasStoredSession = false
    }

    private func monitorExpiration() {
        expirationTask?.cancel()
        sessionRefreshTask?.cancel()
        expirationTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                guard !Task.isCancelled,
                      let self,
                      let expiration = self.profile?.expirationDate else { return }
                guard expiration <= Date() else { continue }
                self.clearStoredSession()
                self.profile = nil
                self.isAuthorized = false
                self.errorMessage = "Esta licença expirou. Informe uma chave válida para continuar."
                return
            }
        }
        sessionRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 600_000_000_000)
                guard !Task.isCancelled, let self, self.isAuthorized else { return }
                await self.refreshActiveSession()
            }
        }
    }

    private func refreshActiveSession() async {
        guard isAuthorized, !requestInProgress, let current = session, let id = deviceID else { return }
        requestInProgress = true
        defer { requestInProgress = false }

        do {
            let response = try await LicenseAPI.refresh(token: current.refreshToken, deviceID: id)
            try accept(profile: response.license, session: LicenseSession(response))
        } catch let error as LicenseAPIError {
            isAuthorized = false
            profile = nil
            if case .unauthorized = error { clearStoredSession() }
            errorMessage = error.userMessage
        } catch {
            isAuthorized = false
            profile = nil
            errorMessage = "Não foi possível renovar a sessão online. Tente novamente."
        }
    }
}
