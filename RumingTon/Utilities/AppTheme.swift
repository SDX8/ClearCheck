//
//  AppTheme.swift
//  RumingTon
//
//  全局设计令牌：网格间距、发丝线、语义色与字号。
//  克制的高对比度风格 —— 大面积留白、细线分隔、单一强调色。
//

import SwiftUI

enum AppTheme {
    // MARK: - 布局

    static let gutter: CGFloat = 20
    static let cardRadius: CGFloat = 22
    static let rowRadius: CGFloat = 14
    static let hairlineWidth: CGFloat = 0.5

    /// 卡片描边用的发丝线，深浅色模式自动适配
    static let hairline = Color.primary.opacity(0.12)

    // MARK: - 颜色

    /// 安全橙：未完成、待注意
    static let accent = Color.dynamic(light: 0xD9480F, dark: 0xFF7A33)

    /// 全部必检项完成
    static let cleared = Color.dynamic(light: 0x0B7A55, dark: 0x2FBF8F)

    static let paper = Color(uiColor: .systemBackground)
    static let surface = Color(uiColor: .secondarySystemBackground)
    static let elevated = Color(uiColor: .tertiarySystemBackground)

    /// 模板可选的主题色，全部为深饱和色，白色文字压在上面依然清晰
    static let templateColorHexes: [String] = [
        "1B3FA0", // 克莱因蓝
        "D9480F", // 安全橙
        "1F6F4A", // 森林墨
        "5B2A86", // 茄紫
        "0E7490", // 深青
        "8A5A00", // 赭石
    ]

    // MARK: - 字体

    /// 大标题：紧字距、粗字重
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    /// 数据数字：等宽数字，避免跳动
    static func numeric(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default).monospacedDigit()
    }
}

/// 小型大写标签，用来做瑞士式的辅助信息行
struct MicroLabel: View {
    let text: String
    var color: Color = .secondary
    var spacing: CGFloat = 1.2

    init(_ text: String, color: Color = .secondary, spacing: CGFloat = 1.2) {
        self.text = text
        self.color = color
        self.spacing = spacing
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold))
            .tracking(spacing)
            .foregroundStyle(color)
    }
}

/// 区块标题 + 右侧的辅助信息
struct SectionHeader: View {
    let title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .tracking(-0.3)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 4)
    }
}

/// 空态：细线圆环 + 一句话
struct EmptyStateView: View {
    let symbol: String
    let title: String
    var message: String?

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .strokeBorder(
                        AppTheme.hairline,
                        style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                    )
                    .frame(width: 84, height: 84)
                Image(systemName: symbol)
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(.tertiary)
            }
            Text(title)
                .font(.headline)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 260)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}
