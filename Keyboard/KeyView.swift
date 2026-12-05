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
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowOpacity = 1
        layer.shadowRadius = 0
        isMultipleTouchEnabled = false

        label.text = title
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.font = UIFont.systemFont(ofSize: style == .letter ? 23 : 16)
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

    private func updateColors() {
        let dark = traitCollection.userInterfaceStyle == .dark
        let bg: UIColor
        var fg: UIColor = dark ? .white : .black
        var shadow: UIColor = dark
            ? UIColor(white: 0, alpha: 0.55)
            : UIColor(red: 0.54, green: 0.54, blue: 0.55, alpha: 1)

        if style == .accent || isActive {
            bg = pressed ? UIColor.systemBlue.withAlphaComponent(0.75) : UIColor.systemBlue
            fg = .white
            shadow = UIColor(red: 0.03, green: 0.34, blue: 0.70, alpha: 1)
        } else if style == .letter {
            if dark {
                bg = pressed ? UIColor(white: 0.30, alpha: 1) : UIColor(white: 0.42, alpha: 1)
            } else {
                bg = pressed ? UIColor(red: 0.68, green: 0.70, blue: 0.74, alpha: 1) : UIColor.white
            }
        } else {
            if dark {
                bg = pressed ? UIColor(white: 0.42, alpha: 1) : UIColor(white: 0.28, alpha: 1)
            } else {
                bg = pressed ? UIColor.white : UIColor(red: 0.67, green: 0.70, blue: 0.73, alpha: 1)
            }
        }
        backgroundColor = bg
        label.textColor = fg
        icon.tintColor = fg
        layer.shadowColor = shadow.cgColor
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateColors()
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
