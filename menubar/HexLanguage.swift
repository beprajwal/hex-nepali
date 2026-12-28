// Shows Hex's current dictation language beside the notch: ने or EN.
// Install with ./menubar/install.sh
import AppKit

struct Selection: Decodable, Equatable { let model: String; let language: String }
struct Settings: Decodable { let transcription: Selection }
struct Model: Decodable { let id: String; let name: String }
struct ModelList: Decodable { let models: [Model] }

let settingsFile = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/hex/settings.json")
let hexPath = ["/opt/homebrew/bin/hex", "/usr/local/bin/hex"]
    .first { FileManager.default.isExecutableFile(atPath: $0) }

/// Runs the hex command off the main thread and hands its output back on it.
func hex(_ arguments: [String], then done: @escaping (Data) -> Void = { _ in }) {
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
        DispatchQueue.main.async { done(data) }
    }
}

/// A colored pill that opens the menu when clicked.
final class Pill: NSView {
    let label = NSTextField(labelWithString: "?")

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

    override func mouseDown(with event: NSEvent) {
        if let menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }
}

final class App: NSObject, NSApplicationDelegate {
    let pill = Pill(frame: NSRect(x: 0, y: 0, width: 36, height: 20))
    let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 36, height: 20),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let modelRow = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    var current: Selection?
    var modified: Date?

    func applicationDidFinishLaunching(_: Notification) {
        let menu = NSMenu()
        menu.addItem(modelRow)
        menu.addItem(.separator())
        let swap = NSMenuItem(title: "Swap Model", action: #selector(swapModel), keyEquivalent: "")
        swap.target = self
        menu.addItem(swap)
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: ""))
        pill.menu = menu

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
              let selection = try? JSONDecoder().decode(Settings.self, from: data).transcription
        else { return }
        modified = date
        guard selection != current else { return }
        current = selection
        let nepali = selection.language == "ne"
        pill.label.stringValue = nepali ? "ने" : selection.language.uppercased()
        pill.layer?.backgroundColor = (nepali ? NSColor.systemRed : .systemBlue).cgColor
        show(name: selection.model)
        hex(["model", "list", "--json"]) { [weak self] data in
            guard self?.current == selection,
                  let list = try? JSONDecoder().decode(ModelList.self, from: data),
                  let model = list.models.first(where: { $0.id == selection.model })
            else { return }
            self?.show(name: model.name)
        }
    }

    func show(name: String) {
        modelRow.title = name
        pill.toolTip = "Hex: \(name)"
    }

    @objc func swapModel() { hex(["model", "switch"]) }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
