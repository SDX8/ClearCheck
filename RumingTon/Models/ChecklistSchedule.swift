//
//  ChecklistSchedule.swift
//  RumingTon
//
//  定时检查计划：指定某个模板在「每天」或「某一天」的时间范围内生效。
//  应用打开时若落在时间范围内，就自动弹出对应的检查清单。
//

import Foundation
import SwiftData

enum ScheduleRepeatMode: String, CaseIterable, Identifiable, Codable {
    case daily
    case once

    var id: String { rawValue }

    var label: String {
        switch self {
        case .daily: return "每天"
        case .once: return "仅某天"
        }
    }
}

@Model
final class ChecklistSchedule {
    var id: UUID
    var title: String
    var templateId: UUID
    var repeatMode: String
    var specificDate: Date?
    /// 从当天 0 点起算的分钟数，例如 7:30 = 450
    var startMinute: Int
    var endMinute: Int
    var isEnabled: Bool
    var createdAt: Date

    init(
        title: String,
        templateId: UUID,
        repeatMode: ScheduleRepeatMode = .daily,
        specificDate: Date? = nil,
        startMinute: Int = 7 * 60,
        endMinute: Int = 9 * 60,
        isEnabled: Bool = true,
        createdAt: Date = Date.now
    ) {
        self.id = UUID()
        self.title = title
        self.templateId = templateId
        self.repeatMode = repeatMode.rawValue
        self.specificDate = specificDate
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }

    // MARK: - 派生数据

    var repeatModeValue: ScheduleRepeatMode {
        ScheduleRepeatMode(rawValue: repeatMode) ?? .daily
    }

    /// 时间范围是否跨零点（例如 22:00 – 02:00）
    var crossesMidnight: Bool { endMinute <= startMinute }

    var timeRangeText: String {
        "\(Self.minuteText(startMinute)) – \(Self.minuteText(endMinute))"
    }

    /// 「每天 07:00 – 09:00」或「1月5日 07:00 – 09:00」
    var scheduleDescription: String {
        switch repeatModeValue {
        case .daily:
            return "每天 \(timeRangeText)"
        case .once:
            let day = specificDate.map(AppFormatting.day) ?? "未选择日期"
            return "\(day) \(timeRangeText)"
        }
    }

    static func minuteText(_ minute: Int) -> String {
        let clamped = max(0, min(24 * 60 - 1, minute))
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    /// 当前时刻是否落在这条计划的时间范围内
    func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        guard isEnabled else { return false }

        let components = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (components.hour ?? 0) * 60 + (components.minute ?? 0)

        let inWindow: Bool
        if crossesMidnight {
            inWindow = minute >= startMinute || minute < endMinute
        } else {
            inWindow = minute >= startMinute && minute < endMinute
        }
        guard inWindow else { return false }

        switch repeatModeValue {
        case .daily:
            return true
        case .once:
            guard let specificDate else { return false }
            return calendar.isDate(specificDate, inSameDayAs: date)
        }
    }
}
