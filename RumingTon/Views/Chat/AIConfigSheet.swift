//
//  AIConfigSheet.swift
//  RumingTon
//
//  AI 接入配置：三种 URL 接入方式、API Key、模型名，并支持测试连接。
//

import SwiftUI
import SwiftData

struct AIConfigSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var configs: [AIProviderConfig]

    @State private var mode: AIProviderMode = .openAICompatible
    @State private var baseURL = ""
    @State private var endpoint = ""
    @State private var apiKey = ""
    @State private var model = ""
    @State private var testState: TestState = .idle
    @State private var didLoad = false

    private enum TestState: Equatable {
        case idle
        case testing
        case ok(String)
        case failed(String)
    }

    private var currentEndpoint: AIEndpoint {
        AIEndpoint(mode: mode, baseURL: baseURL, endpoint: endpoint, apiKey: apiKey, model: model)
    }

    private var canSave: Bool {
        let modelFilled = !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        switch mode {
        case .customEndpoint:
            return modelFilled && !endpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        default:
            return modelFilled
                && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("接入方式", selection: $mode) {
                        ForEach(AIProviderMode.allCases) { mode in
                            Text(mode.shortLabel).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    MicroLabel("PROVIDER")
                } footer: {
                    Label(mode.hint, systemImage: mode.symbol)
                        .font(.caption2)
                }

                Section {
                    if mode == .customEndpoint {
                        TextField("https://example.com/v1/chat/completions", text: $endpoint)
                            .font(.system(size: 15))
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        TextField(mode.defaultBaseURL, text: $baseURL)
                            .font(.system(size: 15))
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } header: {
                    MicroLabel(mode == .customEndpoint ? "完整请求地址" : "接口地址")
                }

                Section {
                    SecureField("sk-…", text: $apiKey)
                        .font(.system(size: 15))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    MicroLabel("API KEY")
                } footer: {
                    if mode == .customEndpoint {
                        Text("本地服务如果没有鉴权，可以留空。")
                    }
                }

                Section {
                    TextField(mode.defaultModel, text: $model)
                        .font(.system(size: 15))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    MicroLabel("MODEL")
                }

                Section {
                    Button {
                        runTest()
                    } label: {
                        HStack {
                            Text("测试连接")
                                .font(.system(size: 15, weight: .medium))
                            Spacer()
                            testStatus
                        }
                    }
                    .disabled(testState == .testing || !canSave)
                } footer: {
                    Text("会发送一条很短的消息验证接口是否可用，不会产生额外费用。")
                        .font(.caption2)
                }

                Section {
                    Text("配置只保存在本机，不会上传到任何服务器。切换接入方式后，地址会自动填入该方式的默认值。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle("接入 AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .font(.system(size: 15, weight: .semibold))
                        .disabled(!canSave)
                }
            }
            .onChange(of: mode) { oldValue, newValue in
                // 只在用户没有改过地址 / 模型时，才跟着切换默认值
                if baseURL == oldValue.defaultBaseURL || baseURL.isEmpty {
                    baseURL = newValue.defaultBaseURL
                }
                if model == oldValue.defaultModel || model.isEmpty {
                    model = newValue.defaultModel
                }
                testState = .idle
            }
            .onAppear {
                guard !didLoad else { return }
                didLoad = true
                guard let config = configs.first else {
                    baseURL = mode.defaultBaseURL
                    model = mode.defaultModel
                    return
                }
                mode = config.modeValue
                baseURL = config.baseURL
                endpoint = config.endpoint
                apiKey = config.apiKey
                model = config.model
            }
        }
    }

    @ViewBuilder
    private var testStatus: some View {
        switch testState {
        case .idle:
            EmptyView()
        case .testing:
            ProgressView().controlSize(.small)
        case .ok:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.cleared)
        case .failed:
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.accent)
        }
    }

    // MARK: - 动作

    private func runTest() {
        testState = .testing
        let endpoint = currentEndpoint
        Task {
            do {
                let reply = try await AIService.send(
                    messages: [AIChatMessage(role: "user", content: "请只回复「连接成功」四个字。")],
                    systemPrompt: "你是连通性测试助手，只回复用户要求的内容。",
                    endpoint: endpoint
                )
                testState = .ok(reply)
            } catch {
                testState = .failed(error.localizedDescription)
            }
        }
    }

    private func save() {
        let config = configs.first ?? AIProviderConfig()
        if configs.isEmpty {
            context.insert(config)
        }

        config.mode = mode.rawValue
        config.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        config.endpoint = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        config.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        config.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        config.updatedAt = Date.now

        try? context.save()
        dismiss()
    }
}
