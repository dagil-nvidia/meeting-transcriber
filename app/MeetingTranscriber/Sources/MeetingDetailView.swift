import SwiftUI

struct MeetingDetailView: View {
    let item: MeetingHistoryItem

    @State private var protocolContent: String = ""
    @State private var isLoading = true
    @State private var loadError: Error?

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading protocol...")
            } else if let error = loadError {
                ContentUnavailableView(
                    "Error Loading File",
                    systemImage: "exclamationmark.triangle",
                    description: Text(error.localizedDescription)
                )
            } else {
                ScrollView {
                    Text(protocolContent)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(DesignSystem.Spacing.lg)
                }
            }
        }
        .navigationTitle(item.title)
        .task {
            await loadContent()
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    NSWorkspace.shared.open(item.protocolPath)
                } label: {
                    Label("Open in Editor", systemImage: "square.and.pencil")
                }
                .help("Open in default editor")

                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([item.protocolPath])
                } label: {
                    Label("Show in Finder", systemImage: "folder")
                }
                .help("Reveal in Finder")

                if item.hasTranscript {
                    Button {
                        let transcriptPath = item.protocolPath
                            .deletingPathExtension()
                            .appendingPathExtension("txt")
                        NSWorkspace.shared.open(transcriptPath)
                    } label: {
                        Label("View Transcript", systemImage: "doc.plaintext")
                    }
                    .help("Open raw transcript")
                }
            }
        }
    }

    private func loadContent() async {
        isLoading = true
        loadError = nil

        let path = item.protocolPath
        do {
            let content = try await Task.detached {
                try String(contentsOf: path, encoding: .utf8)
            }.value
            protocolContent = content
        } catch {
            loadError = error
        }

        isLoading = false
    }
}
