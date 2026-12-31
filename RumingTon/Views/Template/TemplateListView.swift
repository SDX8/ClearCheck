//
//  TemplateListView.swift
//  RumingTon
//
//  模板管理：列出所有场景模板，可新建、编辑、左滑删除。
//

import SwiftUI
import SwiftData

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\ChecklistTemplate.sortOrder)])
    private var templates: [ChecklistTemplate]

    @State private var store = ChecklistStore()
    @State private var path: [ChecklistTemplate] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if templates.isEmpty {
                    Section {
                        EmptyStateView(
                            symbol: "square.grid.2x2",
                            title: "还没有模板",
                            message: "点右上角新建一个场景，把每次出发要带的东西固定下来。"
                        )
                        .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        ForEach(templates) { template in
                            NavigationLink(value: template) {
                                TemplateListRow(template: template)
                            }
                            .listRowInsets(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
                        }
                        .onDelete { offsets in
                            deleteTemplates(at: offsets)
                        }
                    } footer: {
                        Text("左滑可以删除模板。删除后，已经发起的检查记录不受影响。")
                            .font(.caption2)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
            .navigationTitle("场景模板")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let template = store.addTemplate(context: context)
                        path.append(template)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .accessibilityLabel("新建模板")
                }
            }
            .navigationDestination(for: ChecklistTemplate.self) { template in
                TemplateEditorView(template: template) { deleted in
                    path.removeAll { $0.id == deleted.id }
                }
            }
        }
    }

    private func deleteTemplates(at offsets: IndexSet) {
        for index in offsets {
            store.deleteTemplate(templates[index], context: context)
        }
    }
}

private struct TemplateListRow: View {
    let template: ChecklistTemplate

    private var tint: Color { Color(hex: template.themeColorHex) }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: template.icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(template.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("\(template.items.count) 项 · \(template.criticalCount) 项必检")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    TemplateListView()
        .modelContainer(ModelContainer.preview)
}
