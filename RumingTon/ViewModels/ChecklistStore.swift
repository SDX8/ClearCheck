//
//  ChecklistStore.swift
//  RumingTon
//
//  轻量 @Observable 业务层：负责「模板 → 实例」的克隆、勾选、重置、
//  临时加项、同步回模板与归档。视图只调用方法，不直接拼装模型。
//

import Foundation
import SwiftData

@Observable
@MainActor
final class ChecklistStore {
    /// 从模板发起检查时，暂存待确认的模板
    var launchTemplate: ChecklistTemplate?

    // MARK: - 发起检查

    /// 由模板克隆出一次独立快照，之后的勾选不会影响模板
    @discardableResult
    func makeRun(
        from template: ChecklistTemplate,
        title: String,
        context: ModelContext
    ) -> ChecklistRun {
        let run = ChecklistRun(title: title.isEmpty ? template.title : title,
                               sourceTemplateId: template.id)
        context.insert(run)

        for (index, item) in template.sortedItems.enumerated() {
            run.items.append(RunItem(from: item, sortOrder: index))
        }

        try? context.save()
        return run
    }

    // MARK: - 执行中的操作

    func toggle(_ item: RunItem, in run: ChecklistRun, context: ModelContext) {
        item.isChecked.toggle()
        if run.isCleared, run.completedAt == nil {
            run.completedAt = .now
        }
        if !run.isCleared, run.completedAt != nil {
            run.completedAt = nil
        }
        try? context.save()
    }

    func resetChecks(_ run: ChecklistRun, context: ModelContext) {
        for item in run.items {
            item.isChecked = false
        }
        run.completedAt = nil
        try? context.save()
    }

    /// 归档：结束本次检查并移入历史
    func archive(_ run: ChecklistRun, context: ModelContext) {
        if run.completedAt == nil, run.isCleared {
            run.completedAt = .now
        }
        run.isArchived = true
        try? context.save()
    }

    /// 恢复到进行中
    func unarchive(_ run: ChecklistRun, context: ModelContext) {
        run.isArchived = false
        try? context.save()
    }

    // MARK: - 临时加项

    /// 在实例中临时新增一项；`alsoSaveToTemplate` 为真时同步写入原模板
    @discardableResult
    func addItem(
        to run: ChecklistRun,
        title: String,
        category: ChecklistCategory,
        isCritical: Bool,
        note: String,
        alsoSaveToTemplate: Bool,
        context: ModelContext
    ) -> RunItem {
        let item = RunItem(
            title: title,
            category: category,
            isCritical: isCritical,
            sortOrder: (run.items.map(\.sortOrder).max() ?? -1) + 1,
            note: note
        )
        run.items.append(item)
        try? context.save()

        if alsoSaveToTemplate, let template = sourceTemplate(of: run, in: context) {
            appendToTemplate(
                title: title,
                category: category,
                isCritical: isCritical,
                note: note,
                template: template,
                context: context
            )
        }
        return item
    }

    /// 把本次检查中「模板里没有」的项写回模板
    func syncBack(_ run: ChecklistRun, context: ModelContext) {
        guard let template = sourceTemplate(of: run, in: context) else { return }
        for item in run.unsyncedItems(in: template) {
            appendToTemplate(
                title: item.title,
                category: ChecklistCategory.named(item.category),
                isCritical: item.isCritical,
                note: item.note,
                template: template,
                context: context
            )
        }
        try? context.save()
    }

    private func appendToTemplate(
        title: String,
        category: ChecklistCategory,
        isCritical: Bool,
        note: String,
        template: ChecklistTemplate,
        context: ModelContext
    ) {
        template.items.append(
            TemplateItem(
                title: title,
                category: category,
                isCritical: isCritical,
                sortOrder: (template.items.map(\.sortOrder).max() ?? -1) + 1,
                note: note
            )
        )
        try? context.save()
    }

    private func sourceTemplate(of run: ChecklistRun, in context: ModelContext) -> ChecklistTemplate? {
        guard let sourceTemplateId = run.sourceTemplateId else { return nil }
        let descriptor = FetchDescriptor<ChecklistTemplate>(
            predicate: #Predicate { $0.id == sourceTemplateId }
        )
        return try? context.fetch(descriptor).first
    }

    // MARK: - 模板

    @discardableResult
    func addTemplate(context: ModelContext) -> ChecklistTemplate {
        let maxOrder = (try? context.fetch(FetchDescriptor<ChecklistTemplate>()))?
            .map(\.sortOrder).max() ?? -1
        let template = ChecklistTemplate(
            title: "新场景",
            icon: "checklist",
            themeColorHex: AppTheme.templateColorHexes[0],
            sortOrder: maxOrder + 1
        )
        context.insert(template)
        try? context.save()
        return template
    }

    func deleteTemplate(_ template: ChecklistTemplate, context: ModelContext) {
        context.delete(template)
        try? context.save()
    }

    func addItem(to template: ChecklistTemplate, context: ModelContext) {
        template.items.append(
            TemplateItem(
                title: "",
                sortOrder: (template.items.map(\.sortOrder).max() ?? -1) + 1
            )
        )
        try? context.save()
    }

    func renumber(_ template: ChecklistTemplate, context: ModelContext) {
        template.renumber()
        try? context.save()
    }
}
