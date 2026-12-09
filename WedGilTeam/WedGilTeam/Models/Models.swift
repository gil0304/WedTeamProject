import Foundation

// データベース（Supabase）の表と同じ形の型。
// 文字は英語で保存し、画面では日本語の名前を出す。

/// 寄せ書きのかたち
enum CardShape: String, CaseIterable, Identifiable, Codable {
    case letter
    case card

    var id: String { rawValue }

    var title: String {
        switch self {
        case .letter: return "手紙"
        case .card: return "色紙"
        }
    }
}

/// 寄せ書きの色
enum CardColor: String, CaseIterable, Identifiable, Codable {
    case pink
    case yellow
    case blue
    case green

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pink: return "ピンク"
        case .yellow: return "きいろ"
        case .blue: return "あお"
        case .green: return "みどり"
        }
    }
}

/// グループ（1つの寄せ書きを一緒に作る仲間）。「Group」は SwiftUI の名前と重なるので AppGroup にしている
struct AppGroup: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    /// 参加するためのコード（6文字）
    let code: String
    /// 作った人の名前
    let createdBy: String
}

/// メッセージ（1人1つ。書き直すと置き換わる）
struct GroupMessage: Codable, Identifiable, Hashable {
    let id: UUID
    let groupId: UUID
    let authorName: String
    /// "text" または "voice"
    let kind: String
    /// 文字のメッセージの中身
    let body: String?
    /// 音声の保存先の URL
    let audioUrl: String?

    var isVoice: Bool { kind == "voice" }
}

/// 寄せ書き（「集まった！」で作られる。グループにつき1つ）
struct YosegakiCard: Codable, Identifiable, Hashable {
    let id: UUID
    let groupId: UUID
    let title: String
    let shape: String
    let color: String

    var cardShape: CardShape { CardShape(rawValue: shape) ?? .letter }
    var cardColor: CardColor { CardColor(rawValue: color) ?? .pink }
}

// MARK: - 保存するときの形

struct NewGroup: Encodable {
    let name: String
    let code: String
    let createdBy: String
}

struct NewMessage: Encodable {
    let groupId: UUID
    let authorName: String
    let kind: String
    let body: String?
    let audioUrl: String?
}

struct NewCard: Encodable {
    let groupId: UUID
    let title: String
    let shape: String
    let color: String
}
