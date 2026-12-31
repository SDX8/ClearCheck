//
//  TemplateEditorView.swift
//  RumingTon
//
//  模板编辑页：改名称、图标与主题色；增删改检查项；拖拽排序与必检开关。
//

import SwiftUI
import SwiftData

struct TemplateEditorView: View {
    @Bindable var template: ChecklistTemplate

    /// 删除模板后由外部把导航栈中的对应项移除
    var onDeleted: ((ChecklistTemplate) -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.editMode) private var editMode

    @State private var store = ChecklistStore()
    @State private var showDeleteConfirm = false

    private var tint: Color { Color(hex: template.themeColorHex) }
    private var sortedItems: [TemplateItem] { template.sortedItems }
    private var isEditing: Bool { editMode?.wrappedValue.isEditing == true }

    var body: some View {
        List {
            infoSection
            itemsSection
            deleteSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppTheme.paper)
        .navigationTitle(template.title.isEmpty ? "新场景" : template.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "完成" : "编辑") {
                    withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                        editMode?.wrappedValue = isEditing ? .inactive : .active
                    }
                }
                .font(.system(size: 15, weight: .semibold))
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("删除模板", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("删除「\(template.title)」？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除模板", role: .destructive) {
                store.deleteTemplate(template, context: context)
                onDeleted?(template)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("模板会被永久删除，已经发起过的检查记录不受影响。")
        }
    }

    // MARK: - 基本信息

    private var infoSection: some View {
        Section {
            TextField("模板名称", text: $template.title)
                .font(.system(size: 17, weight: .semibold))
                .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                MicroLabel("图标")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(TemplateIconCatalog.symbols, id: \.self) { symbol in
                            Button {
                                withAnimation(.spring(duration: 0.25, bounce: 0.2)) {
                                    template.icon = symbol
                                }
                            } label: {
                                Image(systemName: symbol)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(template.icon == symbol ? tint : Color.secondary)
                                    .frame(width: 38, height: 38)
                                    .background(
                                        template.icon == symbol ? tint.opacity(0.15) : Color.clear,
                                        in: Circle()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                }
            }
            .padding(.vertical, 6)

            VStack(alignment: .leading, spacing: 10) {
                MicroLabel("主题色")
                HStack(spacing: 12) {
                    ForEach(AppTheme.templateColorHexes, id: \.self) { hex in
                        Button {
                            withAnimation(.spring(duration: 0.25)) {
                                template.themeColorHex = hex
                            }
                        } label: {
                            ZStack {
                                Circle().fill(Color(hex: hex))
                                if template.themeColorHex == hex {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                            }
                            .frame(width: 28, height: 28)
                            .overlay(
                                Circle().strokeBorder(
                                    template.themeColorHex == hex ? Color.primary.opacity(0.5) : Color.clear,
                                    lineWidth: 1.5
                                )
                            )
                            .padding(2)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.vertical, 6)
        } header: {
            MicroLabel("SCENARIO")
        }
        .textCase(nil)
    }

    // MARK: - 检查项

    private var itemsSection: some View {
        Section {
            ForEach(sortedItems) { item in
                TemplateItemEditorRow(item: item)
            }
            .onMove { source, destination in
                var items = sortedItems
                items.move(fromOffsets: source, toOffset: destination)
                for (index, item) in items.enumerated() {
                    item.sortOrder = index
                }
                try? context.save()
            }
            .onDelete { offsets in
                let items = sortedItems
                for index in offsets where items.indices.contains(index) {
                    context.delete(items[index])
                }
                try? context.save()
            }

            Button {
                store.addItem(to: template, context: context)
            } label: {
                Label("添加检查项", systemImage: "plus")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(tint)
            }
            .padding(.vertical, 2)
        } header: {
            HStack {
                MicroLabel("CHECK ITEMS")
                Spacer()
                Text("\(template.items.count) 项 · \(template.criticalCount) 必检")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
            }
        } footer: {
            Text("点右上角「编辑」后可以拖动排序；左滑可删除某一项。")
                .font(.caption2)
        }
        .textCase(nil)
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label("删除这个模板", systemImage: "trash")
                    .font(.system(size: 15))
            }
        }
    }
}

// MARK: - 检查项编辑行

private struct TemplateItemEditorRow: View {
    @Bindable var item: TemplateItem

    private var category: ChecklistCategory {
        ChecklistCategory.named(item.category)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("检查项名称", text: $item.title)
                .font(.system(size: 15, weight: .medium))

            TextField("备注（可选）", text: $item.note)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Menu {
                    Picker("分类", selection: $item.category) {
                        ForEach(ChecklistCategory.allCases) { category in
                            Label(category.rawValue, systemImage: category.symbol)
                                .tag(category.rawValue)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: category.symbol)
                            .font(.system(size: 9, weight: .semibold))
                        Text(category.rawValue)
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.surface, in: Capsule())
                }

                Spacer()

                Button {
                    withAnimation(.spring(duration: 0.25, bounce: 0.2)) {
                        item.isCritical.toggle()
                    }
                } label: {
                    Text("必检")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.3)
                        .foregroundStyle(item.isCritical ? Color.white : Color.secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            item.isCritical ? AppTheme.accent : AppTheme.surface,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
