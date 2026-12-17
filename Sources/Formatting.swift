import AppKit

func escapeHTML(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
}

// Recognize common Copy Answer output conservatively. Never interpret raw text as HTML.
func markdownHTML(_ text: String) -> String? {
    guard text.range(of: #"(?m)^(#{1,6} |```|\|? *:?-{3,}:? *\|)|!?\[[^\]]+\]\(https?://"#, options: .regularExpression) != nil else { return nil }
    let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
    func inline(_ line: String) -> String {
        escapeHTML(line)
            .replacingOccurrences(of: #"!\[([^\]]*)\]\((https?://[^ )]+)\)"#, with: #"<img alt="$1" src="$2">"#, options: .regularExpression)
            .replacingOccurrences(of: #"\[([^\]]+)\]\((https?://[^ )]+)\)"#, with: #"<a href="$2">$1</a>"#, options: .regularExpression)
            .replacingOccurrences(of: #"\*\*([^*]+)\*\*"#, with: "<strong>$1</strong>", options: .regularExpression)
            .replacingOccurrences(of: #"`([^`]+)`"#, with: "<code>$1</code>", options: .regularExpression)
    }
    func cells(_ line: String) -> [String] {
        var s = line.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("|") { s.removeFirst() }
        if s.hasSuffix("|") { s.removeLast() }
        return s.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    }
    var out = "", i = 0
    while i < lines.count {
        let line = lines[i]
        i += 1
        if line.hasPrefix("```") {
            let start = i
            while i < lines.count && !lines[i].hasPrefix("```") { i += 1 }
            guard i < lines.count else { return nil }
            out += "<pre>" + escapeHTML(lines[start..<i].joined(separator: "\n")) + "</pre>"
            i += 1
        } else if line.contains("|"), i < lines.count, lines[i].contains("|"),
                  cells(lines[i]).allSatisfy({ $0.range(of: #"^:?-{3,}:?$"#, options: .regularExpression) != nil }) {
            out += "<table><tr>" + cells(line).map { "<th>" + inline($0) + "</th>" }.joined() + "</tr>"
            i += 1
            while i < lines.count && lines[i].contains("|") {
                out += "<tr>" + cells(lines[i]).map { "<td>" + inline($0) + "</td>" }.joined() + "</tr>"
                i += 1
            }
            out += "</table>"
        } else {
            let n = line.prefix { $0 == "#" }.count
            if (1...6).contains(n), line.dropFirst(n).first == " " {
                out += "<h\(n)>" + inline(String(line.dropFirst(n+1))) + "</h\(n)>"
            } else if !line.isEmpty {
                out += "<p>" + inline(line) + "</p>"
            }
        }
    }
    return out
}

// Rebuild semantic HTML without the browser's theme, controls or resource loads.
func structuredHTML(_ html: String) -> NSAttributedString? {
    guard let tree = try? XMLDocument(xmlString: html, options: [.documentTidyHTML, .nodeLoadExternalEntitiesNever]),
          let root = tree.rootElement() else { return nil }
    let tags = Set("p div section article br hr h1 h2 h3 h4 h5 h6 ul ol li strong b em i u del blockquote pre code table thead tbody tr th td".split(separator: " ").map(String.init))
    func render(_ node: XMLNode) -> String {
        guard let e = node as? XMLElement else { return node.kind == .text ? escapeHTML(node.stringValue ?? "") : "" }
        let tag = e.name?.lowercased() ?? ""
        if ["head","style","script","button","svg","iframe"].contains(tag) { return "" }
        func attr(_ key: String) -> String { e.attribute(forName: key)?.stringValue ?? "" }
        let body = (e.children ?? []).map(render).joined()
        if tag == "a" || tag == "img" {
            let image = tag == "img"
            let src = attr(image ? "src" : "href")
            let label = image ? "[Image: " + escapeHTML(attr("alt").isEmpty ? "source" : attr("alt")) + "]" : body
            if image && ["data:image/png;base64,", "data:image/jpeg;base64,"].contains(where: src.hasPrefix) {
                return "<img src=\"\(escapeHTML(src))\">"
            }
            guard let scheme = URL(string: src)?.scheme?.lowercased(), ["http","https","mailto"].contains(scheme) else { return label }
            return "<a href=\"\(escapeHTML(src))\">\(label)</a>"
        }
        guard tags.contains(tag) else { return body }
        if tag == "br" || tag == "hr" { return "<\(tag)>" }
        var attrs = ""
        if tag == "td" || tag == "th" {
            for key in ["colspan","rowspan"] {
                if let n = Int(attr(key)), (1...100).contains(n) { attrs += " \(key)=\"\(n)\"" }
            }
        }
        return "<\(tag)\(attrs)>\(body)</\(tag)>"
    }
    let style = "<meta charset=utf-8><style>body{font:12pt Helvetica}h1{font-size:23pt}h2{font-size:18pt}h3,h4,h5,h6{font-size:15pt}pre,code{font:12pt Menlo}</style>"
    guard let a = try? NSAttributedString(data: Data((style + render(root)).utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil), a.length > 0 else { return nil }
    return a
}

// Set spacing on individual paragraphs so adjacent code lines stay together.
func spaceParagraphs(_ text: NSMutableAttributedString, body: CGFloat) {
    let s = text.string as NSString
    var start = 0
    while start < s.length {
        let range = s.paragraphRange(for: NSRange(location: start, length: 0))
        defer { start = NSMaxRange(range) }
        let style = (text.attribute(.paragraphStyle, at: start, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
        guard style.textBlocks.isEmpty else { continue }
        func code(_ i: Int) -> Bool {
            guard i >= 0 && i < s.length, let font = text.attribute(.font, at: i, effectiveRange: nil) as? NSFont else { return false }
            return font.familyName == "Menlo" || font.isFixedPitch
        }
        let font = text.attribute(.font, at: start, effectiveRange: nil) as? NSFont
        let heading = (font?.pointSize ?? body) > body * 1.15
        let end = NSMaxRange(range)
        let blank = s.substring(with: range).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        style.paragraphSpacingBefore = heading && start > 0 ? body : 0
        style.paragraphSpacing = body * (heading ? 0.4 : 0.6)
        if !style.textLists.isEmpty { style.paragraphSpacing = 2 }
        if blank || (code(start) && code(end)) || (end < s.length && s.character(at: end) == 10) {
            style.paragraphSpacing = 0
        }
        text.addAttribute(.paragraphStyle, value: style, range: range)
    }
}
