import AppKit

let sample = try String(contentsOfFile: "demo/example.md", encoding: .utf8)
let board = NSPasteboard.withUniqueName()
defer { board.releaseGlobally() }
board.setString(sample, forType: .string)
let (answer, source) = readClipboard(board)!
check(source == .markdown, "Markdown clipboard")
board.clearContents()
board.setString("<h1>Example</h1><pre>answer = 42</pre>", forType: .html)
board.setData(Data("{\\rtf1 flattened}".utf8), forType: .rtf)
check(readClipboard(board)?.0.string.contains("answer = 42") == true, "HTML over flattened RTF")
let doc = clean(answer, Config(), plain: false, keepAttachments: true, semantic: true)
let range = NSRange(location: 0, length: doc.length)
let data = doc.rtf(from: range, documentAttributes: [:])!
try data.write(to: URL(fileURLWithPath: "build/test-output/example.rtf"))
let restored = try NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
print(restored.string)
func check(_ condition: Bool, _ name: String) {
    print(name, condition)
    if !condition { exit(1) }
}
func attr(_ key: NSAttributedString.Key, _ word: String) -> Any? {
    restored.attribute(key, at: (restored.string as NSString).range(of: word).location, effectiveRange: nil)
}
check(attr(.link, "scikit") != nil, "link")
check((attr(.paragraphStyle, "Ridge") as? NSParagraphStyle)?.textBlocks.isEmpty == false, "table")
check((attr(.font, "Choosing") as? NSFont)?.pointSize ?? 0 > 16, "heading")
check(restored.string.contains("    errors") && attr(.backgroundColor, "errors") != nil, "code")
check(markdownHTML("ordinary text") == nil, "plain")
let web = structuredHTML("<h2>Demo</h2><img alt='Chart' src='https://example.org/chart.png'><pre>if a &lt; b:</pre>")!
check(web.string.contains("Chart") && web.string.contains("if a < b:"), "web")
let png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
check(structuredHTML("<p>Photo</p><img src='data:image/png;base64,\(png)'>")?.containsAttachments == true, "image")
let photo = clean(structuredHTML("<p>Photo</p><img src='data:image/png;base64,\(png)'>")!, Config(), plain: false, keepAttachments: true)
let package = photo.rtfdFileWrapper(from: NSRange(location: 0, length: photo.length), documentAttributes: [:])!
let url = URL(fileURLWithPath: "build/test-output/\(UUID()).rtfd")
try package.write(to: url, options: [], originalContentsURL: nil)
defer { try? FileManager.default.removeItem(at: url) }
let reopened = try NSAttributedString(url: url, options: [.documentType: NSAttributedString.DocumentType.rtfd], documentAttributes: nil)
check(reopened.containsAttachments && (package.fileWrappers?.count ?? 0) > 1, "RTFD round trip")

let preview = NSImage(size: NSSize(width: 540, height: 480))
preview.lockFocus()
NSColor.white.setFill()
NSRect(x: 0, y: 0, width: 540, height: 480).fill()
restored.draw(in: NSRect(x: 36, y: 12, width: 468, height: 440))
preview.unlockFocus()
let bitmap = NSBitmapImageRep(data: preview.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/test-output/preview.png"))
func spacing(_ word: String) -> NSParagraphStyle {
    attr(.paragraphStyle, word) as! NSParagraphStyle
}
check(spacing("Start with").paragraphSpacing > 5 && spacing("Measure").paragraphSpacingBefore >= 10, "prose and heading gaps")
check(spacing("def mae").paragraphSpacing == 0 && spacing("return errors").paragraphSpacing > 5, "code block spacing")

let screenFrame = NSRect(x: -1200, y: 0, width: 1200, height: 800)
let pointer = NSPoint(x: -402, y: 789)
let icon = NSRect(x: -410, y: 776, width: 24, height: 24)
check(MenuBar.anchorPoint(icon: icon, pointer: pointer, screen: screenFrame, barHeight: 24) == NSPoint(x: -398, y: 776), "visible icon center")
check(MenuBar.anchorPoint(icon: icon.offsetBy(dx: -10000, dy: 0), pointer: pointer, screen: screenFrame, barHeight: 24) == NSPoint(x: -402, y: 776), "hidden icon click")

let suite = "clip2doc.tests." + UUID().uuidString
let prefs = UserDefaults(suiteName: suite)!
defer { prefs.removePersistentDomain(forName: suite) }
let stats = Insights(prefs)
check(stats.usage && stats.diagnostics && stats.daily, "new preferences default on")
stats.usage = false
stats.diagnostics = false
stats.daily = false
let restoredPrefs = Insights(prefs)
check(!restoredPrefs.usage && !restoredPrefs.diagnostics && !restoredPrefs.daily, "respect explicit opt-outs")
stats.saved(source: .html, output: "rtf", fallback: false, milliseconds: 120)
check(stats.counters.isEmpty, "disabled counters stay empty")
stats.usage = true
stats.saved(source: .html, output: "rtf", fallback: false, milliseconds: 120)
check(stats.counters["input.HTML"] == 1 && stats.counters["output.rtf"] == 1 && stats.counters["elapsedMS"] == 120, "format and timing totals")
stats.count(.write)
check(stats.total(.saved) == 1 && stats.total(.write) == 0, "independent controls")
stats.diagnostics = true
stats.count(.clipboard)
stats.usage = false
check(Insights(prefs).counters == ["clipboard": 1], "disabling usage clears only its counts")
stats.diagnostics = false
check(Insights(prefs).counters.isEmpty, "disabling diagnostics clears counts")
check(Insights.latest([.init(tag_name: "v1.10.0", draft: false, prerelease: false),
                       .init(tag_name: "v1.9.0", draft: false, prerelease: false),
                       .init(tag_name: "v2.0.0", draft: false, prerelease: true),
                       .init(tag_name: "v3.0.0", draft: true, prerelease: false)]) == "1.10.0", "stable release ordering")
