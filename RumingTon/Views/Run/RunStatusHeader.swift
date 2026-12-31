//
//  RunStatusHeader.swift
//  RumingTon
//
//  检查执行页顶部的固定状态栏：必检项进度 + 总进度，
//  未完成时为警示橙，全部必检项确认后平滑过渡为绿色并显示 CLEARED。
//

import SwiftUI

struct RunStatusHeader: View {
    let run: ChecklistRun

    private var cleared: Bool { run.isCleared }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                MicroLabel("CRITICAL ITEMS", color: .white.opacity(0.65))
                Spacer()
                if cleared {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("CLEARED")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1.1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.22), in: Capsule())
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.45, bounce: 0.2), value: cleared)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(run.checkedCriticalCount)")
                    .font(.system(size: 44, weight: .bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("/ \(run.criticalItems.count)")
                    .font(.system(size: 21, weight: .semibold))
                    .monospacedDigit()
                    .opacity(0.55)
                    .contentTransition(.numericText())
                Text("必检项")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.leading, 6)
            }

            // 必检项进度
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.24))
                    Capsule()
                        .fill(.white)
                        .frame(width: max(4, proxy.size.width * run.criticalProgress))
                }
            }
            .frame(height: 5)
            .animation(.spring(duration: 0.55, bounce: 0.08), value: run.criticalProgress)

            HStack {
                Text(cleared
                     ? "全部必检项已确认，可以出发"
                     : "还剩 \(run.remainingCriticalCount) 项必检未确认")
                    .font(.footnote.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.9))
                    .contentTransition(.opacity)

                Spacer()

                Text("总进度 \(run.checkedCount)/\(run.items.count)")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(cleared ? AppTheme.cleared : AppTheme.accent)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        .animation(.spring(duration: 0.5, bounce: 0.08), value: cleared)
    }
}
