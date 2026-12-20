import Foundation

enum ExploitSupportPolicy {
    static let verifiedIOS17Range = "17.0–17.7.x"
    static let verifiedIOS18Range = "18.0–18.7.1"
    static let verifiedIOS26Range = "26.0–26.6.1"

    static let verifiedIOS27Builds: [(beta: Int, publicBeta: Int?, build: String)] = [
        (1, nil, "24A5355q"),
        (2, nil, "24A5370h"),
        (3, 1, "24A5380h"),
        (4, 2, "24A5390f")
    ]

    // This build is enabled only as an experimental MHA-C2 test candidate.
    // It is not included in the verified compatibility claims until Apply/Restore
    // has been exercised on a physical device.
    static let experimentalIOS27Builds: [(minor: Int, patch: Int, build: String)] = [
        (2, 0, "24B119")
    ]

    static func iOS27BetaNumber(for build: String) -> Int? {
        verifiedIOS27Builds.first { $0.build == build }?.beta
    }

    static func iOS27PublicBetaNumber(for build: String) -> Int? {
        verifiedIOS27Builds.first { $0.build == build }?.publicBeta
    }

    static func supportsKernelExploit(major: Int, minor: Int, patch: Int) -> Bool {
        guard minor >= 0, patch >= 0 else { return false }

        if major == 17 {
            return minor <= 7
        }

        if major == 18 {
            return minor < 7 || (minor == 7 && patch <= 1)
        }

        return false
    }

    static func supportsNativeKernelExploit(major: Int, minor: Int, patch: Int) -> Bool {
        if supportsKernelExploit(major: major, minor: minor, patch: patch) {
            return true
        }

        // offsets_init() currently contains offsets only through iOS 26.0.x.
        // Do not run it on 26.1+ or on iOS 27 builds.
        return major == 26 && minor == 0 && patch >= 0
    }

    static func isWorseQueryCandidate(
        major: Int,
        minor: Int,
        patch: Int,
        build: String
    ) -> Bool {
        guard minor >= 0, patch >= 0 else { return false }
        if major == 26 {
            return minor < 7 || (minor == 7 && patch <= 2)
        }
        return major == 27 && minor == 2 && patch == 0 &&
            isExperimental(major: major, minor: minor, patch: patch, build: build)
    }

    static func isExperimental(major: Int, minor: Int, patch: Int, build: String) -> Bool {
        major == 27 && experimentalIOS27Builds.contains {
            $0.minor == minor && $0.patch == patch && $0.build == build
        }
    }

    static func isSupported(major: Int, minor: Int, patch: Int, build: String) -> Bool {
        if supportsKernelExploit(major: major, minor: minor, patch: patch) {
            return true
        }

        if major == 26 {
            guard minor >= 0, patch >= 0 else { return false }
            if minor < 6 || (minor == 6 && patch <= 1) { return true }
            return isWorseQueryCandidate(
                major: major,
                minor: minor,
                patch: patch,
                build: build
            ) && ContainerStore.worseQueryAppGroupIdentifier != nil
        }

        if major == 27, minor == 0, patch == 0 {
            return iOS27BetaNumber(for: build) != nil
        }

        return isExperimental(major: major, minor: minor, patch: patch, build: build)
    }
}
