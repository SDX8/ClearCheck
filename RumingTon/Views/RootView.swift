//
//  RootView.swift
//  RumingTon
//
//  四个入口：进行中的检查、模板管理、定时计划、历史归档。
//  应用打开时若命中某条定时计划，会自动弹出对应的检查清单。
//

import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var selection = 0
    @State private var promptRun: ChecklistRun?
    @State private var coordinator = ScheduleCoordinator()

    var body: some View {
        TabView {
            DashboardView()
                .tag(0)
                .tabItem { Label("检查", systemImage: "checklist") }

            TemplateListView()
                .tag(1)
                .tabItem { Label("模板", systemImage: "square.grid.2x2") }

            ScheduleListView()
                .tag(2)
                .tabItem { Label("定时", systemImage: "alarm") }

            HistoryView()
                .tag(3)
                .tabItem { Label("历史", systemImage: "clock.arrow.circlepath") }
        }
        .tint(AppTheme.accent)
        .onAppear {
            presentScheduledRunIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            presentScheduledRunIfNeeded()
        }
        .sheet(item: $promptRun) { run in
            ScheduledRunPrompt(run: run) {
                promptRun = nil
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    /// 落在计划时间范围内就弹出对应清单；一次运行期内只弹一次
    private func presentScheduledRunIfNeeded() {
        Task { @MainActor in
            // 等启动转场结束再弹出，避免两个动画叠在一起
            try? await Task.sleep(for: .milliseconds(450))
            guard promptRun == nil else { return }
            if let run = coordinator.runToPresent(in: context) {
                promptRun = run
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(ModelContainer.preview)
}
