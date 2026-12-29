import AppKit

public struct OpenSourceCredit: Sendable {
    public let name: String
    public let url: String
    public let author: String
    public let license: String
    public let usage: String

    public init(name: String, url: String, author: String, license: String, usage: String) {
        self.name = name
        self.url = url
        self.author = author
        self.license = license
        self.usage = usage
    }
}

public struct AboutApp: Sendable {
    public let name: String
    public let summary: String
    public let repository: String
    public let credits: [OpenSourceCredit]
    public let disclaimer: String

    public init(name: String, summary: String, repository: String, credits: [OpenSourceCredit], disclaimer: String) {
        self.name = name
        self.summary = summary
        self.repository = repository
        self.credits = credits
        self.disclaimer = disclaimer
    }
}

/// 上游 AboutKit 仓库不可用时的本地精简实现，保留原有调用接口与基本「关于」窗口。
public final class AboutWindowController: NSWindowController {
    private let app: AboutApp

    public init(app: AboutApp) {
        self.app = app
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 520),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "关于 \(app.name)"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.contentView = makeContent()
        window.setContentSize(window.contentView!.fittingSize)
        window.center()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func show() {
        guard let window else { return }
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    public func render(to url: URL) {
        guard let window, let view = window.contentView else { return }
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        let rect = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: rect) else { return }
        view.cacheDisplay(in: rect, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    private func label(_ text: String, font: NSFont, color: NSColor = .labelColor) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = font
        field.textColor = color
        field.maximumNumberOfLines = 0
        field.preferredMaxLayoutWidth = 420
        return field
    }

    private func makeContent() -> NSView {
        let root = NSView()
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 30),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -30),
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 26),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -26),
            stack.widthAnchor.constraint(equalToConstant: 420),
        ])

        if let imageURL = Bundle.module.url(forResource: "author", withExtension: "jpg"),
           let image = NSImage(contentsOf: imageURL) {
            let imageView = NSImageView(image: image)
            imageView.imageScaling = .scaleProportionallyUpOrDown
            imageView.wantsLayer = true
            imageView.layer?.cornerRadius = 16
            imageView.layer?.masksToBounds = true
            NSLayoutConstraint.activate([
                imageView.widthAnchor.constraint(equalToConstant: 64),
                imageView.heightAnchor.constraint(equalToConstant: 64),
            ])
            stack.addArrangedSubview(imageView)
        }

        stack.addArrangedSubview(label(app.name, font: .systemFont(ofSize: 22, weight: .bold)))
        stack.addArrangedSubview(label(app.summary, font: .systemFont(ofSize: 13), color: .secondaryLabelColor))

        if let url = URL(string: app.repository) {
            let link = NSButton(title: app.repository, target: self, action: #selector(openRepository))
            link.isBordered = false
            link.contentTintColor = .linkColor
            stack.addArrangedSubview(link)
        }

        stack.addArrangedSubview(label("开源致谢", font: .systemFont(ofSize: 13, weight: .semibold)))
        for credit in app.credits {
            stack.addArrangedSubview(label(
                "\(credit.name)（\(credit.license)）· \(credit.author)\n\(credit.usage)",
                font: .systemFont(ofSize: 11),
                color: .secondaryLabelColor
            ))
        }
        stack.addArrangedSubview(label(app.disclaimer, font: .systemFont(ofSize: 11), color: .tertiaryLabelColor))
        return root
    }

    @objc private func openRepository() {
        if let url = URL(string: app.repository) { NSWorkspace.shared.open(url) }
    }
}

/// 调试编号仅作者本地使用；上游实现不可用后保留接口，不改变正常窗口。
public enum DebugLabels {
    public static var fileURL: URL?
    public static var windowPrefix: ((NSWindow) -> String?)?
    public static func start() {}
    public static func decorate(_ menu: NSMenu) {}
}
