//
//  RumingTonApp.swift
//  RumingTon
//
//  Created by Closure on 2026/12/31.
//

import SwiftUI
import SwiftData

@main
struct RumingTonApp: App {
    private let container: ModelContainer

    init() {
        let schema = Schema([
            ChecklistTemplate.self,
            TemplateItem.self,
            ChecklistRun.self,
            RunItem.self,
            ChecklistSchedule.self,
            AIProviderConfig.self,
            ChatMessage.self,
        ])

        // 纯本地存储，不接 CloudKit
        do {
            container = try ModelContainer(
                for: schema,
                configurations: [ModelConfiguration(schema: schema)]
            )
        } catch {
            // 本地库损坏时退回内存容器，至少保证应用可以启动
            container = try! ModelContainer(
                for: schema,
                configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]
            )
        }

        SeedData.seedIfNeeded(container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
