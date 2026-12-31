//
//  SeedData.swift
//  RumingTon
//
//  首次启动且数据库为空时，注入开箱即用的示例模板。
//

import Foundation
import SwiftData

enum SeedData {
    /// 只在模板表为空时写入，避免每次启动重复注入
    static func seedIfNeeded(_ context: ModelContext) {
        let existing = (try? context.fetchCount(FetchDescriptor<ChecklistTemplate>())) ?? 0
        guard existing == 0 else { return }

        for template in makeTemplates() {
            context.insert(template)
        }
        try? context.save()
    }

    // MARK: - 示例模板

    private static func makeTemplates() -> [ChecklistTemplate] {
        [
            makeTemplate(
                title: "国内登机检查单",
                icon: "airplane",
                colorHex: "1B3FA0",
                sortOrder: 0,
                items: [
                    ("身份证", .documents, true, "国内航班实名制，忘带无法值机"),
                    ("登机牌 / 电子登机凭证", .documents, true, "提前在 App 里办好网上值机"),
                    ("行程单与酒店确认单", .documents, false, "离线保存一份截图"),
                    ("手机", .electronics, true, "登机二维码在这一台设备上"),
                    ("充电器与充电宝", .electronics, true, "充电宝必须随身，不能托运"),
                    ("降噪耳机", .electronics, false, ""),
                    ("随身背包", .clothing, true, "装下证件与电子设备"),
                    ("外套或披肩", .clothing, false, "机舱空调偏冷"),
                    ("钱包与现金", .other, true, "少量现金以备不时之需"),
                    ("折叠伞", .other, false, "到达城市有雨"),
                    ("常用药品", .other, false, "感冒药、肠胃药"),
                ]
            ),
            makeTemplate(
                title: "周末短途出行",
                icon: "suitcase.fill",
                colorHex: "D9480F",
                sortOrder: 1,
                items: [
                    ("身份证", .documents, true, "入住酒店需要"),
                    ("钱包与银行卡", .documents, true, ""),
                    ("门禁卡与钥匙", .documents, true, "出门前最容易忘记"),
                    ("手机", .electronics, true, ""),
                    ("充电器", .electronics, true, "连同数据线一起"),
                    ("充电宝", .electronics, false, ""),
                    ("换洗衣物", .clothing, true, "按天数多带一套"),
                    ("洗漱包", .clothing, true, "牙膏牙刷、护肤品"),
                    ("外套", .clothing, false, ""),
                    ("折叠伞", .other, false, ""),
                    ("水杯", .other, false, ""),
                ]
            ),
            makeTemplate(
                title: "日常通勤",
                icon: "figure.walk",
                colorHex: "1F6F4A",
                sortOrder: 2,
                items: [
                    ("门禁卡", .documents, true, "没有它进不了办公楼"),
                    ("工牌", .documents, true, ""),
                    ("手机", .electronics, true, ""),
                    ("耳机", .electronics, false, ""),
                    ("充电宝", .electronics, false, ""),
                    ("通勤包", .clothing, true, "前一晚收拾好"),
                    ("折叠伞", .clothing, false, ""),
                    ("水杯", .other, false, ""),
                    ("钱包", .other, false, "现在多数场景用手机支付"),
                ]
            ),
        ]
    }

    private static func makeTemplate(
        title: String,
        icon: String,
        colorHex: String,
        sortOrder: Int,
        items: [(String, ChecklistCategory, Bool, String)]
    ) -> ChecklistTemplate {
        let template = ChecklistTemplate(
            title: title,
            icon: icon,
            themeColorHex: colorHex,
            sortOrder: sortOrder
        )
        for (index, entry) in items.enumerated() {
            template.items.append(
                TemplateItem(
                    title: entry.0,
                    category: entry.1,
                    isCritical: entry.2,
                    sortOrder: index,
                    note: entry.3
                )
            )
        }
        return template
    }
}
