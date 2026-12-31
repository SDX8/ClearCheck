//
//  ChatBubble.swift
//  RumingTon
//
//  对话气泡与「正在输入」指示器。
//

import SwiftUI

struct ChatBubble: View {
    let message: ChatMessage

    private var isUser: Bool { message.isUser }

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            if isUser {
                Spacer(minLength: 48)
            }

            Text(message.content)
                .font(.system(size: 15))
                .lineSpacing(3)
                .foregroundStyle(isUser ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    isUser ? AppTheme.accent : AppTheme.surface,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .fixedSize(horizontal: false, vertical: true)

            if !isUser {
                Spacer(minLength: 48)
            }
        }
        .accessibilityLabel(isUser ? "我" : "AI 助手")
        .accessibilityValue(message.content)
    }
}

/// 等待模型回复时的三点动画
struct TypingIndicator: View {
    @State private var phase = 0

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.secondary.opacity(0.55))
                    .frame(width: 6, height: 6)
                    .opacity(phase == index ? 1 : 0.3)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(
            AppTheme.surface,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .task {
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.22)) {
                    phase = (phase + 1) % 3
                }
                try? await Task.sleep(for: .milliseconds(260))
            }
        }
    }
}
