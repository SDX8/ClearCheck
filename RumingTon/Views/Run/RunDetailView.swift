//
//  RunDetailView.swift
//  RumingTon
//
//  检查执行页：固定状态栏 + 按分类分组的列表 + 底部操作栏。
//

import SwiftUI
import SwiftData

struct RunDetailView: View {
    let run: ChecklistRun

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var templates: [ChecklistTemplate]

    @State private var store = ChecklistStore()
    @State private var showUncheckedOnly = false
    @State private var showAddSheet = false
    @State private var showResetConfirm = false
    @State private var showArchiveConfirm = false

    // MARK: - 派生数据

    private var sourceTemplate: ChecklistTemplate? {
        guard let id = run.sourceTemplateId else { return nil }
        return templates.first { $0.id == id }
    }

    private var themeColor: Color {
        guard let template = sourceTemplate else { return AppTheme.accent }
        return Color(hex: template.themeColorHex)
    }

    private var visibleItems: [RunItem] {
        let all = run.sortedItems
        return showUncheckedOnly ? all.filter { !$0.isChecked } : all
    }

    private var groupedItems: [(category: ChecklistCategory, items: [RunItem])] {
        ChecklistCategory.allCases.compactMap { category in
            let items = visibleItems.filter { $0.category == category.rawValue }
            return items.isEmpty ? nil : (category, items)
        }
    }

    private var unsyncedItems: [RunItem] {
        run.unsyncedItems(in: sourceTemplate)
    }

    var body: some View {
        List {
            if !unsyncedItems.isEmpty {
                syncSection
            }

            itemSections

            if groupedItems.isEmpty {
                emptySection
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppTheme.paper)
        .navigationTitle(run.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Picker("显示范围", selection: $showUncheckedOnly) {
                    Text("全部显示").tag(false)
                    Text("仅未完成").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 172)
                .accessibilityLabel("切换显示全部或仅看未完成")
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                RunStatusHeader(run: run)
                    .padding(.horizontal, AppTheme.gutter)
                    .padding(.top, 6)
                    .padding(.bottom, 12)
                Rectangle()
                    .fill(AppTheme.hairline)
                    .frame(height: AppTheme.hairlineWidth)
            }
            .background(AppTheme.paper)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionBar
        }
        .sensoryFeedback(.success, trigger: run.isCleared)
        .sheet(isPresented: $showAddSheet) {
            AddRunItemSheet(canSaveToTemplate: sourceTemplate != nil) { title, category, isCritical, note, saveToTemplate in
                store.addItem(
                    to: run,
                    title: title,
                    category: category,
                    isCritical: isCritical,
                    note: note,
                    alsoSaveToTemplate: saveToTemplate,
                    context: context
                )
            }
        }
        .confirmationDialog("重置全部勾选？", isPresented: $showResetConfirm, titleVisibility: .visible) {
            Button("重置勾选", role: .destructive) {
                withAnimation(.spring(duration: 0.4, bounce: 0.1)) {
                    store.resetChecks(run, context: context)
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("本次检查的所有勾选都会清空，原模板不受影响。")
        }
        .confirmationDialog("归档这次检查？", isPresented: $showArchiveConfirm, titleVisibility: .visible) {
            Button("归档") {
                store.archive(run, context: context)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("归档后会移入历史记录，可以随时查看完成时间与耗时。")
        }
    }

    // MARK: - 分组列表

    @ViewBuilder
    private var itemSections: some View {
        ForEach(groupedItems, id: \.category) { group in
            Section {
                ForEach(group.items) { item in
                    RunItemRow(item: item, tint: themeColor) {
                        store.toggle(item, in: run, context: context)
                    }
                    .listRowInsets(EdgeInsets(top: 2, leading: 14, bottom: 2, trailing: 14))
                    .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
                }
            } header: {
                sectionHeader(for: group.category, items: group.items)
            }
        }
    }

    private var emptySection: some View {
        Section {
            if run.items.isEmpty {
                EmptyStateView(
                    symbol: "checklist",
                    title: "还没有检查项",
                    message: "点右下角的「加一项」，开始这次检查。"
                )
                .listRowBackground(Color.clear)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(AppTheme.cleared)
                    Text("未完成的项都隐藏了")
                        .font(.system(size: 14, weight: .medium))
                    Text("切换回「全部」可以继续核对。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .listRowBackground(Color.clear)
            }
        }
    }

    // MARK: - 分组标题

    private func sectionHeader(for category: ChecklistCategory, items: [RunItem]) -> some View {
        HStack(spacing: 6) {
            Image(systemName: category.symbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(category.rawValue)
                .font(.system(size: 12, weight: .semibold))
                .tracking(0.2)
                .foregroundStyle(.secondary)
            Spacer()
            let done = items.lazy.filter(\.isChecked).count
            Text("\(done)/\(items.count)")
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.tertiary)
        }
        .textCase(nil)
        .padding(.bottom, 2)
    }

    // MARK: - 同步回模板

    private var syncSection: some View {
        Section {
            Button {
                withAnimation(.spring(duration: 0.35, bounce: 0.1)) {
                    store.syncBack(run, context: context)
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                        .frame(width: 32, height: 32)
                        .background(AppTheme.accent.opacity(0.12), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("有 \(unsyncedItems.count) 项是本次临时新增")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.primary)
                        Text("同步回模板，下次出发不用再输一遍")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
            .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
        }
    }

    // MARK: - 底部操作栏

    private var actionBar: some View {
        HStack(spacing: 0) {
            ActionBarButton(symbol: "plus", title: "加一项", tint: .primary) {
                showAddSheet = true
            }
            Rectangle().fill(AppTheme.hairline).frame(width: AppTheme.hairlineWidth, height: 26)
            ActionBarButton(symbol: "arrow.counterclockwise", title: "重置勾选", tint: .primary) {
                showResetConfirm = true
            }
            Rectangle().fill(AppTheme.hairline).frame(width: AppTheme.hairlineWidth, height: 26)
            if run.isArchived {
                ActionBarButton(symbol: "arrow.uturn.backward", title: "恢复", tint: AppTheme.cleared) {
                    store.unarchive(run, context: context)
                    dismiss()
                }
            } else {
                ActionBarButton(symbol: "archivebox", title: "归档", tint: AppTheme.accent) {
                    showArchiveConfirm = true
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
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
}

private struct ActionBarButton: View {
    let symbol: String
    let title: String
    let tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct RunDetailPreview: View {
    @Query private var runs: [ChecklistRun]

    var body: some View {
        NavigationStack {
            if let run = runs.first {
                RunDetailView(run: run)
            }
        }
    }
}

#Preview {
    RunDetailPreview()
        .modelContainer(ModelContainer.preview)
}
