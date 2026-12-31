//
//  HistoryView.swift
//  RumingTon
//
//  已完成 / 已归档的检查记录：完成时间、耗时与完成度概览。
//

import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(
        filter: #Predicate<ChecklistRun> { $0.isArchived == true },
        sort: [SortDescriptor(\ChecklistRun.completedAt, order: .reverse)]
    )
    private var runs: [ChecklistRun]

    @Query(sort: [SortDescriptor(\ChecklistTemplate.sortOrder)])
    private var templates: [ChecklistTemplate]

    @State private var path: [ChecklistRun] = []

    private var sections: [(date: Date, runs: [ChecklistRun])] {
        let grouped = Dictionary(grouping: runs) { run in
            Calendar.current.startOfDay(for: run.completedAt ?? run.createdAt)
        }
        return grouped.keys.sorted(by: >).map { date in
            (date, grouped[date] ?? [])
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if sections.isEmpty {
                    Section {
                        EmptyStateView(
                            symbol: "clock.arrow.circlepath",
                            title: "还没有历史记录",
                            message: "完成一次检查并归档后，会出现在这里。"
                        )
                        .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        statsStrip
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                        .padding(.bottom, 6)
                    }

                    ForEach(sections, id: \.date) { section in
                        Section {
                            ForEach(section.runs) { run in
                                NavigationLink(value: run) {
                                    HistoryRow(run: run, icon: icon(for: run), tint: tint(for: run))
                                }
                                .listRowInsets(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
                            }
                        } header: {
                            HStack {
                                Text(AppFormatting.day(section.date))
                                    .font(.system(size: 12, weight: .semibold))
                                    .tracking(0.2)
                                Spacer()
                                Text("\(section.runs.count) 次")
                                    .font(.system(size: 11, weight: .medium))
                                    .monospacedDigit()
                                    .foregroundStyle(.tertiary)
                            }
                            .textCase(nil)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle("历史记录")
            .navigationDestination(for: ChecklistRun.self) { run in
                RunDetailView(run: run)
            }
        }
    }

    private var statsStrip: some View {
        HStack(spacing: 0) {
            stat(value: "\(runs.count)", unit: "次", label: "检查次数")
            Rectangle().fill(AppTheme.hairline).frame(width: AppTheme.hairlineWidth, height: 30)
            stat(value: "\(runs.reduce(0) { $0 + $1.items.count })", unit: "项", label: "累计检查")
            Rectangle().fill(AppTheme.hairline).frame(width: AppTheme.hairlineWidth, height: 30)
            stat(value: averageDuration, unit: "", label: "平均耗时")
        }
        .padding(.vertical, 14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var averageDuration: String {
        let durations = runs.compactMap(\.duration)
        guard !durations.isEmpty else { return "—" }
        return AppFormatting.duration(durations.reduce(0, +) / Double(durations.count))
    }

    private func stat(value: String, unit: String, label: String) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 18, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func icon(for run: ChecklistRun) -> String {
        guard let id = run.sourceTemplateId,
              let template = templates.first(where: { $0.id == id }) else { return "checklist" }
        return template.icon
    }

    private func tint(for run: ChecklistRun) -> Color {
        guard let id = run.sourceTemplateId,
              let template = templates.first(where: { $0.id == id }) else { return AppTheme.accent }
        return Color(hex: template.themeColorHex)
    }
}

private struct HistoryRow: View {
    let run: ChecklistRun
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(run.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Text("\(run.items.count) 项")
                    Text("·")
                    if let completedAt = run.completedAt {
                        Text("完成于 \(AppFormatting.time(completedAt))")
                    }
                    if let duration = run.duration {
                        Text("·")
                        Text("耗时 \(AppFormatting.duration(duration))")
                    }
                }
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 4)

            if run.isCleared {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.cleared)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    HistoryView()
        .modelContainer(ModelContainer.preview)
}
