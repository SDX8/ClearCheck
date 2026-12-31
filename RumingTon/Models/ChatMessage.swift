//
//  ChatMessage.swift
//  RumingTon
//
//  对话消息。本地保存，重新打开应用后对话仍在。
//

import Foundation
import SwiftData

@Model
final class ChatMessage {
    var id: UUID
    /// "user" 或 "assistant"
    var role: String
    var content: String
    var createdAt: Date

    init(role: String, content: String, createdAt: Date = Date.now) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }

    var isUser: Bool { role == "user" }
}
