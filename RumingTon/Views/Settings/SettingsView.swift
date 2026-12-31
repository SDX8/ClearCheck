//
//  SettingsView.swift
//  RumingTon
//
//  设置入口：定时检查、历史记录，以及版本信息。
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var schedules: [ChecklistSchedule]
    @Query private var aiConfigs: [AIProviderConfig]
    @State private var showAIConfig = false
    @Query(filter: #Predicate<ChecklistRun> { $0.isArchived == true })
    private var archivedRuns: [ChecklistRun]

    private var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
        switch (short, build) {
        case let (version?, build?):
            return "\(version) (\(build))"
        case let (version?, nil):
            return version
        default:
            return "1.0"
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        ScheduleListView()
                    } label: {
                        row(
                            symbol: "alarm",
                            tint: AppTheme.accent,
                            title: "定时检查",
                            detail: schedules.isEmpty ? "未设置" : "\(schedules.count) 条计划"
                        )
                    }

                    NavigationLink {
                        HistoryView()
                    } label: {
                        row(
                            symbol: "clock.arrow.circlepath",
                            tint: AppTheme.cleared,
                            title: "历史记录",
                            detail: archivedRuns.isEmpty ? "暂无记录" : "\(archivedRuns.count) 次检查"
                        )
                    }

                    Button {
                        showAIConfig = true
                    } label: {
                        row(
                            symbol: "sparkles",
                            tint: AppTheme.accent,
                            title: "AI 接入",
                            detail: (aiConfigs.first?.isReady ?? false) ? "已接入" : "未接入"
                        )
                    }
                    .buttonStyle(.plain)
                } footer: {
                    Text("在计划的时间范围内打开应用，会自动弹出对应的检查清单；范围之外照常进入首页。")
                        .font(.caption2)
                }

                Section {
                    LabeledContent("版本", value: appVersion)
                        .font(.system(size: 15))
                } header: {
                    MicroLabel("ABOUT")
                } footer: {
                    Text("起飞前检查单 — 出发前逐项确认，必检项没做完就不算可以出发。")
                        .font(.caption2)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle("设置")
            .sheet(isPresented: $showAIConfig) {
                AIConfigSheet()
            }
        }
    }

    private func row(symbol: String, tint: Color, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    SettingsView()
        .modelContainer(ModelContainer.preview)
}
