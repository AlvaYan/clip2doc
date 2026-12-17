import AppKit
import SwiftUI
import Carbon.HIToolbox

final class MenuBar: NSObject, ObservableObject, NSPopoverDelegate {
    static let shared = MenuBar()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel = NSPopover()
    // Frost can move the status item back offscreen as soon as it forwards a click.
    // Keep a stable screen-space anchor for the lifetime of the popover.
    private let anchor = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 2, height: 2),
                                  styleMask: .borderless, backing: .buffered, defer: false)
    private var monitor: Any?
    @Published var config = Config.load()
    @Published var recording = false
    @Published var message = ""

    func install() {
        guard let button = item.button else { return }
        button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clip2Doc")
        button.toolTip = "Clip2Doc"
        button.target = self
        button.action = #selector(toggle)
        anchor.isOpaque = false
        anchor.backgroundColor = .clear
        anchor.hasShadow = false
        anchor.ignoresMouseEvents = true
        anchor.level = .statusBar
        anchor.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.behavior = .transient
        panel.delegate = self
        panel.contentViewController = NSHostingController(rootView: PreferencesView(menu: self))
        log("menu bar ready")
    }

    @objc func toggle() {
        if panel.isShown { panel.performClose(nil); return }
        guard let button = item.button else { return }
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main else { return }
        let frame = button.window?.convertToScreen(button.convert(button.bounds, to: nil)) ?? .zero
        let point = Self.anchorPoint(icon: frame, pointer: pointer, screen: screen.frame, barHeight: NSStatusBar.system.thickness)
        anchor.setFrameOrigin(NSPoint(x: point.x - 1, y: point.y))
        present()
    }

    static func anchorPoint(icon: NSRect, pointer: NSPoint, screen: NSRect, barHeight: CGFloat) -> NSPoint {
        if screen.contains(NSPoint(x: icon.midX, y: icon.midY)) && icon.insetBy(dx: -4, dy: -4).contains(pointer) {
            return NSPoint(x: icon.midX, y: icon.minY)
        }
        return NSPoint(x: pointer.x, y: min(pointer.y, screen.maxY - barHeight))
    }

    private func present() {
        config = Config.load()
        message = Agent.shared.hotKeyRef == nil ? "Shortcut unavailable. Record another one." : ""
        NSApp.activate(ignoringOtherApps: true)
        anchor.orderFrontRegardless()
        guard let view = anchor.contentView else { return }
        panel.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        panel.contentViewController?.view.window?.makeKey()
    }

    func popoverWillClose(_ notification: Notification) { stop(); anchor.orderOut(nil) }

    func choose() {
        stop()
        panel.performClose(nil)
        let picker = NSOpenPanel()
        picker.canChooseFiles = false
        picker.canChooseDirectories = true
        picker.canCreateDirectories = true
        picker.prompt = "Choose"
        picker.directoryURL = config.folderURL
        let result = picker.runModal()
        if !panel.isShown { present() }
        if result == .OK, let folder = picker.url { save(folder: folder) }
    }

    func save(folder: URL) {
        guard FileManager.default.isWritableFile(atPath: folder.path) else {
            message = "Choose a writable folder."
            return
        }
        var next = Config.load()
        next.folder = folder.path
        do { try next.save(); Insights.shared.count(.settings); config = next; message = "" }
        catch { message = "Couldn’t save folder." }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
    }

    func record() {
        if recording { stop(); return }
        message = ""
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.capture(event)
            return nil
        }
    }

    func capture(_ event: NSEvent) {
        if event.keyCode == 53 { stop(); return }
        guard let key = Hotkey.keys.first(where: { $0.value == Int(event.keyCode) })?.key else {
            message = "Try a letter or function key."
            return
        }
        var parts = [String]()
        for (flag, name): (NSEvent.ModifierFlags, String) in [(.control,"ctrl"),(.option,"opt"),(.shift,"shift"),(.command,"cmd")] {
            if event.modifierFlags.contains(flag) { parts.append(name) }
        }
        let shortcut = (parts + [key]).joined(separator: "+")
        guard let (code, mods) = Hotkey.parse(shortcut) else {
            message = "Include Control, Option or Command."
            return
        }
        stop()
        let agent = Agent.shared
        var next = Config.load()
        if let old = Hotkey.parse(next.hotkey), old == (code,mods), agent.hotKeyRef != nil { message = ""; return }
        // Reserve the replacement before releasing the active shortcut.
        var candidate: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x43324443, id: agent.shortcutID + 1)
        guard RegisterEventHotKey(code, mods, id, GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &candidate) == noErr,
              let candidate else { Insights.shared.count(.shortcut); message = "Shortcut unavailable. Try another."; return }
        do {
            next.hotkey = shortcut
            try next.save()
            Insights.shared.count(.settings)
            if let previous = agent.hotKeyRef { UnregisterEventHotKey(previous) }
            agent.hotKeyRef = candidate
            agent.shortcutID = id.id
            config = next
            message = ""
        } catch {
            UnregisterEventHotKey(candidate)
            message = "Couldn’t save shortcut."
        }
    }
}

private struct PreferencesView: View {
    @ObservedObject var menu: MenuBar
    @State private var details = false
    var shortcut: String {
        let symbols = ["ctrl":"⌃","opt":"⌥","shift":"⇧","cmd":"⌘"]
        return menu.config.hotkey.split(separator: "+").map { symbols[String($0)] ?? $0.uppercased() }.joined()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            if details {
                Button("‹ Back") { details = false }.buttonStyle(.link)
                InsightsView()
            } else {
            Label("Clip2Doc", systemImage: "doc.on.clipboard").font(.headline)
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Save to").foregroundStyle(.secondary)
                    Text(menu.config.folderURL.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                        .lineLimit(1).truncationMode(.middle).help(menu.config.folderURL.path)
                }
                Spacer()
                Button("Change…") { menu.choose() }
            }
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Keyboard shortcut").foregroundStyle(.secondary)
                    Text(menu.recording ? "Press shortcut…" : shortcut).font(.body.weight(.medium))
                }
                Spacer()
                Button(menu.recording ? "Cancel" : "Record") { menu.record() }
            }
            if !menu.message.isEmpty { Text(menu.message).font(.caption).foregroundStyle(.orange) }
            Button("Settings…") { menu.stop(); details = true }.buttonStyle(.link)
            Divider()
            HStack {
                Button("Open folder") {
                    let folder = menu.config.folderURL
                    do {
                        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                        if !NSWorkspace.shared.open(folder) { menu.message = "Couldn’t open folder." }
                    } catch { menu.message = "Couldn’t open folder." }
                }
                Spacer()
                Button("Quit Clip2Doc") { NSApp.terminate(nil) }
            }.buttonStyle(.link)
            }
        }.padding(18).frame(width: 324).fixedSize(horizontal: false, vertical: true)
    }
}
