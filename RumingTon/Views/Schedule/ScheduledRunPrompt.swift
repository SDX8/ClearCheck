//
//  ScheduledRunPrompt.swift
//  RumingTon
//
//  自动弹出的检查清单：包一层 NavigationStack，并提供关闭入口。
//

import SwiftUI

struct ScheduledRunPrompt: View {
    let run: ChecklistRun
    var onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            RunDetailView(run: run)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { onDismiss() }
                            .font(.system(size: 15, weight: .medium))
                    }
                }
        }
    }
}
