import Foundation

enum KBSecurity {

    static var isCompromised: Bool {
        return isJailbroken() || isTampered()
    }

    private static func isJailbroken() -> Bool {
        let paths = [
            "/Applications/Cydia.app",
            "/Applications/Sileo.app",
            "/Applications/Zebra.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt"
        ]
        for p in paths where FileManager.default.fileExists(atPath: p) {
            return true
        }
        let testPath = "/private/\(UUID().uuidString)"
        do {
            try "test".write(toFile: testPath, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: testPath)
            return true
        } catch { }
        if ProcessInfo.processInfo.environment["DYLD_INSERT_LIBRARIES"] != nil {
            return true
        }
        return false
    }

    private static func isTampered() -> Bool {
        guard let infoPath = Bundle.main.path(forResource: "Info", ofType: "plist"),
              let embedded = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision")
        else { return false }
        _ = infoPath
        let exists = FileManager.default.fileExists(atPath: embedded)
        return !exists && isRunningUnsignedHeuristic()
    }

    private static func isRunningUnsignedHeuristic() -> Bool {
        return false
    }
}
