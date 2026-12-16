import SwiftUI

/// アプリの色の決まり。Web（よせがきポスト）の色と同じ値にして、統一感を出す
enum AppTheme {
    /// 封のシールのローズピンク（ボタンや強調の色）
    static let rose = Color(red: 0xE0 / 255, green: 0x60 / 255, blue: 0x7E / 255)
    /// 紙の背景（うすいピンク）
    static let paper = Color(red: 0xFD / 255, green: 0xF8 / 255, blue: 0xFB / 255)
    /// 文字の色（こげ茶に近いグレー）
    static let ink = Color(red: 0x3B / 255, green: 0x33 / 255, blue: 0x40 / 255)
    /// 水色のペン
    static let sky = Color(red: 0x5B / 255, green: 0x9B / 255, blue: 0xD5 / 255)
    /// みどりのペン
    static let mint = Color(red: 0x4F / 255, green: 0xAE / 255, blue: 0x8F / 255)
    /// 黄色（はちみつ色）のペン
    static let honey = Color(red: 0xD4 / 255, green: 0x9A / 255, blue: 0x2A / 255)
}

extension CardColor {
    /// 画面に出す色（Web の4色と同じ）
    var swiftUIColor: Color {
        switch self {
        case .pink: return AppTheme.rose
        case .yellow: return AppTheme.honey
        case .blue: return AppTheme.sky
        case .green: return AppTheme.mint
        }
    }
}

extension MessageTextColor {
    var swiftUIColor: Color {
        switch self {
        case .ink: return AppTheme.ink
        case .pink: return AppTheme.rose
        case .blue: return AppTheme.sky
        case .green: return AppTheme.mint
        case .orange: return Color(red: 0xE2 / 255, green: 0x7A / 255, blue: 0x3F / 255)
        }
    }
}

extension StickyNoteColor {
    var swiftUIColor: Color {
        switch self {
        case .yellow: return Color(red: 1.0, green: 0.94, blue: 0.55)
        case .pink: return Color(red: 1.0, green: 0.78, blue: 0.84)
        case .blue: return Color(red: 0.76, green: 0.90, blue: 1.0)
        case .green: return Color(red: 0.76, green: 0.94, blue: 0.82)
        case .white: return .white
        }
    }
}

extension View {
    /// 寄せ書きの画面の背景を、Web と同じ紙の色にする
    func paperBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(AppTheme.paper)
    }
}
