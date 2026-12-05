import UIKit

final class KBSettings {
    static let shared = KBSettings()
    private let d = UserDefaults.standard

    var autoAlpha: Bool { didSet { d.set(autoAlpha, forKey: "autoAlpha") } }
    var autoNum: Bool { didSet { d.set(autoNum, forKey: "autoNum") } }
    var delayMs: Int { didSet { d.set(delayMs, forKey: "delayMs") } }
    var keyHeight: CGFloat { didSet { d.set(Double(keyHeight), forKey: "keyHeight") } }
    var panelOpen: Bool { didSet { d.set(panelOpen, forKey: "panelOpen") } }

    private init() {
        autoAlpha = d.object(forKey: "autoAlpha") as? Bool ?? false
        autoNum = d.object(forKey: "autoNum") as? Bool ?? false
        delayMs = d.object(forKey: "delayMs") as? Int ?? 0
        let h = d.object(forKey: "keyHeight") as? Double ?? 44.0
        keyHeight = CGFloat(min(max(h, 34.0), 64.0))
        panelOpen = d.object(forKey: "panelOpen") as? Bool ?? false
    }
}
