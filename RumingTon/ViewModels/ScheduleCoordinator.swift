//
//  ScheduleCoordinator.swift
//  RumingTon
//
//  应用打开时判断是否有「现在正该检查」的计划，并准备要弹出的检查实例。
//

import Foundation
import SwiftData

@Observable
@MainActor
final class ScheduleCoordinator {
    /// 一次运行期内只自动弹出一次，避免反复打扰
    private(set) var hasPrompted = false

    /// 返回需要自动弹出的检查实例；没有命中的计划时返回 nil
    func runToPresent(in context: ModelContext) -> ChecklistRun? {
        guard !hasPrompted else { return nil }
        hasPrompted = true

        let now = Date.now
        let schedules = (try? context.fetch(FetchDescriptor<ChecklistSchedule>())) ?? []
        guard let schedule = schedules.first(where: { $0.isActive(at: now) }) else { return nil }

        let templates = (try? context.fetch(FetchDescriptor<ChecklistTemplate>())) ?? []
        guard let template = templates.first(where: { $0.id == schedule.templateId }) else { return nil }

        // 今天已经为这个模板建过实例：未归档就继续用它，已归档说明今天检查过了
        let runs = (try? context.fetch(FetchDescriptor<ChecklistRun>())) ?? []
        let todaysRuns = runs.filter {
            $0.sourceTemplateId == template.id && Calendar.current.isDateInToday($0.createdAt)
        }

        if let active = todaysRuns.first(where: { !$0.isArchived }) {
            return active
        }
        guard todaysRuns.isEmpty else { return nil }

        let title = schedule.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return ChecklistStore().makeRun(
            from: template,
            title: title.isEmpty ? template.title : title,
            context: context
        )
    }
}
