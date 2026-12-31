import Cocoa
import FlutterMacOS
import AVFoundation
import UniformTypeIdentifiers
import CryptoKit

class MainFlutterWindow: NSWindow, NSWindowDelegate {
  // Independent Flutter processes avoid implicit-view conflicts between
  // macOS engines in the same process. They inherit the authenticated
  // loopback session and are owned by the initiating editor.
  private var detachedProcesses: [String: Process] = [:]
  private var closing = false

  private func detach(_ kind: String) throws {
    guard ["schematic", "breadboard", "perfboard", "stripboard", "turretboard"].contains(kind),
          !closing,
          ProcessInfo.processInfo.environment["TAPE_DETACHED_WINDOW"] != "1",
          let executable = Bundle.main.executableURL else {
      throw CocoaError(.featureUnsupported)
    }
    if let existing = detachedProcesses[kind], existing.isRunning {
      NSRunningApplication(processIdentifier: existing.processIdentifier)?.activate(options: [.activateIgnoringOtherApps])
      return
    }
    let child = Process()
    child.executableURL = executable
    child.arguments = ["-ApplePersistenceIgnoreState", "YES"]
    var environment = ProcessInfo.processInfo.environment
    environment["TAPE_DETACHED_WINDOW"] = "1"
    environment["TAPE_INITIAL_WORKSPACE"] = kind
    child.environment = environment
    child.terminationHandler = { [weak self, weak child] _ in
      DispatchQueue.main.async {
        guard let self = self, let child = child,
              self.detachedProcesses[kind] === child else { return }
        self.detachedProcesses.removeValue(forKey: kind)
      }
    }
    try child.run()
    detachedProcesses[kind] = child
  }

  /// The close button asks to quit, so the interface can offer to save before
  /// the window is gone. A dedicated window just closes.
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    if ProcessInfo.processInfo.environment["TAPE_DETACHED_WINDOW"] == "1" { return true }
    DispatchQueue.main.async { NSApp.terminate(nil) }
    return false
  }

  func windowWillClose(_ notification: Notification) {
    closing = true
    player?.stop()
    for process in detachedProcesses.values where process.isRunning {
      process.terminate()
    }
    detachedProcesses.removeAll()
  }

  private var player: AVAudioPlayer?
  private var channel: FlutterMethodChannel?

  private func saveWithoutReplacing(_ data: Data, in folder: URL, name: String) throws -> String {
    let temporary = folder.appendingPathComponent(".tape-" + UUID().uuidString)
    try data.write(to: temporary, options: .atomic)
    defer { try? FileManager.default.removeItem(at: temporary) }
    let base = (name as NSString).deletingPathExtension
    let ext = (name as NSString).pathExtension
    for index in 0..<10000 {
      let suffix = ext.isEmpty ? "" : "." + ext
      let candidate = index == 0 ? name : "\(base) (\(index))\(suffix)"
      do {
        try FileManager.default.linkItem(at: temporary, to: folder.appendingPathComponent(candidate))
        return candidate
      } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileWriteFileExistsError {
        continue
      }
    }
    throw CocoaError(.fileWriteFileExists)
  }

  private func configure(_ controller: FlutterViewController) {
    contentViewController = controller
    delegate = self
    // Quitting does not close the window first: end the dedicated windows here too.
    NotificationCenter.default.addObserver(
      self, selector: #selector(windowWillClose(_:)),
      name: NSApplication.willTerminateNotification, object: nil)
    RegisterGeneratedPlugins(registry: controller)
    channel = FlutterMethodChannel(name: "tape/window", binaryMessenger: controller.engine.binaryMessenger)
    channel?.setMethodCallHandler { [weak self] call, reply in
      guard let window = self else { reply(nil); return }
      do {
        switch call.method {
        case "language-get":
          reply(UserDefaults.standard.string(forKey: "interfaceLanguage") ?? "system")
          return
        case "language-set":
          guard let language = call.arguments as? String,
                ["system", "it", "en"].contains(language) else {
            throw CocoaError(.fileReadUnknown)
          }
          if language == "system" {
            UserDefaults.standard.removeObject(forKey: "interfaceLanguage")
          } else {
            UserDefaults.standard.set(language, forKey: "interfaceLanguage")
          }
          reply(true)
          return
        case "theme-get":
          reply(UserDefaults.standard.string(forKey: "interfaceTheme") ?? "dark")
          return
        case "theme-set":
          guard let theme = call.arguments as? String,
                ["system", "light", "dark"].contains(theme) else {
            throw CocoaError(.fileReadUnknown)
          }
          UserDefaults.standard.set(theme, forKey: "interfaceTheme")
          reply(true)
          return
        case "mode-get":
          reply(UserDefaults.standard.string(forKey: "interfaceMode") ?? "expert")
          return
        case "mode-set":
          guard let mode = call.arguments as? String,
                ["beginner", "expert"].contains(mode) else {
            throw CocoaError(.fileReadUnknown)
          }
          UserDefaults.standard.set(mode, forKey: "interfaceMode")
          reply(true)
          return
        case "layout-get":
          reply(UserDefaults.standard.string(forKey: "interfaceLayout") ?? "")
          return
        case "layout-set":
          guard let layout = call.arguments as? String, layout.count < 2000 else {
            throw CocoaError(.fileReadUnknown)
          }
          UserDefaults.standard.set(layout, forKey: "interfaceLayout")
          reply(true)
          return
        case "prompt":
          guard let args = call.arguments as? [String:String] else { throw CocoaError(.fileReadUnknown) }
          let alert = NSAlert()
          alert.messageText = args["title"] ?? "Edit"
          let field = NSTextField(string: args["value"] ?? "")
          field.frame = NSRect(x: 0, y: 0, width: 420, height: alert.messageText.contains(".model") ? 140 : 28)
          field.usesSingleLineMode = !alert.messageText.contains(".model")
          field.lineBreakMode = .byCharWrapping
          alert.accessoryView = field
          alert.addButton(withTitle: args["apply"] ?? "Apply")
          alert.addButton(withTitle: args["cancel"] ?? "Cancel")
          alert.window.initialFirstResponder = field
          if alert.runModal() == .alertFirstButtonReturn {
            reply(field.stringValue)
            return
          }
        case "detach":
          guard let kind = call.arguments as? String else { throw CocoaError(.fileReadUnknown) }
          try window.detach(kind)
          reply(true)
          return
        case "toggle":
          window.toggleFullScreen(nil)
        case "stop":
          window.player?.stop()
        case "pause":
          window.player?.pause()
        case "resume":
          guard window.player?.play() == true else { throw CocoaError(.fileReadUnknown) }
        case "loop":
          window.player?.numberOfLoops = (call.arguments as? Bool == true) ? -1 : 0
        case "volume":
          window.player?.volume = (call.arguments as? NSNumber)?.floatValue ?? 0.35
        case "play":
          guard let options = call.arguments as? [String:Any],
                let data = options["bytes"] as? FlutterStandardTypedData else { throw CocoaError(.fileReadCorruptFile) }
          window.player = try AVAudioPlayer(data: data.data)
          window.player?.volume = (options["volume"] as? NSNumber)?.floatValue ?? 0.35
          window.player?.numberOfLoops = (options["loop"] as? Bool == true) ? -1 : 0
          guard window.player?.play() == true else { throw CocoaError(.fileReadUnknown) }
        case "open":
          let panel = NSOpenPanel()
          let ext = call.arguments as? String
          if let ext = ext, let type = UTType(filenameExtension: ext) {
            panel.allowedContentTypes = [type]
          }
          if window.run(panel) == .OK, let url = panel.url {
            let limit = ext == "zip" ? 12_000_000 : 5_000_000
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= limit else { throw CocoaError(.fileReadTooLarge) }
            let bytes = try Data(contentsOf: url)
            guard bytes.count <= limit else { throw CocoaError(.fileReadTooLarge) }
            reply(FlutterStandardTypedData(bytes: bytes))
            return
          }
        case "openNamed":
          // A file with its name and hash, never its folder: model files and datasheets.
          let panel = NSOpenPanel()
          let kinds = call.arguments as? [String] ?? []
          panel.allowedContentTypes = kinds.compactMap { UTType(filenameExtension: $0) }
          if window.run(panel) == .OK, let url = panel.url {
            let limit = 50_000_000
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= limit else { throw CocoaError(.fileReadTooLarge) }
            let bytes = try Data(contentsOf: url)
            let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            reply(["name": url.lastPathComponent, "sha256": hash,
                   "bytes": FlutterStandardTypedData(bytes: bytes)])
            return
          }
        case "pickFolder":
          let panel = NSOpenPanel()
          panel.canChooseFiles = false
          panel.canChooseDirectories = true
          panel.canCreateDirectories = true
          if let current = call.arguments as? String {
            var url = URL(fileURLWithPath: current)
            if !FileManager.default.fileExists(atPath: current) { url.deleteLastPathComponent() }
            panel.directoryURL = url
          }
          if window.run(panel) == .OK, let url = panel.url {
            reply(url.path)
            return
          }
        case "folder":
          // Remember one export folder with a persistent security scoped permission.
          let defaults = UserDefaults.standard
          if (call.arguments as? String) == "clear" {
            defaults.removeObject(forKey: "exportFolder")
            reply("")
            return
          }
          let panel = NSOpenPanel()
          panel.canChooseFiles = false
          panel.canChooseDirectories = true
          panel.canCreateDirectories = true
          let chosen = UserDefaults.standard.string(forKey: "interfaceLanguage")
            ?? Locale.preferredLanguages.first ?? "en"
          panel.prompt = chosen.hasPrefix("it") ? "Usa per le esportazioni" : "Use for exports"
          if window.run(panel) == .OK, let url = panel.url {
            let mark = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            defaults.set(mark, forKey: "exportFolder")
            reply(url.path)
            return
          }
        case "save":
          guard let args = call.arguments as? [String: Any],
                let bytes = args["bytes"] as? FlutterStandardTypedData,
                let name = args["name"] as? String else { throw CocoaError(.fileWriteUnknown) }
          let safe = (name as NSString).lastPathComponent
          var stale = false
          if args["ask"] as? Bool != true,
             let mark = UserDefaults.standard.data(forKey: "exportFolder"),
             let folder = try? URL(resolvingBookmarkData: mark, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale),
             folder.startAccessingSecurityScopedResource() {
            defer { folder.stopAccessingSecurityScopedResource() }
            let saved = try window.saveWithoutReplacing(bytes.data, in: folder, name: safe)
            reply(saved)
            return
          }
          let panel = NSSavePanel()
          panel.nameFieldStringValue = safe
          if window.run(panel) == .OK, let url = panel.url {
            try bytes.data.write(to: url, options: .atomic)
            reply(url.lastPathComponent)
            return
          }
        default: reply(FlutterMethodNotImplemented); return
        }
        reply(nil)
      } catch {
        reply(FlutterError(code: "native", message: error.localizedDescription, details: nil))
      }
    }
  }

  override func awakeFromNib() {
    let controller = FlutterViewController()
    configure(controller)
    super.awakeFromNib()
    let detached = ProcessInfo.processInfo.environment["TAPE_DETACHED_WINDOW"] == "1"
    title = "TapeCircuitLab"
    if detached { isRestorable = false }
    minSize = NSSize(width: 860, height: 620)
    if let area = screen?.visibleFrame {
      setContentSize(NSSize(width: min(1380, area.width * 0.94), height: min(900, area.height * 0.88)))
      center()
      if detached {
        // Centred like the first window it would cover it exactly, and
        // nothing would seem to have opened.
        setFrameOrigin(NSPoint(x: min(frame.minX + 48, area.maxX - frame.width),
                               y: max(frame.minY - 48, area.minY)))
      }
    }
    NSApp.activate(ignoringOtherApps: true)
    if detached {
      // The independent process needs to present its own window after the
      // application has completed its launch, rather than relying on focus
      // inherited from the editor that started it.
      DispatchQueue.main.async { [weak self] in
        guard let self = self else { return }
        // Set here because the launch writes the application name over it.
        if let kind = ProcessInfo.processInfo.environment["TAPE_INITIAL_WORKSPACE"] {
          self.title += " — " + (kind == "turretboard" ? "Turrets" : kind.capitalized)
        }
        self.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
      }
    }
  }

  /// Run a system panel, then give the keyboard back to the interface: without
  /// this Escape can stay unanswered until the next click.
  func run(_ panel: NSSavePanel) -> NSApplication.ModalResponse {
    let answer = panel.runModal()
    makeKeyAndOrderFront(nil)
    makeFirstResponder(contentViewController?.view)
    return answer
  }
}
