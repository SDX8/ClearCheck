//
//  AIService.swift
//  RumingTon
//
//  与自建 / 第三方大模型接口通信。支持三种接入方式：
//  1) OpenAI 兼容（Base URL，自动拼 /chat/completions）
//  2) Anthropic（Base URL，自动拼 /v1/messages）
//  3) 自定义完整地址（请求体按 OpenAI 格式）
//

import Foundation

struct AIChatMessage {
    let role: String
    let content: String
}

/// 一次请求所需的全部连接信息
struct AIEndpoint {
    var mode: AIProviderMode
    var baseURL: String
    var endpoint: String
    var apiKey: String
    var model: String
}

extension AIEndpoint {
    init(_ config: AIProviderConfig) {
        self.init(
            mode: config.modeValue,
            baseURL: config.baseURL,
            endpoint: config.endpoint,
            apiKey: config.apiKey,
            model: config.model
        )
    }
}

enum AIError: LocalizedError {
    case notConfigured
    case invalidURL
    case http(status: Int, message: String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "还没有接入 AI，请先填写接口地址与 API Key。"
        case .invalidURL:
            return "接口地址格式不正确，请检查后重试。"
        case .http(let status, let message):
            return message.isEmpty
                ? "请求失败（HTTP \(status)）"
                : "请求失败（HTTP \(status)）：\(message)"
        case .emptyResponse:
            return "接口没有返回内容，请检查模型名称是否正确。"
        }
    }
}

enum AIService {
    /// 发送一轮对话，返回模型回复的纯文本
    static func send(
        messages: [AIChatMessage],
        systemPrompt: String,
        endpoint: AIEndpoint
    ) async throws -> String {
        let request = try buildRequest(messages: messages, systemPrompt: systemPrompt, endpoint: endpoint)
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw AIError.emptyResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw AIError.http(status: http.statusCode, message: errorMessage(from: data))
        }

        guard let text = extractText(from: data), !text.isEmpty else {
            throw AIError.emptyResponse
        }
        return text
    }

    // MARK: - 请求构造

    private static func buildRequest(
        messages: [AIChatMessage],
        systemPrompt: String,
        endpoint: AIEndpoint
    ) throws -> URLRequest {
        switch endpoint.mode {
        case .anthropic:
            return try anthropicRequest(messages: messages, systemPrompt: systemPrompt, endpoint: endpoint)
        case .openAICompatible, .customEndpoint:
            return try openAIRequest(messages: messages, systemPrompt: systemPrompt, endpoint: endpoint)
        }
    }

    private static func openAIRequest(
        messages: [AIChatMessage],
        systemPrompt: String,
        endpoint: AIEndpoint
    ) throws -> URLRequest {
        let url: URL?
        if endpoint.mode == .customEndpoint {
            url = URL(string: endpoint.endpoint.trimmingCharacters(in: .whitespacesAndNewlines))
        } else {
            url = openAICompletionsURL(from: endpoint.baseURL)
        }
        guard let url else { throw AIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !endpoint.apiKey.isEmpty {
            request.setValue("Bearer \(endpoint.apiKey)", forHTTPHeaderField: "Authorization")
        }

        var payload: [[String: String]] = []
        if !systemPrompt.isEmpty {
            payload.append(["role": "system", "content": systemPrompt])
        }
        payload.append(contentsOf: messages.map { ["role": $0.role, "content": $0.content] })

        let body: [String: Any] = [
            "model": endpoint.model,
            "messages": payload,
            "stream": false,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private static func anthropicRequest(
        messages: [AIChatMessage],
        systemPrompt: String,
        endpoint: AIEndpoint
    ) throws -> URLRequest {
        guard let url = anthropicMessagesURL(from: endpoint.baseURL) else {
            throw AIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(endpoint.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        var body: [String: Any] = [
            "model": endpoint.model,
            "max_tokens": 1024,
            "messages": anthropicMessages(messages).map { ["role": $0.role, "content": $0.content] },
        ]
        if !systemPrompt.isEmpty {
            body["system"] = systemPrompt
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    /// Anthropic 要求首条消息必须是 user，去掉开场的 assistant 消息
    private static func anthropicMessages(_ messages: [AIChatMessage]) -> [AIChatMessage] {
        var trimmed = messages
        while trimmed.first?.role == "assistant" {
            trimmed.removeFirst()
        }
        return trimmed
    }

    // MARK: - 地址拼接

    static func openAICompletionsURL(from base: String) -> URL? {
        var trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasSuffix("/chat/completions") { return URL(string: trimmed) }
        return URL(string: trimmed + "/chat/completions")
    }

    static func anthropicMessagesURL(from base: String) -> URL? {
        var trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasSuffix("/v1/messages") { return URL(string: trimmed) }
        if trimmed.hasSuffix("/v1") { return URL(string: trimmed + "/messages") }
        return URL(string: trimmed + "/v1/messages")
    }

    // MARK: - 响应解析

    /// 兼容 OpenAI、Anthropic 以及各类网关的返回结构
    static func extractText(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let dict = object as? [String: Any]
        else { return nil }

        if let choices = dict["choices"] as? [[String: Any]], let first = choices.first {
            if let message = first["message"] as? [String: Any] {
                if let content = message["content"] as? String, !content.isEmpty {
                    return content
                }
                if let parts = message["content"] as? [[String: Any]] {
                    let joined = parts.compactMap { $0["text"] as? String }.joined()
                    if !joined.isEmpty { return joined }
                }
            }
            if let text = first["text"] as? String, !text.isEmpty {
                return text
            }
        }

        if let content = dict["content"] as? [[String: Any]] {
            let joined = content.compactMap { $0["text"] as? String }.joined()
            if !joined.isEmpty { return joined }
        }

        for key in ["output_text", "text", "answer", "response"] {
            if let value = dict[key] as? String, !value.isEmpty {
                return value
            }
        }
        return nil
    }

    private static func errorMessage(from data: Data) -> String {
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let dict = object as? [String: Any]
        else { return String(data: data.prefix(200), encoding: .utf8) ?? "" }

        if let error = dict["error"] as? [String: Any] {
            if let message = error["message"] as? String { return message }
            if let message = error["msg"] as? String { return message }
        }
        if let message = dict["message"] as? String { return message }
        if let message = dict["msg"] as? String { return message }
        return String(data: data.prefix(200), encoding: .utf8) ?? ""
    }
}
