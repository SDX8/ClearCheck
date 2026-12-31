//
//  PreviewSupport.swift
//  RumingTon
//
//  所有 Preview 统一使用内存容器（isStoredInMemoryOnly: true），
//  并注入示例模板与一条进行中的检查，保证预览即所见。
//

import SwiftUI
import SwiftData

extension ModelContainer {
    static var preview: ModelContainer {
        let schema = Schema([
            ChecklistTemplate.self,
            TemplateItem.self,
            ChecklistRun.self,
            RunItem.self,
            ChecklistSchedule.self,
            AIProviderConfig.self,
            ChatMessage.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        SeedData.seedIfNeeded(container.mainContext)

        // 预置一条进行中的检查，方便观察进度环与 Cleared 状态
        let context = container.mainContext
        if let template = try? context.fetch(FetchDescriptor<ChecklistTemplate>()).first {
            let run = ChecklistRun(title: template.title, sourceTemplateId: template.id)
            context.insert(run)
            for (index, item) in template.sortedItems.enumerated() {
                run.items.append(RunItem(from: item, sortOrder: index))
            }
            // 勾掉前四项，让预览停在「进行中」的状态
            for item in run.sortedItems.prefix(4) {
                item.isChecked = true
            }
            try? context.save()
        }

        return container
    }
}
