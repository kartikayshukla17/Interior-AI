import Foundation

class ClaudeService {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Extract Furniture Items

    func extractFurnitureItems(imageURL: URL) async throws -> [FurnitureItem] {
        let url = URL(string: "\(Constants.Claude.baseURL)/messages")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("", forHTTPHeaderField: "x-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": Constants.Claude.model,
            "max_tokens": Constants.Claude.maxTokens,
            "system": systemPrompt,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "image",
                            "source": [
                                "type": "url",
                                "url": imageURL.absoluteString
                            ]
                        ],
                        [
                            "type": "text",
                            "text": userPrompt
                        ]
                    ]
                ]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try validate(response: response, data: data)

        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
        let text = claudeResponse.content.first?.text ?? ""
        return try parseItems(from: text)
    }

    // MARK: - Private

    private let systemPrompt = """
    You are an interior design item detector. Given a photo of a room, identify every distinct furniture and decor item visible. Return ONLY a valid JSON array with no explanation, no markdown, no prose.
    """

    private let userPrompt = """
    Identify all furniture and decor items in this interior design image.
    Return a JSON array where each element has exactly these fields:
    - "label": descriptive item name including style adjectives (e.g. "mid-century modern sofa", "brass arc floor lamp", "geometric area rug")
    - "x": horizontal center position as float 0.0 (left) to 1.0 (right)
    - "y": vertical center position as float 0.0 (top) to 1.0 (bottom)
    - "width": approximate width as fraction of image width (0.0–1.0)
    - "height": approximate height as fraction of image height (0.0–1.0)
    Aim for 5–12 items. Be specific with style adjectives — this improves product search quality.
    Return ONLY the JSON array. No other text.
    """

    private func parseItems(from text: String) throws -> [FurnitureItem] {
        let jsonText = extractJSONArray(from: text)
        guard let data = jsonText.data(using: .utf8) else {
            throw AppError.parseError("Claude response could not be encoded")
        }

        let rawItems = try JSONDecoder().decode([ClaudeItemRaw].self, from: data)
        return rawItems.map { raw in
            FurnitureItem(
                label: raw.label,
                normalizedX: max(0, min(1, raw.x)),
                normalizedY: max(0, min(1, raw.y)),
                normalizedWidth: max(0.01, min(1, raw.width ?? 0.1)),
                normalizedHeight: max(0.01, min(1, raw.height ?? 0.1))
            )
        }
    }

    /// Extracts the first JSON array `[...]` substring from a string.
    func extractJSONArray(from text: String) -> String {
        if let range = text.range(of: #"\[[\s\S]*\]"#, options: .regularExpression) {
            return String(text[range])
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AppError.networkError }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AppError.apiError("Claude: \(http.statusCode) — \(message)")
        }
    }
}

// MARK: - Response Decodables

private struct ClaudeResponse: Decodable {
    let content: [ClaudeContent]
    struct ClaudeContent: Decodable {
        let type: String
        let text: String?
    }
}

private struct ClaudeItemRaw: Decodable {
    let label: String
    let x: Double
    let y: Double
    let width: Double?
    let height: Double?
}
