//
//  ChecklistTemplate.swift
//  RumingTon
//
//  可复用的场景模板。删除时级联删除其检查项。
//

import Foundation
import SwiftData

@Model
final class ChecklistTemplate {
    var id: UUID
    var title: String
    var icon: String
    var themeColorHex: String
    var sortOrder: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TemplateItem.template)
    var items: [TemplateItem]

    init(
        title: String,
        icon: String,
        themeColorHex: String,
        sortOrder: Int = 0,
        createdAt: Date = Date.now
    ) {
        self.id = UUID()
        self.title = title
        self.icon = icon
        self.themeColorHex = themeColorHex
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.items = []
    }

    // MARK: - 派生数据

    var sortedItems: [TemplateItem] {
        items.sorted { $0.sortOrder < $1.sortOrder }
    }

    var criticalCount: Int {
        items.lazy.filter(\.isCritical).count
    }

    /// 每个分类下的检查项数量，用于模板卡片与发起确认页
    var categoryCounts: [(category: ChecklistCategory, count: Int)] {
        ChecklistCategory.allCases.compactMap { category in
            let count = items.lazy.filter { $0.category == category.rawValue }.count
            return count == 0 ? nil : (category, count)
        }
    }

    func renumber() {
        for (index, item) in sortedItems.enumerated() {
            item.sortOrder = index
        }
    }
}
