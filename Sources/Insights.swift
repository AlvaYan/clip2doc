import SwiftUI
import AppKit

// Only fixed counter names ever reach preferences. No document data or installation ID.
final class Insights: ObservableObject {
    static let shared = Insights()
    enum Counter: String, CaseIterable {
        case saved, fallback, settings, clipboard, write, shortcut
        var diagnostic: Bool { [.clipboard, .write, .shortcut].contains(self) }
    }
    let defaults: UserDefaults
    @Published var usage: Bool { didSet { change("usage", usage, false) } }
    @Published var diagnostics: Bool { didSet { change("diagnostics", diagnostics, true) } }
    @Published var daily: Bool { didSet {
        defaults.set(daily, forKey: "daily")
        if daily { scheduled() }
    }}
    @Published var status = ""
    @Published var checking = false
    @Published var counters: [String:Int]
    private var timer: Timer?
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    init(_ store: UserDefaults = .standard) {
        defaults = store
        store.register(defaults: ["usage": true, "diagnostics": true, "daily": true])
        usage = store.bool(forKey: "usage")
        diagnostics = store.bool(forKey: "diagnostics")
        daily = store.bool(forKey: "daily")
        counters = store.dictionary(forKey: "counts") as? [String:Int] ?? [:]
    }
    private func change(_ key: String, _ enabled: Bool, _ diagnostic: Bool) {
        defaults.set(enabled, forKey: key)
        if !enabled {
            if !diagnostic { counters = counters.filter { Counter(rawValue: $0.key)?.diagnostic == true } }
            for kind in Counter.allCases where kind.diagnostic == diagnostic { counters[kind.rawValue] = nil }
            defaults.set(counters, forKey: "counts")
        }
    }
    func count(_ kind: Counter) {
        guard kind.diagnostic ? diagnostics : usage else { return }
        counters[kind.rawValue, default: 0] += 1
        defaults.set(counters, forKey: "counts")
    }
    func saved(source: Source, output: String, fallback: Bool, milliseconds: Int) {
        guard usage, ["rtf", "rtfd", "docx"].contains(output) else { return }
        counters["input." + source.rawValue, default: 0] += 1
        counters["output." + output, default: 0] += 1
        counters["elapsedMS", default: 0] += max(0, milliseconds)
        if fallback { counters["fallback", default: 0] += 1 }
        count(.saved)
    }
    var platform: String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        #if arch(arm64)
        let cpu = "arm64"
        #else
        let cpu = "x86_64"
        #endif
        return "macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion) · \(cpu)"
    }
    func total(_ kind: Counter) -> Int { counters[kind.rawValue] ?? 0 }
    func start() {
        scheduled()
        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.scheduled() }
    }
    private func scheduled() {
        guard daily, Date().timeIntervalSince1970 - defaults.double(forKey: "checked") >= 86400 else { return }
        checkUpdates(manual: false)
    }
    struct Release: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
    }
    static func latest(_ releases: [Release]) -> String? {
        releases.filter { !$0.draft && !$0.prerelease }.map {
            $0.tag_name.hasPrefix("v") ? String($0.tag_name.dropFirst()) : $0.tag_name
        }.filter { $0.range(of: #"^[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil }
         .max { $0.compare($1, options: .numeric) == .orderedAscending }
    }
    func checkUpdates(manual: Bool) {
        guard !checking else { return }
        checking = true
        status = "Checking GitHub…"
        defaults.set(Date().timeIntervalSince1970, forKey: "checked")
        Task { @MainActor in
            defer { checking = false }
            do {
                let url = URL(string: "https://api.github.com/repos/AlvaYan/clip2doc/releases?per_page=100")!
                var request = URLRequest(url: url, timeoutInterval: 15)
                request.setValue("Clip2Doc", forHTTPHeaderField: "User-Agent")
                let session = URLSession(configuration: .ephemeral)
                defer { session.finishTasksAndInvalidate() }
                let (data,response) = try await session.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let releases = try JSONDecoder().decode([Release].self, from: data)
                guard let newest = Self.latest(releases), version.compare(newest, options: .numeric) == .orderedAscending else {
                    status = "No newer stable release."
                    return
                }
                status = "Version \(newest) available"
                if daily && !manual && defaults.string(forKey: "announced") != newest {
                    Notifier.shared.post(title: "Clip2Doc \(newest) available", body: "Open Updates in the clipboard menu to download.")
                    defaults.set(newest, forKey: "announced")
                }
            } catch { status = "Check failed. Try again later." }
        }
    }
}

struct InsightsView: View {
    @ObservedObject var model = Insights.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Clip2Doc \(model.version)").font(.headline)
            Text(model.platform).font(.caption).foregroundStyle(.secondary)
            Toggle("Check GitHub daily for updates", isOn: $model.daily)
            HStack {
                Button("Check now") { model.checkUpdates(manual: true) }.disabled(model.checking)
                Link("Releases ↗", destination: URL(string: "https://github.com/AlvaYan/clip2doc/releases")!)
            }
            if !model.status.isEmpty { Text(model.status).font(.caption) }
            Divider()
            Text("On this Mac only").font(.headline)
            Toggle("Count usage", isOn: $model.usage)
            if model.usage {
                Text("Saves \(model.total(.saved)) · AI fallbacks \(model.total(.fallback)) · Settings \(model.total(.settings))").font(.caption)
            }
            if model.usage && model.total(.saved) > 0 {
                Text("Average save: \((model.counters["elapsedMS"] ?? 0) / model.total(.saved)) ms").font(.caption)
            }
            Toggle("Count errors", isOn: $model.diagnostics)
            if model.diagnostics {
                Text("Clipboard \(model.total(.clipboard)) · Save \(model.total(.write)) · Shortcut \(model.total(.shortcut))").font(.caption)
            }
            Text("Counts stay local. Turning off a counter erases its history.").font(.caption).foregroundStyle(.secondary)
            Divider()
            Link("Give feedback on GitHub ↗", destination: URL(string: "https://github.com/AlvaYan/clip2doc/issues/new")!)
            Text("Issues are public. Omit private information.").font(.caption)
        }
    }
}
