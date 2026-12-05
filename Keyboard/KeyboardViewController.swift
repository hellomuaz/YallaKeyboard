import UIKit

final class GridView: UIView {
    var keys: [KeyView] = []

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if isHidden || !isUserInteractionEnabled { return nil }
        if !bounds.contains(point) { return nil }
        var best: KeyView? = nil
        var bestD = CGFloat.greatestFiniteMagnitude
        for k in keys {
            let f = k.frame
            let dx = max(f.minX - point.x, 0, point.x - f.maxX)
            let dy = max(f.minY - point.y, 0, point.y - f.maxY)
            let d = (dx * dx + dy * dy).squareRoot()
            if d < bestD { bestD = d; best = k }
        }
        if let b = best, bestD <= 14 { return b }
        return nil
    }
}

private func makeLabel(_ t: String) -> UILabel {
    let l = UILabel()
    l.text = t
    l.font = UIFont.systemFont(ofSize: 13, weight: .medium)
    l.textColor = .label
    l.adjustsFontSizeToFitWidth = true
    l.minimumScaleFactor = 0.7
    return l
}

final class KeyboardViewController: UIInputViewController {

    private enum Page { case alpha, num, sym }
    private enum Kind { case alpha, num, other }

    private struct Spec {
        let view: KeyView
        let col: Int
        let row: Int
        let cs: Int
        let rs: Int
    }

    private let st = KBSettings.shared

    private let topBar: CGFloat = 32
    private let rowH: CGFloat = 32
    private let panelHeight: CGFloat = 198
    private let hGap: CGFloat = 6
    private let vGap: CGFloat = 11

    private var page: Page = .alpha
    private var cols = 20
    private var specs: [Spec] = []
    private var heightC: NSLayoutConstraint!
    private var countA = 0
    private var countN = 0

    private let grid = GridView()
    private let panel = UIView()
    private var toggleKey: KeyView!

    private let alphaLabel = makeLabel("AutoAlpha")
    private let numLabel = makeLabel("AutoNum")
    private let dropALabel = makeLabel("DropAlpha")
    private let dropNLabel = makeLabel("DropNum")
    private let delayLabel = makeLabel("Delay")
    private let heightLabel = makeLabel("Height")
    private let themeLabel = makeLabel("Theme")
    private let limitAValue = makeLabel("5")
    private let limitNValue = makeLabel("5")
    private let delayValue = makeLabel("0 ms")
    private let swAlpha = UISwitch()
    private let swNum = UISwitch()
    private let swDropA = UISwitch()
    private let swDropN = UISwitch()
    private let limitASlider = UISlider()
    private let limitNSlider = UISlider()
    private let delaySlider = UISlider()
    private let heightSlider = UISlider()
    private let themeSeg = UISegmentedControl(items: ["Light", "Dark", "Auto"])

    private let lockView = UIView()
    private let lockLabel = UILabel()
    private var lockGlobe: KeyView!
    private var lockCopy: KeyView!
    private var lockRefresh: KeyView!

    // MARK: - Setup

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshLock(force: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor {
            $0.userInterfaceStyle == .dark
                ? UIColor(white: 0.12, alpha: 1)
                : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1)
        }

        setupPanel()
        view.addSubview(panel)
        view.addSubview(grid)

        toggleKey = KeyView(title: "", symbol: "slider.horizontal.3", style: .special)
        toggleKey.isActive = st.panelOpen
        toggleKey.onDown = { [weak self] in self?.togglePanel() }
        view.addSubview(toggleKey)
        setupLock()

        heightC = view.heightAnchor.constraint(equalToConstant: 250)
        heightC.priority = UILayoutPriority(999)
        heightC.isActive = true

        buildPage()
        updateHeight()
        applyTheme()
    }

    private func setupPanel() {
        let all: [UIView] = [
            alphaLabel, numLabel, dropALabel, dropNLabel, delayLabel, heightLabel, themeLabel,
            limitAValue, limitNValue, delayValue,
            swAlpha, swNum, swDropA, swDropN,
            limitASlider, limitNSlider, delaySlider, heightSlider, themeSeg
        ]
        for v in all { panel.addSubview(v) }

        limitAValue.textAlignment = .right
        limitNValue.textAlignment = .right
        delayValue.textAlignment = .right

        swAlpha.isOn = st.autoAlpha
        swNum.isOn = st.autoNum
        swDropA.isOn = st.dropAlpha
        swDropN.isOn = st.dropNum
        swAlpha.addTarget(self, action: #selector(alphaChanged), for: .valueChanged)
        swNum.addTarget(self, action: #selector(numChanged), for: .valueChanged)
        swDropA.addTarget(self, action: #selector(dropAChanged), for: .valueChanged)
        swDropN.addTarget(self, action: #selector(dropNChanged), for: .valueChanged)

        limitASlider.minimumValue = 1
        limitASlider.maximumValue = 10
        limitASlider.value = Float(st.limitAlpha)
        limitAValue.text = "\(st.limitAlpha)"
        limitASlider.addTarget(self, action: #selector(limitAChanged), for: .valueChanged)

        limitNSlider.minimumValue = 1
        limitNSlider.maximumValue = 10
        limitNSlider.value = Float(st.limitNum)
        limitNValue.text = "\(st.limitNum)"
        limitNSlider.addTarget(self, action: #selector(limitNChanged), for: .valueChanged)

        delaySlider.minimumValue = 0
        delaySlider.maximumValue = 500
        delaySlider.value = Float(st.delayMs)
        delayValue.text = "\(st.delayMs) ms"
        delaySlider.addTarget(self, action: #selector(delayChanged), for: .valueChanged)

        heightSlider.minimumValue = 34
        heightSlider.maximumValue = 64
        heightSlider.value = Float(st.keyHeight)
        heightSlider.addTarget(self, action: #selector(heightChanged), for: .valueChanged)

        themeSeg.selectedSegmentIndex = st.theme
        themeSeg.addTarget(self, action: #selector(themeChanged), for: .valueChanged)
    }

    // MARK: - Panel actions

    private func resetCounts() {
        countA = 0
        countN = 0
    }

    @objc private func alphaChanged() { st.autoAlpha = swAlpha.isOn; resetCounts() }
    @objc private func numChanged() { st.autoNum = swNum.isOn; resetCounts() }
    @objc private func dropAChanged() { st.dropAlpha = swDropA.isOn; resetCounts() }
    @objc private func dropNChanged() { st.dropNum = swDropN.isOn; resetCounts() }

    @objc private func limitAChanged() {
        let v = Int(limitASlider.value.rounded())
        limitASlider.value = Float(v)
        st.limitAlpha = v
        limitAValue.text = "\(v)"
        resetCounts()
    }

    @objc private func limitNChanged() {
        let v = Int(limitNSlider.value.rounded())
        limitNSlider.value = Float(v)
        st.limitNum = v
        limitNValue.text = "\(v)"
        resetCounts()
    }

    @objc private func delayChanged() {
        let v = Int(delaySlider.value.rounded())
        st.delayMs = v
        delayValue.text = "\(v) ms"
    }

    @objc private func heightChanged() {
        st.keyHeight = CGFloat(heightSlider.value)
        updateHeight()
        view.setNeedsLayout()
    }

    @objc private func themeChanged() {
        st.theme = themeSeg.selectedSegmentIndex
        applyTheme()
    }

    private func applyTheme() {
        let s: UIUserInterfaceStyle
        switch st.theme {
        case 0: s = .light
        case 1: s = .dark
        default: s = .unspecified
        }
        view.overrideUserInterfaceStyle = s
    }

    private func togglePanel() {
        st.panelOpen.toggle()
        toggleKey.isActive = st.panelOpen
        updateHeight()
        view.setNeedsLayout()
    }

    private func updateHeight() {
        let p: CGFloat = st.panelOpen ? panelHeight : 0
        let g = 4 * st.keyHeight + 3 * vGap + 6
        heightC.constant = topBar + p + g
    }

    // MARK: - Layout

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let W = view.bounds.width

        toggleKey.frame = CGRect(x: 6, y: 3, width: 36, height: 26)

        var y = topBar
        panel.isHidden = !st.panelOpen
        if st.panelOpen {
            panel.frame = CGRect(x: 0, y: y, width: W, height: panelHeight)
            layoutPanel(W)
            y += panelHeight
        }

        let kh = st.keyHeight
        grid.frame = CGRect(x: 0, y: y, width: W, height: 4 * kh + 3 * vGap + 6)

        let m: CGFloat = 3
        let unit = (W - 2 * m) / CGFloat(cols)
        for s in specs {
            let x = m + CGFloat(s.col) * unit + hGap / 2
            let w = CGFloat(s.cs) * unit - hGap
            let yy = CGFloat(s.row) * (kh + vGap)
            let h = CGFloat(s.rs) * kh + CGFloat(s.rs - 1) * vGap
            s.view.frame = CGRect(x: x, y: yy, width: w, height: h)
        }

        layoutLock()
    }

    private func layoutPanel(_ W: CGFloat) {
        let r = rowH
        let lw: CGFloat = 76
        let sx: CGFloat = 8 + lw

        alphaLabel.frame = CGRect(x: 8, y: 0, width: lw, height: r)
        swAlpha.center = CGPoint(x: sx + 25.5, y: r / 2)
        numLabel.frame = CGRect(x: W / 2 + 4, y: 0, width: 66, height: r)
        swNum.center = CGPoint(x: W / 2 + 4 + 66 + 25.5, y: r / 2)

        dropALabel.frame = CGRect(x: 8, y: r, width: lw, height: r)
        swDropA.center = CGPoint(x: sx + 25.5, y: r + r / 2)
        limitASlider.frame = CGRect(x: sx + 58, y: r, width: W - (sx + 58) - 44, height: r)
        limitAValue.frame = CGRect(x: W - 40, y: r, width: 32, height: r)

        dropNLabel.frame = CGRect(x: 8, y: 2 * r, width: lw, height: r)
        swDropN.center = CGPoint(x: sx + 25.5, y: 2 * r + r / 2)
        limitNSlider.frame = CGRect(x: sx + 58, y: 2 * r, width: W - (sx + 58) - 44, height: r)
        limitNValue.frame = CGRect(x: W - 40, y: 2 * r, width: 32, height: r)

        delayLabel.frame = CGRect(x: 8, y: 3 * r, width: lw, height: r)
        delaySlider.frame = CGRect(x: sx, y: 3 * r, width: W - sx - 66, height: r)
        delayValue.frame = CGRect(x: W - 62, y: 3 * r, width: 54, height: r)

        heightLabel.frame = CGRect(x: 8, y: 4 * r, width: lw, height: r)
        heightSlider.frame = CGRect(x: sx, y: 4 * r, width: W - sx - 12, height: r)

        themeLabel.frame = CGRect(x: 8, y: 5 * r, width: lw, height: r)
        themeSeg.frame = CGRect(x: sx, y: 5 * r + 2, width: W - sx - 12, height: r - 4)
    }

    // MARK: - Pages

    private func add(_ v: KeyView, _ col: Int, _ row: Int, _ cs: Int, _ rs: Int = 1) {
        specs.append(Spec(view: v, col: col, row: row, cs: cs, rs: rs))
    }

    private func buildPage() {
        for s in specs { s.view.removeFromSuperview() }
        specs = []

        switch page {
        case .alpha:
            cols = 20
            let r1 = Array("QWERTYUIOP").map { String($0) }
            let r2 = Array("ASDFGHJKL").map { String($0) }
            let r3 = Array("ZXCVBNM").map { String($0) }
            for (i, c) in r1.enumerated() { add(letterKey(c), i * 2, 0, 2) }
            for (i, c) in r2.enumerated() { add(letterKey(c), 1 + i * 2, 1, 2) }
            for (i, c) in r3.enumerated() { add(letterKey(c), 3 + i * 2, 2, 2) }
            add(eraseKey(), 17, 2, 3)
            add(pageKey("123", .num), 0, 3, 4)
            add(globeKey(), 4, 3, 3)
            add(spaceKey(), 7, 3, 9)
            add(sendKey(), 16, 3, 4)

        case .num:
            cols = 5
            add(symbolKey(","), 0, 0, 1)
            add(digitKey("1"), 1, 0, 1)
            add(digitKey("2"), 2, 0, 1)
            add(digitKey("3"), 3, 0, 1)
            add(eraseKey(), 4, 0, 1, 2)
            add(pageKey("#@$", .sym), 0, 1, 1)
            add(digitKey("4"), 1, 1, 1)
            add(digitKey("5"), 2, 1, 1)
            add(digitKey("6"), 3, 1, 1)
            add(pageKey("ABC", .alpha), 0, 2, 1)
            add(digitKey("7"), 1, 2, 1)
            add(digitKey("8"), 2, 2, 1)
            add(digitKey("9"), 3, 2, 1)
            add(sendKey(), 4, 2, 1, 2)
            add(globeKey(), 0, 3, 1)
            add(symbolKey(".", label: ".,:"), 1, 3, 1)
            add(digitKey("0"), 2, 3, 1)
            add(spaceKey(), 3, 3, 1)

        case .sym:
            cols = 5
            add(symbolKey(","), 0, 0, 1)
            add(symbolKey("#"), 1, 0, 1)
            add(symbolKey("@"), 2, 0, 1)
            add(symbolKey("$"), 3, 0, 1)
            add(eraseKey(), 4, 0, 1, 2)
            add(pageKey("123", .num), 0, 1, 1)
            add(symbolKey("%"), 1, 1, 1)
            add(symbolKey("&"), 2, 1, 1)
            add(symbolKey("*"), 3, 1, 1)
            add(pageKey("ABC", .alpha), 0, 2, 1)
            add(symbolKey("("), 1, 2, 1)
            add(symbolKey(")"), 2, 2, 1)
            add(symbolKey("!"), 3, 2, 1)
            add(sendKey(), 4, 2, 1, 2)
            add(globeKey(), 0, 3, 1)
            add(symbolKey(":"), 1, 3, 1)
            add(symbolKey("?"), 2, 3, 1)
            add(spaceKey(), 3, 3, 1)
        }

        for s in specs { grid.addSubview(s.view) }
        grid.keys = specs.map { $0.view }
        view.setNeedsLayout()
    }

    // MARK: - Key factories

    private func letterKey(_ ch: String) -> KeyView {
        let k = KeyView(title: ch, style: .letter)
        k.onDown = { [weak self] in
            self?.typeChar(ch, kind: .alpha)
        }
        return k
    }

    private func digitKey(_ ch: String) -> KeyView {
        let k = KeyView(title: ch, style: .letter)
        k.onDown = { [weak self] in
            self?.typeChar(ch, kind: .num)
        }
        return k
    }

    private func symbolKey(_ ch: String, label: String? = nil) -> KeyView {
        let k = KeyView(title: label ?? ch, style: .letter)
        k.onDown = { [weak self] in
            self?.typeChar(ch, kind: .other)
        }
        return k
    }

    private func pageKey(_ title: String, _ target: Page) -> KeyView {
        let k = KeyView(title: title, style: .special)
        k.onDown = { [weak self] in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.page = target
                self.buildPage()
            }
        }
        return k
    }

    private func eraseKey() -> KeyView {
        let k = KeyView(title: "", symbol: "delete.left", style: .special)
        k.onDown = { [weak self] in self?.eraseOne() }
        k.longPressDuration = 0.6
        k.onLongPress = { [weak self] in
            self?.resetCounts()
            self?.clearAll()
        }
        return k
    }

    private func spaceKey() -> KeyView {
        let k = KeyView(title: "space", style: .letter)
        k.onDown = { [weak self] in self?.textDocumentProxy.insertText(" ") }
        return k
    }

    private func sendKey() -> KeyView {
        let k = KeyView(title: "Send", style: .accent)
        k.onDown = { [weak self] in
            self?.resetCounts()
            self?.textDocumentProxy.insertText("\n")
        }
        return k
    }

    private func globeKey() -> KeyView {
        let k = KeyView(title: "", symbol: "globe", style: .special)
        k.onDown = { [weak self] in self?.advanceToNextInputMode() }
        return k
    }

    // MARK: - Typing

    private func typeChar(_ c: String, kind: Kind) {
        textDocumentProxy.insertText(c)
        var shouldSend = false
        switch kind {
        case .alpha:
            if st.dropAlpha {
                countA += 1
                if countA >= st.limitAlpha { shouldSend = true }
            } else if st.autoAlpha {
                shouldSend = true
            }
        case .num:
            if st.dropNum {
                countN += 1
                if countN >= st.limitNum { shouldSend = true }
            } else if st.autoNum {
                shouldSend = true
            }
        case .other:
            break
        }
        if shouldSend { fireSend() }
    }

    private func fireSend() {
        resetCounts()
        let d = st.delayMs
        if d <= 0 {
            textDocumentProxy.insertText("\n")
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(d)) { [weak self] in
                self?.textDocumentProxy.insertText("\n")
            }
        }
    }

    private func eraseOne() {
        let p = textDocumentProxy
        if let last = p.documentContextBeforeInput?.last {
            if last.isLetter {
                if countA > 0 { countA -= 1 }
            } else if last.isNumber {
                if countN > 0 { countN -= 1 }
            }
        }
        p.deleteBackward()
    }

    private func clearAll() {
        let p = textDocumentProxy
        if let after = p.documentContextAfterInput, !after.isEmpty {
            p.adjustTextPosition(byCharacterOffset: after.count)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.deleteAllBefore()
        }
    }

    private func deleteAllBefore() {
        let p = textDocumentProxy
        var n = 0
        while n < 40, let b = p.documentContextBeforeInput, !b.isEmpty {
            for _ in 0..<b.count { p.deleteBackward() }
            n += 1
        }
    }
}

extension KeyboardViewController {

    fileprivate func setupLock() {
        lockView.backgroundColor = UIColor {
            $0.userInterfaceStyle == .dark
                ? UIColor(white: 0.12, alpha: 1)
                : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1)
        }
        lockLabel.numberOfLines = 0
        lockLabel.textAlignment = .center
        lockLabel.textColor = .label
        lockLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        lockLabel.adjustsFontSizeToFitWidth = true
        lockLabel.minimumScaleFactor = 0.6
        lockView.addSubview(lockLabel)

        lockGlobe = KeyView(title: "", symbol: "globe", style: .special)
        lockGlobe.onDown = { [weak self] in self?.advanceToNextInputMode() }
        lockView.addSubview(lockGlobe)

        lockCopy = KeyView(title: "Copy ID", style: .special)
        lockCopy.onDown = { [weak self] in
            guard let self = self else { return }
            if self.hasFullAccess {
                UIPasteboard.general.string = KBLock.shared.deviceID
                self.lockLabel.text = "ID copy ho gayi: " + KBLock.shared.deviceID
            }
        }
        lockView.addSubview(lockCopy)

        lockRefresh = KeyView(title: "Refresh", style: .accent)
        lockRefresh.onDown = { [weak self] in
            self?.lockLabel.text = "Check ho raha hai..."
            self?.refreshLock(force: true)
        }
        lockView.addSubview(lockRefresh)

        view.addSubview(lockView)
        applyLock()
    }

    fileprivate func layoutLock() {
        let W = view.bounds.width
        let H = view.bounds.height
        lockView.frame = view.bounds
        view.bringSubviewToFront(lockView)
        lockLabel.frame = CGRect(x: 12, y: 8, width: W - 24, height: max(H - 70, 40))
        let y = max(H - 54, 0)
        lockGlobe.frame = CGRect(x: 8, y: y, width: 56, height: 44)
        let each = (W - 80 - 8) / 2
        lockCopy.frame = CGRect(x: 72, y: y, width: each, height: 44)
        lockRefresh.frame = CGRect(x: 72 + each + 8, y: y, width: each, height: 44)
    }

    fileprivate func refreshLock(force: Bool) {
        applyLock()
        guard hasFullAccess else { return }
        KBLock.shared.check(force: force) { [weak self] _ in
            self?.applyLock()
        }
    }

    fileprivate func applyLock() {
        let ok = KBLock.shared.isAllowed
        lockView.isHidden = ok
        if ok { return }
        let id = KBLock.shared.deviceID
        if hasFullAccess {
            lockLabel.text = "Activation required\nDevice ID: " + id + "\nYe ID admin ko bhejen, phir Refresh dabayen"
        } else {
            lockLabel.text = "Activation required\nDevice ID: " + id + "\nSettings > Keyboards > Yalla Keyboard mein Allow Full Access ON karen"
        }
    }
}
