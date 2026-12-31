//
//  AddRunItemSheet.swift
//  RumingTon
//
//  在本次检查中临时加一项，可选择是否同时写回原模板。
//

import SwiftUI
import SwiftData

struct AddRunItemSheet: View {
    /// 没有关联模板时不显示「同时保存到模板」
    let canSaveToTemplate: Bool
    var onSave: (_ title: String, _ category: ChecklistCategory, _ isCritical: Bool, _ note: String, _ saveToTemplate: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var category: ChecklistCategory = .other
    @State private var isCritical = false
    @State private var note = ""
    @State private var saveToTemplate = false

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("检查项名称", text: $title)
                        .font(.system(size: 15))
                } header: {
                    MicroLabel("新增检查项")
                }

                Section("分类") {
                    Picker("分类", selection: $category) {
                        ForEach(ChecklistCategory.allCases) { category in
                            Label(category.rawValue, systemImage: category.symbol).tag(category)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Toggle(isOn: $isCritical) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("设为必检项")
                                .font(.system(size: 15))
                            Text("必检项全部确认后，本次检查才算 Cleared。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AppTheme.accent)
                }

                Section("备注（可选）") {
                    TextField("例如：放在背包侧袋", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                        .font(.system(size: 15))
                }

                if canSaveToTemplate {
                    Section {
                        Toggle(isOn: $saveToTemplate) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("同时保存到原模板")
                                    .font(.system(size: 15))
                                Text("下次从该模板发起检查时会自动带上这一项。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(AppTheme.accent)
                    } footer: {
                        Text("不勾选时，这一项只存在于本次检查中。")
                            .font(.caption2)
                    }
                }
            }
            .navigationTitle("加一项")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        onSave(
                            title.trimmingCharacters(in: .whitespacesAndNewlines),
                            category,
                            isCritical,
                            note,
                            saveToTemplate
                        )
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .disabled(!isValid)
                }
            }
        }
    }
}
