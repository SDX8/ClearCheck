//
//  RootView.swift
//  RumingTon
//
//  三个入口：检查、模板、设置。定时计划与历史归档收在设置里。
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

            ChatView()
                .tag(1)
                .tabItem { Label("对话", systemImage: "bubble.left.and.bubble.right") }

            TemplateListView()
                .tag(2)
                .tabItem { Label("模板", systemImage: "square.grid.2x2") }

            SettingsView()
                .tag(3)
                .tabItem { Label("设置", systemImage: "gearshape") }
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
