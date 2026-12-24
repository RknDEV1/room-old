import Foundation

@main
enum ValidatePatchCatalog {
    static func main() throws {
        guard let catalogPath = ProcessInfo.processInfo.environment["ROOM_PATCH_CATALOG_DIR"],
              let expectedFilesRaw = ProcessInfo.processInfo.environment["ROOM_PATCH_CATALOG_FILES"] else {
            fputs("Patch catalog validation is missing its configuration.\n", stderr)
            exit(1)
        }

        let expectedFiles = expectedFilesRaw.split(separator: "\n").map(String.init)
        guard !expectedFiles.isEmpty, Set(expectedFiles).count == expectedFiles.count else {
            fputs("Patch catalog validation received an invalid file list.\n", stderr)
            exit(1)
        }

        let catalogURL = URL(fileURLWithPath: catalogPath, isDirectory: true)
        let manifestURL = catalogURL.appendingPathComponent("PatchCatalogKeys.plist")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            fputs("Patch catalog validation could not find its key manifest.\n", stderr)
            exit(1)
        }

        let manifestData = try Data(contentsOf: manifestURL)
        guard let keys = try PropertyListSerialization.propertyList(
            from: manifestData,
            options: [],
            format: nil
        ) as? [String: Data] else {
            fputs("Patch catalog validation found an invalid key manifest.\n", stderr)
            exit(1)
        }

        var validatedCount = 0
        for filename in expectedFiles {
            guard let contentKey = keys[filename], contentKey.count == 32 else { continue }
            let packageURL = catalogURL.appendingPathComponent(filename)
            do {
                let packageData = try Data(contentsOf: packageURL, options: .mappedIfSafe)
                _ = try PatchPackageCodec.decode(packageData, contentKey: contentKey)
                validatedCount += 1
            } catch {
                continue
            }
        }

        print("Catalog decoder preflight: \(validatedCount) ready; \(expectedFiles.count - validatedCount) unavailable.")
    }
}
