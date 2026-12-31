//
//  ActiveRunCard.swift
//  RumingTon
//
//  进行中的检查卡片：大号进度环 + 等宽数字，整块用模板主题色铺底。
//

import SwiftUI

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 8
    var tint: Color = .white
    var track: Color = .white.opacity(0.24)

    var body: some View {
        ZStack {
            Circle()
                .stroke(track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle()
                .trim(from: 0, to: max(0.002, min(1, progress)))
                .stroke(
                    tint,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
        .animation(.spring(duration: 0.7, bounce: 0.1), value: progress)
    }
}

struct ActiveRunCard: View {
    let run: ChecklistRun
    let themeColor: Color
    let icon: String
    var onContinue: () -> Void

    private var progress: Double { run.criticalProgress }

    var body: some View {
        Button(action: onContinue) {
            VStack(alignment: .leading, spacing: 18) {
                header
                metrics
                footer
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(themeColor, in: RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(run.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                MicroLabel("IN PROGRESS", color: .white.opacity(0.6))
            }

            Spacer(minLength: 4)

            if run.isCleared {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.2), value: run.isCleared)
    }

    private var metrics: some View {
        HStack(spacing: 20) {
            ZStack {
                ProgressRing(progress: progress)
                    .frame(width: 92, height: 92)
                VStack(spacing: -2) {
                    Text("\(Int((progress * 100).rounded()))")
                        .font(.system(size: 27, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("%")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .opacity(0.7)
                }
                .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                MicroLabel("必检项", color: .white.opacity(0.62))
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(run.checkedCriticalCount)")
                        .font(.system(size: 42, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("/ \(run.criticalItems.count)")
                        .font(.system(size: 19, weight: .semibold))
                        .monospacedDigit()
                        .opacity(0.55)
                }
                Text(run.isCleared ? "全部确认，可以出发" : "还剩 \(run.remainingCriticalCount) 项未确认")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.72))
                    .contentTransition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.24))
                    Capsule()
                        .fill(.white)
                        .frame(width: max(4, proxy.size.width * run.progress))
                        .animation(.spring(duration: 0.6, bounce: 0.1), value: run.progress)
                }
            }
            .frame(height: 4)

            HStack {
                Text("总进度 \(run.checkedCount)/\(run.items.count)")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                HStack(spacing: 4) {
                    Text("继续检查")
                        .font(.system(size: 12, weight: .semibold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(.white)
            }
        }
    }
}

/// 次要进行中任务的紧凑行
struct CompactRunRow: View {
    let run: ChecklistRun
    let themeColor: Color
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 12) {
                Circle()
                    .fill(themeColor)
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(run.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text("\(run.checkedCount)/\(run.items.count) 已确认")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ProgressRing(progress: run.criticalProgress, lineWidth: 3, tint: themeColor, track: AppTheme.hairline)
                    .frame(width: 20, height: 20)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
