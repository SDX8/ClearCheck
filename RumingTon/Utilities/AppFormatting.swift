//
//  AppFormatting.swift
//  RumingTon
//
//  时间与耗时的中文展示。界面为中文，因此固定使用中文日期格式，
//  不随系统语言变化。
//

import Foundation

enum AppFormatting {
    private static let chineseLocale = Locale(identifier: "zh_CN")

    /// 18:24
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(chineseLocale))
    }

    /// 12月31日 周四
    static func day(_ date: Date) -> String {
        date.formatted(
            .dateTime.month().day().weekday(.abbreviated).locale(chineseLocale)
        )
    }

    /// 6 分钟 / 1 小时 20 分钟
    static func duration(_ interval: TimeInterval) -> String {
        let minutes = Int(interval / 60)
        if minutes < 1 { return "不到 1 分钟" }
        if minutes < 60 { return "\(minutes) 分钟" }

        let hours = minutes / 60
        let rest = minutes % 60
        return rest == 0 ? "\(hours) 小时" : "\(hours) 小时 \(rest) 分钟"
    }
}
