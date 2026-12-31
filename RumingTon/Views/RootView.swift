//
//  RootView.swift
//  RumingTon
//
//  三个入口：进行中的检查、模板管理、历史归档。
//

import SwiftUI
import SwiftData

struct RootView: View {
    @State private var selection = 0

    var body: some View {
        TabView {
            DashboardView()
                .tag(0)
                .tabItem { Label("检查", systemImage: "checklist") }

            TemplateListView()
                .tag(1)
                .tabItem { Label("模板", systemImage: "square.grid.2x2") }

            HistoryView()
                .tag(2)
                .tabItem { Label("历史", systemImage: "clock.arrow.circlepath") }
        }
        .tint(AppTheme.accent)
    }
}

#Preview {
    RootView()
        .modelContainer(ModelContainer.preview)
}
