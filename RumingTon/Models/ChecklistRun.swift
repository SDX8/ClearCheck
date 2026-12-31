//
//  ChecklistRun.swift
//  RumingTon
//
//  一次「出发前」的检查实例。由模板克隆生成，之后与模板完全解耦。
//

import Foundation
import SwiftData

@Model
final class ChecklistRun {
    var id: UUID
    var title: String
    var sourceTemplateId: UUID?
    var createdAt: Date
    var completedAt: Date?
    var isArchived: Bool

    @Relationship(deleteRule: .cascade, inverse: \RunItem.run)
    var items: [RunItem]

    init(
        title: String,
        sourceTemplateId: UUID? = nil,
        createdAt: Date = Date.now
    ) {
        self.id = UUID()
        self.title = title
        self.sourceTemplateId = sourceTemplateId
        self.createdAt = createdAt
        self.completedAt = nil
        self.isArchived = false
        self.items = []
    }

    // MARK: - 派生数据

    var sortedItems: [RunItem] {
        items.sorted { $0.sortOrder < $1.sortOrder }
    }

    var criticalItems: [RunItem] {
        sortedItems.filter(\.isCritical)
    }

    var checkedCount: Int {
        items.lazy.filter(\.isChecked).count
    }

    var checkedCriticalCount: Int {
        criticalItems.lazy.filter(\.isChecked).count
    }

    var remainingCriticalCount: Int {
        criticalItems.lazy.filter { !$0.isChecked }.count
    }

    /// 总进度 0...1
    var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(checkedCount) / Double(items.count)
    }

    /// 必检项进度 0...1
    var criticalProgress: Double {
        guard !criticalItems.isEmpty else { return 1 }
        return Double(checkedCriticalCount) / Double(criticalItems.count)
    }

    /// 全部必检项勾选完成即视为「可以出发」
    var isCleared: Bool {
        !items.isEmpty && criticalItems.allSatisfy(\.isChecked)
    }

    var duration: TimeInterval? {
        guard let completedAt else { return nil }
        return max(0, completedAt.timeIntervalSince(createdAt))
    }

    /// 尚未同步回模板的临时新增项（按标题比对）
    func unsyncedItems(in template: ChecklistTemplate?) -> [RunItem] {
        guard let template else { return [] }
        let templateTitles = Set(template.items.map(\.title))
        return sortedItems.filter { !templateTitles.contains($0.title) }
    }
}
