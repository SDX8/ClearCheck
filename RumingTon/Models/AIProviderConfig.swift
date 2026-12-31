//
//  AIProviderConfig.swift
//  RumingTon
//
//  AI 接入配置：三种 URL 接入方式 + 密钥 + 模型名。
//  全部保存在本机，不上传任何第三方服务。
//

import Foundation
import SwiftData

enum AIProviderMode: String, CaseIterable, Identifiable, Codable {
    /// 填到 /v1 这一级，自动请求 {地址}/chat/completions
    case openAICompatible
    /// 填域名，自动请求 {地址}/v1/messages
    case anthropic
    /// 填写完整请求地址，按 OpenAI 格式发送
    case customEndpoint

    var id: String { rawValue }

    var label: String {
        switch self {
        case .openAICompatible: return "OpenAI 兼容"
        case .anthropic: return "Anthropic"
        case .customEndpoint: return "自定义地址"
        }
    }

    var shortLabel: String {
        switch self {
        case .openAICompatible: return "OpenAI"
        case .anthropic: return "Anthropic"
        case .customEndpoint: return "自定义"
        }
    }

    var hint: String {
        switch self {
        case .openAICompatible:
            return "填到 /v1 这一级，例如 https://api.openai.com/v1，将请求 {地址}/chat/completions。DeepSeek、Moonshot、OpenRouter 等都兼容这种格式。"
        case .anthropic:
            return "填域名即可，例如 https://api.anthropic.com，将请求 {地址}/v1/messages。"
        case .customEndpoint:
            return "填写完整的请求地址，请求体按 OpenAI 的 messages 格式发送。"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .openAICompatible: return "https://api.openai.com/v1"
        case .anthropic: return "https://api.anthropic.com"
        case .customEndpoint: return ""
        }
    }

    var defaultModel: String {
        switch self {
        case .openAICompatible: return "gpt-4o-mini"
        case .anthropic: return "claude-3-5-haiku-latest"
        case .customEndpoint: return ""
        }
    }

    var symbol: String {
        switch self {
        case .openAICompatible: return "bolt.badge.clock"
        case .anthropic: return "asterisk"
        case .customEndpoint: return "link"
        }
    }
}

@Model
final class AIProviderConfig {
    var id: UUID
    var mode: String
    var baseURL: String
    var endpoint: String
    var apiKey: String
    var model: String
    var updatedAt: Date

    init(
        mode: AIProviderMode = .openAICompatible,
        baseURL: String = "",
        endpoint: String = "",
        apiKey: String = "",
        model: String = "",
        updatedAt: Date = Date.now
    ) {
        self.id = UUID()
        self.mode = mode.rawValue
        self.baseURL = baseURL
        self.endpoint = endpoint
        self.apiKey = apiKey
        self.model = model
        self.updatedAt = updatedAt
    }

    var modeValue: AIProviderMode {
        AIProviderMode(rawValue: mode) ?? .openAICompatible
    }

    /// 地址与模型是否已填写完整
    var isReady: Bool {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        switch modeValue {
        case .customEndpoint:
            // 本地服务可能没有鉴权，密钥可留空
            return !trimmedModel.isEmpty && !endpoint.trimmingCharacters(in: .whitespaces).isEmpty
        default:
            return !trimmedKey.isEmpty
                && !trimmedModel.isEmpty
                && !baseURL.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }
}
