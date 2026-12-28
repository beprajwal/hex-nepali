// Shows Hex's current dictation language beside the notch: ने or EN.
// Install with ./menubar/install.sh
import AppKit

struct Selection: Codable, Equatable { let model: String; let language: String }
struct Settings: Decodable {
    let transcription: Selection
    let transcription_recents: [Selection]?
}
struct Model: Decodable {
    let id: String
    let name: String
    let languages: [String]
    let installed: Bool
}
struct ModelList: Decodable { let models: [Model] }

let settingsFile = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/hex/settings.json")
let hexPath = ["/opt/homebrew/bin/hex", "/usr/local/bin/hex"]
    .first { FileManager.default.isExecutableFile(atPath: $0) }

/// Runs the hex command off the main thread and hands its output back on it.
func hex(_ arguments: [String], then done: @escaping (Data, Bool) -> Void = { _, _ in }) {
    guard let hexPath else { return }
    DispatchQueue.global().async {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: hexPath)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        DispatchQueue.main.async { done(data, process.terminationStatus == 0) }
    }
}

/// A colored pill that calls `onClick`.
final class Pill: NSView {
    let label = NSTextField(labelWithString: "?")
    var onClick: () -> Void = {}

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = frame.height / 2
        label.font = .systemFont(ofSize: 12, weight: .bold)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func mouseDown(with _: NSEvent) { onClick() }
}

final class App: NSObject, NSApplicationDelegate {
    let pill = Pill(frame: NSRect(x: 0, y: 0, width: 36, height: 20))
    let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 36, height: 20),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var current: Selection?
    var recents: [Selection] = []
    var models: [Model] = []
    var modified: Date?

    func applicationDidFinishLaunching(_: Notification) {
        pill.onClick = { [weak self] in self?.openMenu() }
        panel.contentView = pill
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        place()
        NotificationCenter.default.addObserver(
            self, selector: #selector(place), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        refresh()
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
    }

    /// In the menu bar, just left of the notch, or centered on a screen without one. A normal menu
    /// bar icon won't do: when the bar is full, macOS hides the extra icons behind the notch.
    @objc func place() {
        guard let screen = NSScreen.screens.first else { return }
        let size = panel.frame.size
        let bar = max(screen.safeAreaInsets.top, 24)
        let x = screen.auxiliaryTopLeftArea.map { $0.maxX - size.width - 6 } ?? screen.frame.midX - size.width / 2
        panel.setFrameOrigin(NSPoint(x: x, y: screen.frame.maxY - (bar + size.height) / 2))
        panel.orderFrontRegardless()
    }

    /// Hex saves the selection once the new model has loaded, so this follows the real state.
    func refresh() {
        let date = (try? FileManager.default.attributesOfItem(atPath: settingsFile.path))?[.modificationDate] as? Date
        guard let date, date != modified,
              let data = try? Data(contentsOf: settingsFile),
              let settings = try? JSONDecoder().decode(Settings.self, from: data)
        else { return }
        modified = date
        recents = settings.transcription_recents ?? []
        guard settings.transcription != current else { return }
        current = settings.transcription
        draw()
        loadModels()
    }

    func loadModels(then done: @escaping () -> Void = {}) {
        hex(["model", "list", "--json"]) { [weak self] data, _ in
            guard let self else { return }
            if let list = try? JSONDecoder().decode(ModelList.self, from: data) {
                models = list.models.filter(\.installed)
                draw()
            }
            done()
        }
    }

    /// The language a model is used in: the one it runs in now, the last one, or Nepali for an
    /// imported model that knows it. Nil leaves the choice to Hex.
    func language(of model: Model) -> String? {
        if let current, current.model == model.id { return current.language }
        if let recent = recents.first(where: { $0.model == model.id }) { return recent.language }
        if model.id.hasPrefix("custom-"), model.languages.contains("ne") { return "ne" }
        return model.languages.count == 1 ? model.languages[0] : nil
    }

    func draw() {
        guard let current else { return }
        let nepali = current.language == "ne"
        var text = nepali ? "ने" : current.language.uppercased()
        let model = models.first { $0.id == current.model }
        // With two models for one language, the language alone doesn't say which is on.
        if let model, models.filter({ language(of: $0) == current.language }).count > 1 {
            text += " " + (model.name.split(separator: " ").last ?? "")
        }
        pill.label.stringValue = text
        pill.toolTip = "Hex: \(model?.name ?? current.model)"
        pill.layer?.backgroundColor = (nepali ? NSColor.systemRed : .systemBlue).cgColor
        panel.setContentSize(NSSize(width: max(36, pill.label.intrinsicContentSize.width + 16), height: 20))
        place()
    }

    func openMenu() {
        loadModels { [weak self] in
            guard let self else { return }
            let menu = makeMenu()
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: -6), in: pill)
        }
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        for model in models {
            let code = language(of: model)
            let name = code.flatMap { Locale.current.localizedString(forLanguageCode: $0) }
            let row = NSMenuItem(title: name.map { "\(model.name) (\($0))" } ?? model.name,
                                 action: #selector(pick), keyEquivalent: "")
            row.target = self
            row.representedObject = model.id
            row.state = model.id == current?.model ? .on : .off
            menu.addItem(row)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: ""))
        return menu
    }

    @objc func pick(_ row: NSMenuItem) {
        guard let model = models.first(where: { $0.id == row.representedObject as? String }),
              let previous = current, model.id != previous.model
        else { return }
        let code = language(of: model)
        pill.alphaValue = 0.5 // until the model has loaded
        hex(["model", "use", model.id] + (code.map { ["--language", $0] } ?? [])) { [weak self] _, worked in
            self?.pill.alphaValue = 1
            // Hex's swap shortcut goes to one saved model. Save the one just left when the language
            // changed, so the shortcut always swaps between the last model of each language.
            guard worked, let code, code != previous.language,
                  let other = try? JSONEncoder().encode(previous)
            else { return }
            hex(["settings", "set", "model_switch_other", String(decoding: other, as: UTF8.self)])
        }
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
