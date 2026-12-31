//
//  TemplateLaunchSheet.swift
//  RumingTon
//
//  点击模板后的确认页：预览将要复制的检查项，并确认本次检查的名称。
//

import SwiftUI
import SwiftData

struct TemplateLaunchSheet: View {
    let template: ChecklistTemplate
    var onStart: (ChecklistRun) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var title: String
    @State private var store = ChecklistStore()

    init(template: ChecklistTemplate, onStart: @escaping (ChecklistRun) -> Void) {
        self.template = template
        self.onStart = onStart
        _title = State(initialValue: template.title)
    }

    private var tint: Color { Color(hex: template.themeColorHex) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    nameField
                    preview
                }
                .padding(.horizontal, AppTheme.gutter)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(AppTheme.paper)
            .scrollIndicators(.hidden)
            .navigationTitle("发起检查")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                startButton
            }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: template.icon)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 56, height: 56)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(template.title)
                    .font(.system(size: 19, weight: .semibold))
                Text("\(template.items.count) 项 · \(template.criticalCount) 项必检")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("本次检查名称")
            TextField("例如：12 月 31 日出差", text: $title)
                .font(.system(size: 15))
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                MicroLabel("将复制的检查项")
                Spacer()
                Text("勾选只影响这一次")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            VStack(alignment: .leading, spacing: 18) {
                ForEach(template.categoryCounts, id: \.category) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: group.category.symbol)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text(group.category.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text("\(group.count)")
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                        }

                        ForEach(
                            template.sortedItems.filter { $0.category == group.category.rawValue }
                        ) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 1)
                                    .frame(width: 12, height: 12)
                                Text(item.title)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.primary)
                                if item.isCritical {
                                    Text("必检")
                                        .font(.system(size: 9, weight: .bold))
                                        .tracking(0.4)
                                        .foregroundStyle(AppTheme.accent)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(AppTheme.accent.opacity(0.12), in: Capsule())
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var startButton: some View {
        Button {
            let run = store.makeRun(from: template, title: title, context: context)
            dismiss()
            onStart(run)
        } label: {
            HStack(spacing: 8) {
                Text("开始检查")
                    .font(.system(size: 16, weight: .semibold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, AppTheme.gutter)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(AppTheme.paper)
    }
}

private struct TemplateLaunchSheetPreview: View {
    @Query private var templates: [ChecklistTemplate]

    var body: some View {
        if let template = templates.first {
            TemplateLaunchSheet(template: template) { _ in }
        }
    }
}

#Preview {
    TemplateLaunchSheetPreview()
        .modelContainer(ModelContainer.preview)
}
