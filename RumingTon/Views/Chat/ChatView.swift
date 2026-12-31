//
//  ChatView.swift
//  RumingTon
//
//  AI 对话界面：顶部选择预设角色，中间对话，底部输入。
//  未接入模型时引导到接入设置。
//

import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\ChatMessage.createdAt)])
    private var messages: [ChatMessage]
    @Query private var configs: [AIProviderConfig]

    @State private var input = ""
    @State private var isSending = false
    @State private var errorMessage: String?
    @State private var showConfig = false
    @State private var showClearConfirm = false
    @State private var selectedTemplateID = PromptTemplateLibrary.default.id
    @State private var didGreet = false

    private var config: AIProviderConfig? { configs.first }
    private var isReady: Bool { config?.isReady ?? false }
    private var selectedTemplate: PromptTemplate {
        PromptTemplateLibrary.template(id: selectedTemplateID)
    }
    private var canSend: Bool {
        !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if isReady {
                    personaBar
                    Rectangle().fill(AppTheme.hairline).frame(height: AppTheme.hairlineWidth)
                    conversation
                    inputBar
                } else {
                    notConfiguredState
                }
            }
            .background(AppTheme.paper)
            .navigationTitle("AI 助手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showClearConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .disabled(messages.isEmpty)
                    .accessibilityLabel("清空对话")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showConfig = true
                    } label: {
                        Image(systemName: isReady ? "slider.horizontal.3" : "gearshape")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .accessibilityLabel("AI 接入设置")
                }
            }
            .sheet(isPresented: $showConfig) {
                AIConfigSheet()
            }
            .confirmationDialog("清空这段对话？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空对话", role: .destructive) {
                    clearConversation()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("对话记录只保存在本机，清空后无法恢复。")
            }
            .onAppear {
                greetIfNeeded()
            }
        }
    }

    // MARK: - 角色选择

    private var personaBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PromptTemplateLibrary.all) { template in
                    let isSelected = template.id == selectedTemplateID
                    Button {
                        select(template)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: template.symbol)
                                .font(.system(size: 11, weight: .semibold))
                            Text(template.title)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            isSelected ? AppTheme.accent : AppTheme.surface,
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
        }
    }

    // MARK: - 对话区

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        ChatBubble(message: message)
                            .id(message.id)
                    }
                    if isSending {
                        HStack {
                            TypingIndicator()
                            Spacer(minLength: 48)
                        }
                        .id("typing")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .scrollIndicators(.hidden)
            .onAppear {
                scrollToBottom(proxy)
            }
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy)
            }
            .onChange(of: isSending) { _, _ in
                scrollToBottom(proxy)
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        let anchor: AnyHashable = isSending
            ? AnyHashable("typing")
            : (messages.last.map { AnyHashable($0.id) } ?? AnyHashable("typing"))
        withAnimation(.spring(duration: 0.35, bounce: 0)) {
            proxy.scrollTo(anchor, anchor: .bottom)
        }
    }

    // MARK: - 输入区

    private var inputBar: some View {
        VStack(spacing: 8) {
            if let errorMessage {
                errorBanner(errorMessage)
            }

            HStack(alignment: .bottom, spacing: 10) {
                TextField("输入消息", text: $input, axis: .vertical)
                    .lineLimit(1...5)
                    .font(.system(size: 15))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        AppTheme.surface,
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                    .onSubmit {
                        send()
                    }

                Button {
                    send()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(
                            canSend ? AppTheme.accent : Color.secondary.opacity(0.3),
                            in: Circle()
                        )
                }
                .disabled(!canSend)
                .accessibilityLabel("发送")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            AppTheme.paper
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppTheme.hairline)
                        .frame(height: AppTheme.hairlineWidth)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
            Text(message)
                .font(.caption)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                errorMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(AppTheme.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - 未接入

    private var notConfiguredState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .strokeBorder(
                        Color.primary.opacity(0.15),
                        style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                    )
                    .frame(width: 88, height: 88)
                Image(systemName: "sparkles")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(AppTheme.accent)
            }

            Text("还没有接入 AI")
                .font(.system(size: 19, weight: .semibold))
            Text("填入接口地址与 API Key 就可以开始对话。\n支持 OpenAI 兼容、Anthropic 与自定义地址三种方式。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)

            Button {
                showConfig = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text("接入 AI")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(AppTheme.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 行为

    private func greetIfNeeded() {
        guard !didGreet else { return }
        didGreet = true
        guard isReady, messages.isEmpty else { return }
        context.insert(ChatMessage(role: "assistant", content: selectedTemplate.openingLine))
        try? context.save()
    }

    private func select(_ template: PromptTemplate) {
        selectedTemplateID = template.id
        guard messages.isEmpty else { return }
        context.insert(ChatMessage(role: "assistant", content: template.openingLine))
        try? context.save()
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending, let config, config.isReady else { return }

        // 先取历史，再插入新消息，避免把当前这条重复算进上下文
        var history = messages.map { AIChatMessage(role: $0.role, content: $0.content) }
        history.append(AIChatMessage(role: "user", content: text))

        input = ""
        errorMessage = nil
        isSending = true

        context.insert(ChatMessage(role: "user", content: text))
        try? context.save()

        let template = selectedTemplate
        let endpoint = AIEndpoint(config)

        Task {
            do {
                let reply = try await AIService.send(
                    messages: history,
                    systemPrompt: template.systemPrompt,
                    endpoint: endpoint
                )
                context.insert(ChatMessage(role: "assistant", content: reply))
                try? context.save()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSending = false
        }
    }

    private func clearConversation() {
        for message in messages {
            context.delete(message)
        }
        try? context.save()
        errorMessage = nil
    }
}

#Preview {
    NavigationStack {
        ChatView()
    }
    .modelContainer(ModelContainer.preview)
}
