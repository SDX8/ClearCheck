//
//  TemplateItem.swift
//  RumingTon
//
//  模板中的检查项。只保存「应该带什么」，不保存任何一次出行的勾选状态。
//

import Foundation
import SwiftData

@Model
final class TemplateItem {
    var id: UUID
    var title: String
    var category: String
    var isCritical: Bool
    var sortOrder: Int
    var note: String

    /// 反向关系，由 ChecklistTemplate.items 的 inverse 维护，避免出现双向强引用环
    var template: ChecklistTemplate?

    init(
        title: String,
        category: ChecklistCategory = .other,
        isCritical: Bool = false,
        sortOrder: Int = 0,
        note: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.category = category.rawValue
        self.isCritical = isCritical
        self.sortOrder = sortOrder
        self.note = note
    }
}
