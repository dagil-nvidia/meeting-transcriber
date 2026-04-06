import Foundation

/// Configurable filename template for meeting output files
public struct FilenameTemplate {

    /// The template string with placeholders
    public let template: String

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    /// Characters that are invalid in filenames across major operating systems
    private static let invalidFilenameCharacters = CharacterSet(charactersIn: "/\\:*?\"<>|")

    /// Create a filename template
    /// - Parameter template: Template string with placeholders: {date}, {series}, {title}, {speakers}, {duration}
    public init(_ template: String = "{date} {series} {title}") {
        self.template = template
    }

    /// Render the template with actual values
    public func render(
        date: Date,
        series: String?,
        title: String,
        speakerCount: Int,
        durationMinutes: Int
    ) -> String {
        var result = template

        result = result.replacingOccurrences(
            of: "{date}",
            with: Self.dateFormatter.string(from: date)
        )
        result = result.replacingOccurrences(
            of: "{series}",
            with: series ?? ""
        )
        result = result.replacingOccurrences(
            of: "{title}",
            with: Self.sanitizeForFilesystem(title)
        )
        result = result.replacingOccurrences(
            of: "{speakers}",
            with: String(speakerCount)
        )
        result = result.replacingOccurrences(
            of: "{duration}",
            with: String(durationMinutes)
        )

        // Collapse multiple spaces and trim
        result = result.components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return result
    }

    /// Remove filesystem-invalid characters from a string
    public static func sanitizeForFilesystem(_ name: String) -> String {
        let sanitized = name.components(separatedBy: invalidFilenameCharacters).joined()
        return sanitized.trimmingCharacters(in: .whitespaces)
    }
}
