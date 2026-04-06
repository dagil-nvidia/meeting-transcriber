import Foundation

/// Information about a detected LLM endpoint
public struct LLMEndpoint: Equatable {
    public let url: URL
    public let provider: String // "ollama", "mlxserver", "lmstudio", "custom"
    public let models: [String]

    public init(url: URL, provider: String, models: [String]) {
        self.url = url
        self.provider = provider
        self.models = models
    }
}

/// Detects local LLM endpoints for fallback when cloud APIs are unavailable
public enum LLMEndpointDetector {

    /// Known local LLM server endpoints
    public static let knownEndpoints: [(url: String, provider: String)] = [
        ("http://localhost:11434/v1/chat/completions", "ollama"),
        ("http://localhost:8080/v1/chat/completions", "mlxserver"),
        ("http://localhost:1234/v1/chat/completions", "lmstudio"),
    ]

    /// Detect available LLM endpoints
    public static func detect(session: URLSession = .shared) async -> [LLMEndpoint] {
        var available: [LLMEndpoint] = []

        await withTaskGroup(of: LLMEndpoint?.self) { group in
            for (urlString, provider) in knownEndpoints {
                guard let url = URL(string: urlString) else { continue }

                group.addTask {
                    await testEndpoint(url: url, provider: provider, session: session)
                }
            }

            for await endpoint in group {
                if let endpoint = endpoint {
                    available.append(endpoint)
                }
            }
        }

        return available
    }

    /// Test if an endpoint is available and get its models
    public static func testEndpoint(
        url: URL,
        provider: String = "custom",
        session: URLSession = .shared
    ) async -> LLMEndpoint? {
        guard let modelsEndpoint = modelsURL(from: url) else { return nil }

        do {
            var request = URLRequest(url: modelsEndpoint)
            request.timeoutInterval = 5.0

            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                httpResponse.statusCode == 200
            else {
                return nil
            }

            let models = parseModelsResponse(data)
            return LLMEndpoint(url: url, provider: provider, models: models)

        } catch {
            return nil
        }
    }

    /// Derive the /v1/models URL from a /v1/chat/completions URL
    public static func modelsURL(from chatURL: URL) -> URL? {
        var components = URLComponents(url: chatURL, resolvingAgainstBaseURL: false)
        components?.path = "/v1/models"
        return components?.url
    }

    /// Parse the models response from an OpenAI-compatible API
    public static func parseModelsResponse(_ data: Data) -> [String] {
        struct ModelsResponse: Decodable {
            let data: [ModelEntry]?

            struct ModelEntry: Decodable {
                let id: String
            }
        }

        do {
            let response = try JSONDecoder().decode(ModelsResponse.self, from: data)
            return response.data?.map(\.id) ?? []
        } catch {
            return []
        }
    }
}
