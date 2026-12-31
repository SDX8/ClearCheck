//
//  RunItem.swift
//  RumingTon
//
//  一次检查实例中的检查项，由模板克隆而来，勾选状态只属于这一次 Run。
//

import Foundation
import SwiftData

@Model
final class RunItem {
    var id: UUID
    var title: String
    var category: String
    var isCritical: Bool
    var isChecked: Bool
    var sortOrder: Int
    var note: String

    /// 反向关系，由 ChecklistRun.items 的 inverse 维护
    var run: ChecklistRun?

    init(
        title: String,
        category: ChecklistCategory = .other,
        isCritical: Bool = false,
        isChecked: Bool = false,
        sortOrder: Int = 0,
        note: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.category = category.rawValue
        self.isCritical = isCritical
        self.isChecked = isChecked
        self.sortOrder = sortOrder
        self.note = note
    }

    convenience init(from templateItem: TemplateItem, sortOrder: Int) {
        self.init(
            title: templateItem.title,
            category: ChecklistCategory.named(templateItem.category),
            isCritical: templateItem.isCritical,
            sortOrder: sortOrder,
            note: templateItem.note
        )
    }
}
