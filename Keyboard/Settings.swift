import UIKit

final class KBSettings {
    static let shared = KBSettings()
    private let d = UserDefaults.standard

    var autoAlpha: Bool { didSet { d.set(autoAlpha, forKey: "autoAlpha") } }
    var autoNum: Bool { didSet { d.set(autoNum, forKey: "autoNum") } }
    var dropAlpha: Bool { didSet { d.set(dropAlpha, forKey: "dropAlpha") } }
    var dropNum: Bool { didSet { d.set(dropNum, forKey: "dropNum") } }
    var limitAlpha: Int { didSet { d.set(limitAlpha, forKey: "limitAlpha") } }
    var limitNum: Int { didSet { d.set(limitNum, forKey: "limitNum") } }
    var delayMs: Int { didSet { d.set(delayMs, forKey: "delayMs") } }
    var keyHeight: CGFloat { didSet { d.set(Double(keyHeight), forKey: "keyHeight") } }
    var panelOpen: Bool { didSet { d.set(panelOpen, forKey: "panelOpen") } }
    var theme: Int { didSet { d.set(theme, forKey: "theme") } }

    private init() {
        autoAlpha = d.object(forKey: "autoAlpha") as? Bool ?? false
        autoNum = d.object(forKey: "autoNum") as? Bool ?? false
        dropAlpha = d.object(forKey: "dropAlpha") as? Bool ?? false
        dropNum = d.object(forKey: "dropNum") as? Bool ?? false
        let la = d.object(forKey: "limitAlpha") as? Int ?? 5
        limitAlpha = min(max(la, 1), 10)
        let ln = d.object(forKey: "limitNum") as? Int ?? 5
        limitNum = min(max(ln, 1), 10)
        delayMs = d.object(forKey: "delayMs") as? Int ?? 0
        let h = d.object(forKey: "keyHeight") as? Double ?? 44.0
        keyHeight = CGFloat(min(max(h, 34.0), 64.0))
        panelOpen = d.object(forKey: "panelOpen") as? Bool ?? false
        let t = d.object(forKey: "theme") as? Int ?? 2
        theme = min(max(t, 0), 2)
    }
}
