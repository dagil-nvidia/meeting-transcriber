import Foundation

/// A single route mapping keywords to a folder path.
struct FolderRoute: Codable, Equatable {
    /// Keywords that trigger this route (case-insensitive matching).
    let keywords: [String]
    /// The folder path to use when a keyword matches.
    let folder: String
}

/// Configuration for folder routing.
struct FolderRoutingConfig: Codable, Equatable {
    /// Ordered list of routes. First match wins.
    let routes: [FolderRoute]
    /// Fallback folder when no route matches.
    let defaultFolder: String

    enum CodingKeys: String, CodingKey {
        case routes
        case defaultFolder = "default_folder"
    }
}

/// Routes meeting output files to appropriate folders based on title keywords.
struct FolderRouter {
    let config: FolderRoutingConfig

    /// Initialize with an in-memory configuration.
    init(config: FolderRoutingConfig) {
        self.config = config
    }

    /// Initialize by loading configuration from a JSON file.
    init(configPath: URL) throws {
        let data = try Data(contentsOf: configPath)
        self.config = try JSONDecoder().decode(FolderRoutingConfig.self, from: data)
    }

    /// Match a meeting title against the routing table.
    /// - Returns: The first matching route's folder, or the default folder if no match.
    func route(title: String) -> String {
        let loweredTitle = title.lowercased()

        for route in config.routes {
            for keyword in route.keywords {
                if loweredTitle.contains(keyword.lowercased()) {
                    return route.folder
                }
            }
        }

        return config.defaultFolder
    }

    /// Resolve the full output path for a meeting file, creating the directory if needed.
    func resolve(baseDir: URL, title: String, filename: String) -> URL {
        let folder = route(title: title)
        let targetDir = baseDir.appendingPathComponent(folder)

        try? FileManager.default.createDirectory(
            at: targetDir,
            withIntermediateDirectories: true,
            attributes: nil
        )

        return targetDir.appendingPathComponent(filename)
    }
}
