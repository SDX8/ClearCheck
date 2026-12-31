//
//  ScheduleListView.swift
//  RumingTon
//
//  定时检查计划列表：决定「什么时候打开应用会自动弹出哪一份清单」。
//

import SwiftUI
import SwiftData

struct ScheduleListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\ChecklistSchedule.createdAt, order: .reverse)])
    private var schedules: [ChecklistSchedule]
    @Query(sort: [SortDescriptor(\ChecklistTemplate.sortOrder)])
    private var templates: [ChecklistTemplate]

    @State private var editingSchedule: ChecklistSchedule?
    @State private var showNewSheet = false

    var body: some View {
        NavigationStack {
            List {
                if schedules.isEmpty {
                    Section {
                        EmptyStateView(
                            symbol: "alarm",
                            title: "还没有定时计划",
                            message: "给常用清单设一个时间范围，打开应用时会自动弹出它。"
                        )
                        .listRowBackground(Color.clear)
                    } footer: {
                        Text("例如：每天 07:00 – 09:00 自动打开「日常通勤」，出门前就不会漏带东西。")
                            .font(.caption2)
                    }
                } else {
                    Section {
                        ForEach(schedules) { schedule in
                            ScheduleRow(
                                schedule: schedule,
                                templateName: templateName(for: schedule)
                            ) {
                                editingSchedule = schedule
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets where schedules.indices.contains(index) {
                                context.delete(schedules[index])
                            }
                            try? context.save()
                        }
                    } footer: {
                        Text("打开应用时若正处于某个计划的时间范围内，会自动弹出该清单；范围之外照常进入首页。")
                            .font(.caption2)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle("定时检查")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .accessibilityLabel("新建定时计划")
                }
            }
            .sheet(isPresented: $showNewSheet) {
                ScheduleEditorSheet(schedule: nil)
            }
            .sheet(item: $editingSchedule) { schedule in
                ScheduleEditorSheet(schedule: schedule)
            }
        }
    }

    private func templateName(for schedule: ChecklistSchedule) -> String {
        templates.first { $0.id == schedule.templateId }?.title ?? "模板已删除"
    }
}

private struct ScheduleRow: View {
    let schedule: ChecklistSchedule
    let templateName: String
    var onEdit: () -> Void

    @Environment(\.modelContext) private var context

    private var tint: Color {
        schedule.isEnabled ? AppTheme.accent : Color.secondary
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onEdit) {
                HStack(spacing: 12) {
                    Image(systemName: "alarm")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 40, height: 40)
                        .background(
                            tint.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        Text(schedule.title.isEmpty ? "未命名计划" : schedule.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(schedule.isEnabled ? Color.primary : Color.secondary)
                            .lineLimit(1)
                        Text("\(schedule.scheduleDescription) · \(templateName)")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle("", isOn: Binding(
                get: { schedule.isEnabled },
                set: { newValue in
                    withAnimation(.spring(duration: 0.25)) {
                        schedule.isEnabled = newValue
                    }
                    try? context.save()
                }
            ))
            .labelsHidden()
            .tint(AppTheme.accent)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    ScheduleListView()
        .modelContainer(ModelContainer.preview)
}
