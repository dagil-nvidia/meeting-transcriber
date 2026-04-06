import Foundation

/// Types of meetings with specialized protocol generation
public enum MeetingType: String, CaseIterable, Codable {
    case general
    case standup
    case oneOnOne
    case decision
    case interview

    /// Human-readable label for the meeting type
    public var label: String {
        switch self {
        case .general: return "General"
        case .standup: return "Standup"
        case .oneOnOne: return "1:1"
        case .decision: return "Decision"
        case .interview: return "Interview"
        }
    }

    /// Additional instructions to append to the base prompt for this meeting type
    public var promptModifier: String {
        switch self {
        case .general:
            return """
            Format as a standard meeting protocol with sections for Attendees, Agenda, \
            Discussion, Decisions, and Action Items. Use a general, balanced tone.
            """

        case .standup:
            return """
            Format as a standup meeting summary. Focus on status updates, blockers, \
            and planned work. Group by person with brief bullets. Highlight any \
            blockers or dependencies prominently.
            """

        case .oneOnOne:
            return """
            Format as a private 1:1 meeting note. Be concise and focus on personal \
            topics, career discussions, and feedback. Use a more informal tone. \
            Clearly separate discussion topics from action items.
            """

        case .decision:
            return """
            Format emphasizing decisions made. Start with a Decision Summary section \
            listing all decisions clearly. Include context, alternatives considered, \
            and rationale for each decision. Track decision owners and deadlines.
            """

        case .interview:
            return """
            Format as an interview debrief. Focus on candidate responses, interviewer \
            observations, and evaluation criteria. Do NOT include any identifying \
            candidate information in the output. Structure by interview topic or \
            competency area.
            """
        }
    }
}

/// Protocol template management
public struct ProtocolTemplates {

    /// Built-in templates for each meeting type
    public static let builtInTemplates: [MeetingType: String] = [
        .general: """
        # {title}

        **Date:** {date}
        **Attendees:** {attendees}

        ## Agenda

        {agenda}

        ## Discussion

        {discussion}

        ## Decisions

        {decisions}

        ## Action Items

        {action_items}
        """,

        .standup: """
        # Standup - {date}

        ## Updates

        {updates_by_person}

        ## Blockers

        {blockers}

        ## Notes

        {notes}
        """,

        .oneOnOne: """
        # 1:1 - {date}

        ## Topics Discussed

        {topics}

        ## Feedback

        {feedback}

        ## Action Items

        {action_items}

        ## Notes for Next Time

        {next_time}
        """,

        .decision: """
        # Decision Meeting - {title}

        **Date:** {date}

        ## Decision Summary

        {decision_summary}

        ## Context

        {context}

        ## Alternatives Considered

        {alternatives}

        ## Final Decisions

        {decisions_detailed}

        ## Action Items

        {action_items}
        """,

        .interview: """
        # Interview Debrief - {date}

        **Position:** {position}
        **Interviewers:** {interviewers}

        ## Competency Assessment

        {competencies}

        ## Key Observations

        {observations}

        ## Recommendation

        {recommendation}

        ## Notes

        {notes}
        """,
    ]

    /// Load custom templates from a directory
    public static func loadCustomTemplates(from directory: URL) -> [String: String] {
        var templates: [String: String] = [:]

        guard FileManager.default.fileExists(atPath: directory.path) else {
            return templates
        }

        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            )

            for fileURL in contents where fileURL.pathExtension == "md" {
                let name = fileURL.deletingPathExtension().lastPathComponent
                if let content = try? String(contentsOf: fileURL, encoding: .utf8) {
                    templates[name] = content
                }
            }
        } catch {
            return templates
        }

        return templates
    }

    /// Generate a prompt for a specific meeting type
    public static func promptForType(_ type: MeetingType, basePrompt: String) -> String {
        return basePrompt + "\n\n" + type.promptModifier
    }
}
