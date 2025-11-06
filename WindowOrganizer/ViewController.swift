import Cocoa

class ViewController: NSViewController {

    private let windowManager = WindowManager.shared

    // UI Elements
    private lazy var memoryButton: NSButton = {
        let button = NSButton(title: "記憶 (Memory)", target: self, action: #selector(memoryButtonClicked))
        button.bezelStyle = .rounded
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private lazy var playbackButton: NSButton = {
        let button = NSButton(title: "再生 (Playback)", target: self, action: #selector(playbackButtonClicked))
        button.bezelStyle = .rounded
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private lazy var statusLabel: NSTextField = {
        let label = NSTextField(labelWithString: "Ready")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alignment = .center
        return label
    }()

    private lazy var infoLabel: NSTextField = {
        let label = NSTextField(wrappingLabelWithString: "このアプリは現在のウィンドウ配置を記憶し、再生できます。\n\n使い方:\n1. 「記憶」ボタンで現在のウィンドウ配置を保存\n2. 「再生」ボタンで保存したウィンドウ配置を復元\n\n※ 初回起動時、アクセシビリティ権限の許可が必要です。")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alignment = .center
        label.textColor = .secondaryLabelColor
        label.font = .systemFont(ofSize: 11)
        label.maximumNumberOfLines = 0
        return label
    }()

    private lazy var stackView: NSStackView = {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.distribution = .fillEqually
        return stack
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
    }

    private func setupUI() {
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        // Add buttons to stack view
        stackView.addArrangedSubview(infoLabel)
        stackView.addArrangedSubview(memoryButton)
        stackView.addArrangedSubview(playbackButton)
        stackView.addArrangedSubview(statusLabel)

        view.addSubview(stackView)

        // Setup constraints
        NSLayoutConstraint.activate([
            stackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stackView.widthAnchor.constraint(equalToConstant: 400),
            stackView.heightAnchor.constraint(equalToConstant: 300),

            memoryButton.heightAnchor.constraint(equalToConstant: 44),
            playbackButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    @objc private func memoryButtonClicked() {
        statusLabel.stringValue = "ウィンドウ配置を記憶中..."
        statusLabel.textColor = .systemBlue

        // Use a small delay to ensure the UI updates
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }

            let success = self.windowManager.saveWindowLayout()

            if success {
                self.statusLabel.stringValue = "✓ ウィンドウ配置を記憶しました"
                self.statusLabel.textColor = .systemGreen

                // Show success animation
                self.animateButton(self.memoryButton)
            } else {
                self.statusLabel.stringValue = "✗ ウィンドウ配置の記憶に失敗しました"
                self.statusLabel.textColor = .systemRed
            }

            // Reset status after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.statusLabel.stringValue = "Ready"
                self.statusLabel.textColor = .labelColor
            }
        }
    }

    @objc private func playbackButtonClicked() {
        statusLabel.stringValue = "ウィンドウ配置を復元中..."
        statusLabel.textColor = .systemBlue

        // Use a small delay to ensure the UI updates
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }

            let success = self.windowManager.restoreWindowLayout()

            if success {
                self.statusLabel.stringValue = "✓ ウィンドウ配置を復元しました"
                self.statusLabel.textColor = .systemGreen

                // Show success animation
                self.animateButton(self.playbackButton)
            } else {
                self.statusLabel.stringValue = "✗ ウィンドウ配置の復元に失敗しました (保存データがない可能性があります)"
                self.statusLabel.textColor = .systemRed
            }

            // Reset status after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.statusLabel.stringValue = "Ready"
                self.statusLabel.textColor = .labelColor
            }
        }
    }

    private func animateButton(_ button: NSButton) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.1
            button.animator().alphaValue = 0.5
        }, completionHandler: {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.1
                button.animator().alphaValue = 1.0
            })
        })
    }

    override var representedObject: Any? {
        didSet {
            // Update the view, if already loaded.
        }
    }
}
