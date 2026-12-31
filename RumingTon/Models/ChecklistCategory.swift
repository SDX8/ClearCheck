//
//  ChecklistCategory.swift
//  RumingTon
//
//  检查项分组。用 rawValue 存进 SwiftData，避免枚举迁移时整表失配。
//

import Foundation

enum ChecklistCategory: String, CaseIterable, Identifiable, Codable {
    case documents = "证件与票务"
    case electronics = "电子与充电"
    case clothing = "随身衣物"
    case other = "其他"

    var id: String { rawValue }

    /// 分组在界面中的固定顺序
    var sortOrder: Int {
        switch self {
        case .documents: return 0
        case .electronics: return 1
        case .clothing: return 2
        case .other: return 3
        }
    }

    var symbol: String {
        switch self {
        case .documents: return "creditcard.fill"
        case .electronics: return "bolt.fill"
        case .clothing: return "tshirt.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    /// 用于「仅看未完成」等空态的简短说明
    static func named(_ rawValue: String) -> ChecklistCategory {
        ChecklistCategory(rawValue: rawValue) ?? .other
    }
}
