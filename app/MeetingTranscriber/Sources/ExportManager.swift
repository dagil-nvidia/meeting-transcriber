import Foundation

/// Supported export formats for meeting protocols.
enum ExportFormat: String, CaseIterable {
    case markdown
    case plainText
    case json
    case html
}

/// Handles export of meeting protocols to multiple formats.
enum ExportManager {
    /// Strip markdown syntax to produce plain text.
    static func toPlainText(_ markdown: String) -> String {
        var text = markdown

        // Remove headers (# ## ### etc.)
        text = text.replacingOccurrences(
            of: "#{1,6}\\s*",
            with: "",
            options: .regularExpression
        )

        // Remove bold (**text** or __text__)
        text = text.replacingOccurrences(
            of: "\\*\\*([^*]+)\\*\\*",
            with: "$1",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: "__([^_]+)__",
            with: "$1",
            options: .regularExpression
        )

        // Remove italic (*text* or _text_)
        text = text.replacingOccurrences(
            of: "\\*([^*]+)\\*",
            with: "$1",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: "(?<![a-zA-Z])_([^_]+)_(?![a-zA-Z])",
            with: "$1",
            options: .regularExpression
        )

        // Remove links [text](url) -> text
        text = text.replacingOccurrences(
            of: "\\[([^\\]]+)\\]\\([^)]+\\)",
            with: "$1",
            options: .regularExpression
        )

        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Convert markdown to basic HTML.
    static func toHTML(_ markdown: String, title: String) -> String {
        var html = "<html><head><title>\(escapeHTML(title))</title>"
        html += "<style>body{font-family:system-ui;max-width:800px;margin:40px auto;padding:0 20px;}</style>"
        html += "</head><body>"

        for line in markdown.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("### ") {
                html += "<h3>\(escapeHTML(String(trimmed.dropFirst(4))))</h3>"
            } else if trimmed.hasPrefix("## ") {
                html += "<h2>\(escapeHTML(String(trimmed.dropFirst(3))))</h2>"
            } else if trimmed.hasPrefix("# ") {
                html += "<h1>\(escapeHTML(String(trimmed.dropFirst(2))))</h1>"
            } else if trimmed.hasPrefix("- ") {
                html += "<li>\(escapeHTML(String(trimmed.dropFirst(2))))</li>"
            } else if trimmed.isEmpty {
                html += "<br>"
            } else {
                html += "<p>\(escapeHTML(trimmed))</p>"
            }
        }

        html += "</body></html>"
        return html
    }

    /// Escape HTML special characters.
    private static func escapeHTML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// Export a protocol in the specified format.
    static func export(_ markdown: String, title: String, format: ExportFormat) -> String {
        switch format {
        case .markdown:
            return markdown

        case .plainText:
            return toPlainText(markdown)

        case .json:
            let dict: [String: Any] = ["title": title, "content": markdown]
            if let data = try? JSONSerialization.data(withJSONObject: dict, options: .prettyPrinted),
               let json = String(data: data, encoding: .utf8)
            {
                return json
            }
            return "{}"

        case .html:
            return toHTML(markdown, title: title)
        }
    }
}
