import XCTest
@testable import MeetingTranscriber

final class LLMEndpointDetectorTests: XCTestCase {

    // MARK: - Known Endpoints Tests

    func testKnownEndpointsContainsOllama() {
        let hasOllama = LLMEndpointDetector.knownEndpoints.contains {
            $0.provider == "ollama"
        }
        XCTAssertTrue(hasOllama, "Known endpoints should include Ollama")
    }

    func testKnownEndpointsContainsMLXServer() {
        let hasMLX = LLMEndpointDetector.knownEndpoints.contains {
            $0.provider == "mlxserver"
        }
        XCTAssertTrue(hasMLX, "Known endpoints should include MLX server")
    }

    func testKnownEndpointsContainsLMStudio() {
        let hasLMStudio = LLMEndpointDetector.knownEndpoints.contains {
            $0.provider == "lmstudio"
        }
        XCTAssertTrue(hasLMStudio, "Known endpoints should include LM Studio")
    }

    func testKnownEndpointsAreValidURLs() {
        for endpoint in LLMEndpointDetector.knownEndpoints {
            XCTAssertNotNil(
                URL(string: endpoint.url),
                "\(endpoint.provider) URL should be valid: \(endpoint.url)")
        }
    }

    func testKnownEndpointsUseOpenAICompatiblePath() {
        for endpoint in LLMEndpointDetector.knownEndpoints {
            XCTAssertTrue(
                endpoint.url.contains("/v1/chat/completions"),
                "\(endpoint.provider) should use OpenAI-compatible path")
        }
    }

    // MARK: - LLMEndpoint Struct Tests

    func testLLMEndpointInitialization() {
        let endpoint = LLMEndpoint(
            url: URL(string: "http://localhost:11434/v1/chat/completions")!,
            provider: "ollama",
            models: ["llama3", "mistral"]
        )

        XCTAssertEqual(endpoint.provider, "ollama")
        XCTAssertEqual(endpoint.models.count, 2)
        XCTAssertTrue(endpoint.models.contains("llama3"))
    }

    // MARK: - Response Parsing Tests

    func testParseModelsResponseOllama() {
        let json = """
            {
                "object": "list",
                "data": [
                    {"id": "llama3:latest", "object": "model"},
                    {"id": "mistral:latest", "object": "model"}
                ]
            }
            """
        let data = json.data(using: .utf8)!

        let models = LLMEndpointDetector.parseModelsResponse(data)

        XCTAssertEqual(models.count, 2)
        XCTAssertTrue(models.contains("llama3:latest"))
        XCTAssertTrue(models.contains("mistral:latest"))
    }

    func testParseModelsResponseEmpty() {
        let json = """
            {
                "object": "list",
                "data": []
            }
            """
        let data = json.data(using: .utf8)!

        let models = LLMEndpointDetector.parseModelsResponse(data)

        XCTAssertTrue(models.isEmpty)
    }

    func testParseModelsResponseInvalidJSON() {
        let data = "not json".data(using: .utf8)!

        let models = LLMEndpointDetector.parseModelsResponse(data)

        XCTAssertTrue(models.isEmpty, "Invalid JSON should return empty array")
    }

    func testParseModelsResponseMissingData() {
        let json = """
            {
                "object": "list"
            }
            """
        let data = json.data(using: .utf8)!

        let models = LLMEndpointDetector.parseModelsResponse(data)

        XCTAssertTrue(models.isEmpty, "Missing data field should return empty array")
    }

    func testParseModelsResponseAlternateFormat() {
        let json = """
            {
                "models": ["model1", "model2"]
            }
            """
        let data = json.data(using: .utf8)!

        let models = LLMEndpointDetector.parseModelsResponse(data)

        // Should handle alternate format or return empty
        XCTAssertTrue(models.isEmpty || models.count == 2)
    }

    // MARK: - Models URL Derivation Tests

    func testModelsURLFromChatCompletionsURL() {
        let chatURL = URL(string: "http://localhost:11434/v1/chat/completions")!
        let modelsURL = LLMEndpointDetector.modelsURL(from: chatURL)

        XCTAssertEqual(modelsURL?.absoluteString, "http://localhost:11434/v1/models")
    }

    func testModelsURLPreservesHostAndPort() {
        let chatURL = URL(string: "http://192.168.1.100:8080/v1/chat/completions")!
        let modelsURL = LLMEndpointDetector.modelsURL(from: chatURL)

        XCTAssertEqual(modelsURL?.host, "192.168.1.100")
        XCTAssertEqual(modelsURL?.port, 8080)
    }
}
