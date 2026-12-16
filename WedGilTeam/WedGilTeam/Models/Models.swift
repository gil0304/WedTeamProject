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

/// 寄せ書きに置く文字の色
enum MessageTextColor: String, CaseIterable, Identifiable, Codable {
    case ink
    case pink
    case blue
    case green
    case orange

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ink: return "くろ"
        case .pink: return "ピンク"
        case .blue: return "あお"
        case .green: return "みどり"
        case .orange: return "オレンジ"
        }
    }
}

/// 色紙に置く付箋の色
enum StickyNoteColor: String, CaseIterable, Identifiable, Codable {
    case yellow
    case pink
    case blue
    case green
    case white

    var id: String { rawValue }

    var title: String {
        switch self {
        case .yellow: return "きいろ"
        case .pink: return "ピンク"
        case .blue: return "あお"
        case .green: return "みどり"
        case .white: return "しろ"
        }
    }
}

/// 色紙に置く付箋のかたち
enum StickyNoteShape: String, CaseIterable, Identifiable, Codable {
    case square
    case heart
    case star
    case circle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .square: return "四角"
        case .heart: return "ハート"
        case .star: return "星"
        case .circle: return "丸"
        }
    }

    var systemImage: String {
        switch self {
        case .square: return "square.fill"
        case .heart: return "heart.fill"
        case .star: return "star.fill"
        case .circle: return "circle.fill"
        }
    }
}

/// 1つのメッセージを寄せ書きのどこに、どんな見た目で置くか
/// x・y・width・height はキャンバスに対する 0〜1 の割合で保存し、Webでも同じ配置にする。
struct MessageLayout: Codable, Identifiable, Hashable {
    let messageId: UUID
    var x: Double
    var y: Double
    var width: Double
    /// 古い保存データには無いため optional。画面では layoutHeight で初期値を補う。
    var height: Double?
    var rotation: Double
    var textColor: MessageTextColor
    var stickyColor: StickyNoteColor
    /// 古い保存データには無いため optional。画面では noteShape で四角を初期値にする。
    var stickyShape: StickyNoteShape?

    var id: UUID { messageId }
    var noteShape: StickyNoteShape { stickyShape ?? .square }
    var layoutHeight: Double { height ?? 0.18 }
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

/// 寄せ書き（グループにつき1つ）
struct YosegakiCard: Codable, Identifiable, Hashable {
    let id: UUID
    let groupId: UUID
    let title: String
    let shape: String
    let color: String
    /// 古いカードにはまだ layout がないため optional にして読み込めるようにする
    let layout: [MessageLayout]?

    var cardShape: CardShape { CardShape(rawValue: shape) ?? .letter }
    var cardColor: CardColor { CardColor(rawValue: color) ?? .pink }
    var messageLayouts: [MessageLayout] { layout ?? [] }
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
    let layout: [MessageLayout]
}
