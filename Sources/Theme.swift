import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

enum Pal {
    /// 页面底色（深炭灰，不是纯黑，才有层次）
    static let bg = Color(hex: 0x121216)
    static let bgDeep = Color(hex: 0x0A0A0D)
    static let card = Color(hex: 0x1C1C22)
    static let cardEdge = Color(hex: 0x2E2E38)

    /// 煤球本体
    static let coalTop = Color(hex: 0x4B4B58)
    static let coalMid = Color(hex: 0x24242C)
    static let coalBottom = Color(hex: 0x07070A)

    /// 眼睛
    static let eyeWhite = Color(hex: 0xF2EEE4)
    static let pupil = Color(hex: 0x0D0D12)

    /// 点缀
    static let blush = Color(hex: 0xFF8FA3)
    static let ember = Color(hex: 0xFF9A4D)
    static let mint = Color(hex: 0x6BE3C0)
    static let sky = Color(hex: 0x7FB6FF)
    static let gold = Color(hex: 0xFFD36E)

    /// 状态条
    static func bar(_ v: Double) -> Color {
        if v > 65 { return mint }
        if v > 32 { return gold }
        return Color(hex: 0xFF7B6B)
    }
}
