import Combine
import SwiftUI
import UniformTypeIdentifiers

extension Notification.Name {
    static let autoWatchStart = Notification.Name("autoWatchStart")
    static let showSpeakerNaming = Notification.Name("showSpeakerNaming")
}

@main
struct MeetingTranscriberApp: App {
    @State private var appState = AppState(notifier: NotificationManager.shared)
    @State private var iconAnimationFrame = 0
    private let iconTimer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    init() {
        AppPaths.migrateIfNeeded()
        NotificationManager.shared.setUp()
        DualSourceRecorder.cleanupTempFiles()
        if Self.shouldAutoWatch() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                NotificationCenter.default.post(name: .autoWatchStart, object: nil)
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                status: appState.currentStatus,
                isWatching: appState.isWatching,
                pipelineQueue: appState.pipelineQueue,
                updateChecker: appState.updateChecker,
                onStartStop: appState.toggleWatching,
                onRecordApp: activateMainWindow,
                onStopManualRecording: appState.watchLoop?.isManualRecording == true ? {
                    appState.stopManualRecording()
                } : nil,
                onOpenLastProtocol: openLastProtocol,
                onOpenProtocol: { url in NSWorkspace.shared.open(url) },
                onOpenProtocolsFolder: openProtocolsFolder,
                onOpenSettings: activateMainWindow,
                onNameSpeakers: activateMainWindow,
                onProcessFiles: processAudioFiles,
                onDismissJob: { id in appState.pipelineQueue.removeJob(id: id) },
                onQuit: quit
            )
        } label: {
            Label {
                Text(appState.currentStateLabel)
            } icon: {
                Image(nsImage: MenuBarIcon.image(
                    badge: appState.currentBadge,
                    animationFrame: iconAnimationFrame
                ))
            }
            .onReceive(iconTimer) { _ in
                iconAnimationFrame = (iconAnimationFrame + 1) % MenuBarIcon.frameCount
            }
            .onReceive(NotificationCenter.default.publisher(for: .autoWatchStart)) { _ in
                if !appState.isWatching {
                    appState.toggleWatching()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .showSpeakerNaming)) { _ in
                activateMainWindow()
            }
            .task {
                switch appState.settings.transcriptionEngine {
                case .whisperKit:
                    appState.whisperKit.modelVariant = appState.settings.whisperKitModel
                    appState.whisperKit.language = appState.settings.whisperLanguageOrNil
                    await appState.whisperKit.loadModel()

                case .parakeet:
                    await appState.parakeetEngine.loadModel()

                case .qwen3:
                    if #available(macOS 15, *) {
                        appState.qwen3Engine.language = appState.settings.qwen3LanguageOrNil
                        await appState.qwen3Engine.loadModel()
                    }
                }
            }
            .task {
                appState.updateChecker.startPeriodicChecks(settings: appState.settings)
            }
        }

        // Main window with sidebar navigation
        WindowGroup {
            ContentView(appState: appState)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 900, height: 600)
    }

    // MARK: - UI Actions

    private func activateMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
    }

    private func processAudioFiles() {
        let panel = NSOpenPanel()
        panel.title = "Select Audio or Video Files"
        var types: [UTType] = [
            .wav, .mp3, .aiff, .mpeg4Audio,
            .mpeg4Movie, .quickTimeMovie,
        ] + [UTType("public.flac")].compactMap(\.self)
        if FFmpegHelper.isAvailable {
            types += FFmpegHelper.ffmpegOnlyTypes
        }
        panel.allowedContentTypes = types
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return }
        appState.enqueueFiles(panel.urls)
    }

    private func openLastProtocol() {
        if let job = appState.pipelineQueue.completedJobs.last,
           let path = job.protocolPath ?? job.transcriptPath {
            NSWorkspace.shared.open(path)
        }
    }

    private func openProtocolsFolder() {
        let protocols = appState.settings.effectiveOutputDir
        let accessing = protocols.startAccessingSecurityScopedResource()
        defer { if accessing { protocols.stopAccessingSecurityScopedResource() } }
        try? FileManager.default.createDirectory(at: protocols, withIntermediateDirectories: true)
        NSWorkspace.shared.open(protocols)
    }

    private func quit() {
        appState.watchLoop?.stop()
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Pure Helpers (testable without @main)

    /// Whether auto-watch should be enabled based on CLI flags or user settings.
    static func shouldAutoWatch(
        commandLineArgs: [String] = CommandLine.arguments,
        autoWatchSetting: Bool = UserDefaults.standard.bool(forKey: "autoWatch")
    ) -> Bool {
        commandLineArgs.contains("--auto-watch") || autoWatchSetting
    }

    /// Returns the protocol path from the last completed job, if any.
    static func lastCompletedProtocolPath(completedJobs: [PipelineJob]) -> URL? {
        completedJobs.last?.protocolPath
    }
}
