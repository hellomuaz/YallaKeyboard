import UIKit

enum KeyStyle { case letter, special, accent }

final class KeyView: UIView {
    var onDown: (() -> Void)?
    var onLongPress: (() -> Void)?
    var longPressDuration: TimeInterval = 0.6

    var isActive = false { didSet { updateColors() } }

    private let style: KeyStyle
    private let label = UILabel()
    private let icon = UIImageView()
    private var timer: Timer?
    private var pressed = false { didSet { updateColors() } }

    init(title: String = "", symbol: String? = nil, style: KeyStyle = .letter) {
        self.style = style
        super.init(frame: .zero)
        layer.cornerRadius = 5
        isMultipleTouchEnabled = false

        label.text = title
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.font = UIFont.systemFont(ofSize: style == .letter ? 22 : 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        icon.contentMode = .center
        icon.translatesAutoresizingMaskIntoConstraints = false
        addSubview(icon)
        if let s = symbol {
            let cfg = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
            icon.image = UIImage(systemName: s, withConfiguration: cfg)
        }

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            label.topAnchor.constraint(equalTo: topAnchor),
            label.bottomAnchor.constraint(equalTo: bottomAnchor),
            icon.leadingAnchor.constraint(equalTo: leadingAnchor),
            icon.trailingAnchor.constraint(equalTo: trailingAnchor),
            icon.topAnchor.constraint(equalTo: topAnchor),
            icon.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        updateColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    private func dyn(_ l: UIColor, _ d: UIColor) -> UIColor {
        return UIColor { $0.userInterfaceStyle == .dark ? d : l }
    }

    private func updateColors() {
        let bg: UIColor
        var fg: UIColor = .label
        if style == .accent || isActive {
            bg = pressed ? UIColor.systemBlue.withAlphaComponent(0.7) : UIColor.systemBlue
            fg = .white
        } else if style == .letter {
            bg = pressed
                ? dyn(UIColor(white: 0.68, alpha: 1), UIColor(white: 0.30, alpha: 1))
                : dyn(UIColor.white, UIColor(white: 0.42, alpha: 1))
        } else {
            bg = pressed
                ? dyn(UIColor.white, UIColor(white: 0.42, alpha: 1))
                : dyn(UIColor(red: 0.67, green: 0.70, blue: 0.73, alpha: 1), UIColor(white: 0.28, alpha: 1))
        }
        backgroundColor = bg
        label.textColor = fg
        icon.tintColor = fg
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        updateColors()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        pressed = true
        onDown?()
        if onLongPress != nil {
            timer?.invalidate()
            let t = Timer(timeInterval: longPressDuration, repeats: false) { [weak self] _ in
                self?.onLongPress?()
            }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        finish()
    }

    private func finish() {
        pressed = false
        timer?.invalidate()
        timer = nil
    }
}
