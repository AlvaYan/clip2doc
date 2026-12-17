import AppKit

let args = Array(CommandLine.arguments.dropFirst())
switch args.first ?? (Bundle.main.bundleIdentifier == bundleID ? "agent" : "help") {
case "agent":
    if NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains(where: { $0.processIdentifier != getpid() }) {
        log("another instance is running; exiting"); exit(0)
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.delegate = Agent.shared
    app.run()

case "save":
    Task { @MainActor in
        do {
            let r = try await saveClipboard()
            print(r.url.path)
            FileHandle.standardError.write("source: \(r.source.rawValue), named by: \(r.namedBy)\n".data(using: .utf8)!)
            exit(0)
        } catch {
            FileHandle.standardError.write("clip2doc: \(error)\n".data(using: .utf8)!)
            exit(1)
        }
    }
    RunLoop.main.run()

case "config":
    var cfg = Config.load()
    if args.count >= 4 && args[1] == "set" {
        let key = args[2], value = args[3...].joined(separator: " ")
        do {
            let oldHotkey = cfg.hotkey
            try cfg.set(key, value)
            try cfg.save()
            if key == "folder" { try? FileManager.default.createDirectory(at: cfg.folderURL, withIntermediateDirectories: true) }
            if cfg.hotkey != oldHotkey { restartAgent() }
            print("\(key) = \(cfg.dict[key]!)")
            if key == "format" && cfg.format == "docx" {
                print("note: macOS's DOCX writer drops tables and hyperlinks; rtf keeps them.")
            }
        } catch {
            FileHandle.standardError.write("clip2doc: \(error)\n".data(using: .utf8)!); exit(1)
        }
    } else if args.count == 1 {
        print("config file: \(Config.url.path)")
        for k in ["folder", "format", "hotkey", "naming", "datePrefix", "font", "fontSize"] { print("  \(k): \(cfg.dict[k]!)") }
    } else { usage(); exit(1) }

default:
    usage()
}
