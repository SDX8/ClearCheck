//
//  RunItemRow.swift
//  RumingTon
//
//  检查项行：点击整行切换勾选，带轻触觉反馈与删除线过渡。
//

import SwiftUI
import SwiftData

struct Checkbox: View {
    let isChecked: Bool
    let tint: Color

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    isChecked ? tint : Color.secondary.opacity(0.35),
                    lineWidth: 1.5
                )
            if isChecked {
                Circle()
                    .fill(tint)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: 26, height: 26)
        .animation(.spring(duration: 0.28, bounce: 0.25), value: isChecked)
    }
}

struct CriticalTag: View {
    var body: some View {
        Text("必检")
            .font(.system(size: 9, weight: .bold))
            .tracking(0.4)
            .foregroundStyle(AppTheme.accent)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(AppTheme.accent.opacity(0.12), in: Capsule())
    }
}

struct RunItemRow: View {
    let item: RunItem
    let tint: Color
    var onToggle: () -> Void

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.32, bounce: 0.15)) {
                onToggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Checkbox(isChecked: item.isChecked, tint: tint)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Text(item.title)
                            .font(.system(size: 15, weight: item.isChecked ? .regular : .medium))
                            .strikethrough(item.isChecked, color: .secondary)
                            .foregroundStyle(item.isChecked ? Color.secondary : Color.primary)
                        if item.isCritical {
                            CriticalTag()
                        }
                    }
                    if !item.note.isEmpty {
                        Text(item.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: item.isChecked)
        .animation(.spring(duration: 0.3, bounce: 0.1), value: item.isChecked)
    }
}
