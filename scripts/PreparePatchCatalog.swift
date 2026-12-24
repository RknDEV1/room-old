import CommonCrypto
import CryptoKit
import Foundation

private let packageMagic = Data("3105PATCH\0".utf8)

private struct Envelope: Decodable {
    let schemaVersion: Int
    let keyAADVersion: Int?
    let packageID: UUID
    let isPasswordProtected: Bool
    let kdfSalt: Data?
    let kdfIterations: Int?
    let wrappedContentKey: Data?
    let publicContentKey: Data?
    let keyFingerprint: Data
    let encryptedPayload: Data
}

private enum PreparationError: Error {
    case missingEnvironment
    case invalidPackage
    case invalidPasswordOrCorruptedPackage
    case derivationFailed
}

private func deriveWrappingKey(password: Data, salt: Data, iterations: Int) throws -> Data {
    guard (100_000...1_000_000).contains(iterations),
          password.count <= 1_024,
          salt.count == 16 else {
        throw PreparationError.invalidPackage
    }

    let keyLength = 32
    var output = Data(count: keyLength)
    let status = output.withUnsafeMutableBytes { outputBuffer in
        password.withUnsafeBytes { passwordBuffer in
            salt.withUnsafeBytes { saltBuffer in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    passwordBuffer.bindMemory(to: Int8.self).baseAddress,
                    password.count,
                    saltBuffer.bindMemory(to: UInt8.self).baseAddress,
                    salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    UInt32(iterations),
                    outputBuffer.bindMemory(to: UInt8.self).baseAddress,
                    keyLength
                )
            }
        }
    }

    guard status == kCCSuccess else {
        output.resetBytes(in: 0..<output.count)
        throw PreparationError.derivationFailed
    }
    return output
}

private func contentKey(for envelope: Envelope, password: String) throws -> Data {
    let key: Data
    if envelope.isPasswordProtected {
        guard let salt = envelope.kdfSalt,
              let iterations = envelope.kdfIterations,
              let wrappedContentKey = envelope.wrappedContentKey,
              wrappedContentKey.count >= 28 else {
            throw PreparationError.invalidPackage
        }

        var passwordData = Data(password.utf8)
        defer { passwordData.resetBytes(in: 0..<passwordData.count) }
        var wrappingKey = try deriveWrappingKey(
            password: passwordData,
            salt: salt,
            iterations: iterations
        )
        defer { wrappingKey.resetBytes(in: 0..<wrappingKey.count) }

        let sealedBox = try AES.GCM.SealedBox(combined: wrappedContentKey)
        let aadVersion = envelope.keyAADVersion ?? envelope.schemaVersion
        let aad = Data(
            "3105PATCH/v\(aadVersion)/key/\(envelope.packageID.uuidString)".utf8
        )
        key = try AES.GCM.open(
            sealedBox,
            using: SymmetricKey(data: wrappingKey),
            authenticating: aad
        )
    } else {
        guard let publicContentKey = envelope.publicContentKey else {
            throw PreparationError.invalidPackage
        }
        key = publicContentKey
    }

    guard key.count == 32,
          Data(SHA256.hash(data: key)) == envelope.keyFingerprint else {
        throw PreparationError.invalidPasswordOrCorruptedPackage
    }
    return key
}

private func prepareCatalog() throws {
    guard let password = ProcessInfo.processInfo.environment["ROOM_PATCH_PASSWORD"],
          !password.isEmpty,
          let sourcePath = ProcessInfo.processInfo.environment["ROOM_PATCH_SOURCE_DIR"],
          let outputPath = ProcessInfo.processInfo.environment["ROOM_PATCH_OUTPUT_DIR"],
          let expectedFilesRaw = ProcessInfo.processInfo.environment["ROOM_PATCH_CATALOG_FILES"] else {
        throw PreparationError.missingEnvironment
    }
    let expectedFiles = expectedFilesRaw.split(separator: "\n").map(String.init)
    guard !expectedFiles.isEmpty,
          Set(expectedFiles).count == expectedFiles.count else {
        throw PreparationError.invalidPackage
    }

    let sourceDirectory = URL(fileURLWithPath: sourcePath, isDirectory: true)
    let outputDirectory = URL(fileURLWithPath: outputPath, isDirectory: true)
    try FileManager.default.createDirectory(
        at: outputDirectory,
        withIntermediateDirectories: true
    )

    var keyManifest: [String: Data] = [:]
    let decoder = PropertyListDecoder()

    for filename in expectedFiles {
        let sourceURL = sourceDirectory.appendingPathComponent(filename)
        let outputURL = outputDirectory.appendingPathComponent(filename)
        do {
            let packageData = try Data(contentsOf: sourceURL, options: .mappedIfSafe)
            guard packageData.count > packageMagic.count,
                  packageData.prefix(packageMagic.count) == packageMagic else {
                throw PreparationError.invalidPackage
            }

            let envelopeData = Data(packageData.dropFirst(packageMagic.count))
            let envelope = try decoder.decode(Envelope.self, from: envelopeData)
            let key = try contentKey(for: envelope, password: password)
            try packageData.write(to: outputURL, options: .atomic)
            keyManifest[filename] = key
        } catch {
            try? FileManager.default.removeItem(at: outputURL)
        }
    }

    let manifestData = try PropertyListSerialization.data(
        fromPropertyList: keyManifest,
        format: .binary,
        options: 0
    )
    try manifestData.write(
        to: outputDirectory.appendingPathComponent("PatchCatalogKeys.plist"),
        options: .atomic
    )
}

do {
    try prepareCatalog()
} catch {
    fputs(
        "Patch catalog preparation failed. Check the Codemagic Secret and shared package format.\n",
        stderr
    )
    exit(1)
}
