//
//  DashboardView.swift
//  RumingTon
//
//  首页：顶部是进行中的检查实例，下方是场景模板入口。
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\ChecklistRun.createdAt, order: .reverse)])
    private var runs: [ChecklistRun]
    @Query(sort: [SortDescriptor(\ChecklistTemplate.sortOrder)])
    private var templates: [ChecklistTemplate]

    @State private var store = ChecklistStore()
    @State private var selectedRun: ChecklistRun?

    private var activeRuns: [ChecklistRun] {
        runs.filter { !$0.isArchived }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    header
                    activeSection
                    templateSection
                }
                .padding(.horizontal, AppTheme.gutter)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .scrollIndicators(.hidden)
            .background(AppTheme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $selectedRun) { run in
                RunDetailView(run: run)
            }
            .sheet(item: $store.launchTemplate) { template in
                TemplateLaunchSheet(template: template) { run in
                    // 等关闭动画结束再推入详情页，避免两个转场打架
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(360))
                        selectedRun = run
                    }
                }
            }
        }
    }

    // MARK: - 头部

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            MicroLabel("PRE-FLIGHT CHECKLIST")
            Text("起飞前检查单")
                .font(AppTheme.display(38))
                .tracking(-1.4)
                .foregroundStyle(.primary)
            Text("所有必检项确认完毕，才允许出发。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 2)
    }

    // MARK: - 进行中

    @ViewBuilder
    private var activeSection: some View {
        if let hero = activeRuns.first {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "进行中", detail: activeRuns.count > 1 ? "\(activeRuns.count) 次" : nil)

                ActiveRunCard(
                    run: hero,
                    themeColor: themeColor(for: hero),
                    icon: icon(for: hero)
                ) {
                    selectedRun = hero
                }

                let rest = activeRuns.dropFirst()
                if !rest.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(Array(rest)) { run in
                            CompactRunRow(run: run, themeColor: themeColor(for: run)) {
                                selectedRun = run
                            }
                        }
                    }
                }
            }
        } else {
            emptyHero
        }
    }

    private var emptyHero: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .strokeBorder(
                        Color.primary.opacity(0.15),
                        style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                    )
                    .frame(width: 76, height: 76)
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(.tertiary)
            }
            .padding(.bottom, 4)

            Text("没有进行中的检查")
                .font(.system(size: 18, weight: .semibold))
            Text("从下面的场景模板挑一个，出发前逐项确认。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .strokeBorder(
                    Color.primary.opacity(0.16),
                    style: StrokeStyle(lineWidth: 1, dash: [7, 5])
                )
        )
    }

    // MARK: - 模板

    private var templateSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "场景模板", detail: "\(templates.count) 套")

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                ForEach(templates) { template in
                    TemplateCard(template: template) {
                        store.launchTemplate = template
                    }
                }
            }

            if templates.isEmpty {
                EmptyStateView(
                    symbol: "square.grid.2x2",
                    title: "还没有模板",
                    message: "到「模板」页新建一个场景，再回来发起检查。"
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        .strokeBorder(AppTheme.hairline, lineWidth: AppTheme.hairlineWidth)
                )
            }
        }
    }

    // MARK: - 辅助

    private func template(for run: ChecklistRun) -> ChecklistTemplate? {
        guard let id = run.sourceTemplateId else { return nil }
        return templates.first { $0.id == id }
    }

    private func themeColor(for run: ChecklistRun) -> Color {
        guard let template = template(for: run) else { return AppTheme.accent }
        return Color(hex: template.themeColorHex)
    }

    private func icon(for run: ChecklistRun) -> String {
        template(for: run)?.icon ?? "checklist"
    }
}

#Preview {
    DashboardView()
        .modelContainer(ModelContainer.preview)
}
