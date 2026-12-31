//
//  ScheduleEditorSheet.swift
//  RumingTon
//
//  新建 / 编辑定时计划：选一份清单，设定「每天」或「某天」的时间范围。
//

import SwiftUI
import SwiftData

struct ScheduleEditorSheet: View {
    let schedule: ChecklistSchedule?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\ChecklistTemplate.sortOrder)])
    private var templates: [ChecklistTemplate]

    @State private var title: String
    @State private var templateId: UUID?
    @State private var repeatMode: ScheduleRepeatMode
    @State private var specificDate: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var isEnabled: Bool
    @State private var didSeedDefaults = false

    init(schedule: ChecklistSchedule?) {
        self.schedule = schedule
        _title = State(initialValue: schedule?.title ?? "")
        _templateId = State(initialValue: schedule?.templateId)
        _repeatMode = State(initialValue: schedule?.repeatModeValue ?? .daily)
        _specificDate = State(initialValue: schedule?.specificDate ?? Date.now)
        _startTime = State(initialValue: Self.date(fromMinute: schedule?.startMinute ?? 7 * 60))
        _endTime = State(initialValue: Self.date(fromMinute: schedule?.endMinute ?? 9 * 60))
        _isEnabled = State(initialValue: schedule?.isEnabled ?? true)
    }

    private var selectedTemplate: ChecklistTemplate? {
        guard let templateId else { return templates.first }
        return templates.first { $0.id == templateId }
    }

    private var canSave: Bool {
        selectedTemplate != nil
    }

    /// 底部实时预览
    private var previewText: String {
        let day = repeatMode == .daily ? "每天" : AppFormatting.day(specificDate)
        let name = selectedTemplate?.title ?? "未选择清单"
        return "\(day) \(Self.minuteText(from: startTime)) – \(Self.minuteText(from: endTime))，打开应用时自动弹出「\(name)」。"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("计划名称，例如：工作日通勤", text: $title)
                        .font(.system(size: 15))
                } header: {
                    MicroLabel("名称")
                }

                Section {
                    Picker("检查清单", selection: templateBinding) {
                        ForEach(templates) { template in
                            Text(template.title).tag(Optional(template.id))
                        }
                    }
                } header: {
                    MicroLabel("CHECKLIST")
                } footer: {
                    if templates.isEmpty {
                        Text("还没有模板，请先到「模板」页创建一个。")
                    }
                }

                Section {
                    Picker("重复", selection: $repeatMode) {
                        ForEach(ScheduleRepeatMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if repeatMode == .once {
                        DatePicker("日期", selection: $specificDate, displayedComponents: .date)
                            .font(.system(size: 15))
                    }
                } header: {
                    MicroLabel("生效日期")
                }

                Section {
                    DatePicker("开始", selection: $startTime, displayedComponents: .hourAndMinute)
                        .font(.system(size: 15))
                    DatePicker("结束", selection: $endTime, displayedComponents: .hourAndMinute)
                        .font(.system(size: 15))
                } header: {
                    MicroLabel("时间范围")
                } footer: {
                    Text("结束时间早于开始时间时，按跨零点处理（例如 22:00 – 02:00）。")
                }

                Section {
                    Toggle("启用这条计划", isOn: $isEnabled)
                        .font(.system(size: 15))
                        .tint(AppTheme.accent)
                } footer: {
                    Text(previewText)
                        .font(.caption2)
                        .monospacedDigit()
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle(schedule == nil ? "新建计划" : "编辑计划")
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
            .onAppear {
                guard !didSeedDefaults else { return }
                didSeedDefaults = true
                if templateId == nil {
                    templateId = templates.first?.id
                }
            }
        }
    }

    private var templateBinding: Binding<UUID?> {
        Binding(
            get: { templateId ?? templates.first?.id },
            set: { templateId = $0 }
        )
    }

    // MARK: - 时间换算

    private static func date(fromMinute minute: Int) -> Date {
        Calendar.current.date(
            bySettingHour: minute / 60,
            minute: minute % 60,
            second: 0,
            of: .now
        ) ?? .now
    }

    private static func minute(from date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    private static func minuteText(from date: Date) -> String {
        ChecklistSchedule.minuteText(minute(from: date))
    }

    // MARK: - 保存

    private func save() {
        guard let template = selectedTemplate else { return }

        let start = Self.minute(from: startTime)
        let end = Self.minute(from: endTime)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        if let schedule {
            schedule.title = trimmedTitle
            schedule.templateId = template.id
            schedule.repeatMode = repeatMode.rawValue
            schedule.specificDate = repeatMode == .once ? specificDate : nil
            schedule.startMinute = start
            schedule.endMinute = end
            schedule.isEnabled = isEnabled
        } else {
            context.insert(
                ChecklistSchedule(
                    title: trimmedTitle,
                    templateId: template.id,
                    repeatMode: repeatMode,
                    specificDate: repeatMode == .once ? specificDate : nil,
                    startMinute: start,
                    endMinute: end,
                    isEnabled: isEnabled
                )
            )
        }

        try? context.save()
        dismiss()
    }
}
