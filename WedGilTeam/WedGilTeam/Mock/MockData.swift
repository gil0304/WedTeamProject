import SwiftUI

// MARK: - データの型

/// メッセージの種類（文字／音声）
enum MockMessageKind {
    case text
    case voice
}

/// ユーザー
struct MockUser: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var icon: String
}

/// 寄せ書きの 1 つ分のメッセージ
struct MockMessage: Identifiable {
    let id = UUID()
    var authorID: UUID
    var kind: MockMessageKind
    var text: String = ""
    var voiceSeconds: Int = 0
}

/// 寄せ書きのかたち
enum MockCardStyle: String, CaseIterable, Identifiable {
    case letter = "手紙"
    case board = "色紙"

    var id: String { rawValue }
}

/// 寄せ書きの色
enum MockCardColor: String, CaseIterable, Identifiable {
    case pink = "ピンク"
    case yellow = "きいろ"
    case blue = "あお"
    case green = "みどり"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .pink: return .pink
        case .yellow: return .orange
        case .blue: return .blue
        case .green: return .green
        }
    }
}

/// グループ（1 つの寄せ書き）
struct MockGroup: Identifiable {
    let id = UUID()
    var name: String
    var code: String
    var ownerID: UUID
    var memberIDs: [UUID]
    var messages: [MockMessage] = []
    var style: MockCardStyle = .letter
    var color: MockCardColor = .pink
    /// デコが終わったか
    var isFinished = false
    /// NFC カードに書き込んだか
    var isNFCWritten = false

    var statusText: String {
        if isNFCWritten { return "NFCカードに書き込み済み" }
        if isFinished { return "デコ完了・NFCの書き込み待ち" }
        return "\(messages.count)人がメッセージを書いたよ"
    }
}

/// 画面の移動先
enum MockRoute: Hashable {
    case createGroup
    case joinGroup
    case group(UUID)
    case writeMessage(UUID)
    case decorate(UUID)
    case nfcWrite(UUID)
    case done(UUID)
}

/// 音声の長さ（秒）を 0:12 の形にする
func mockTimeText(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}

// MARK: - 今の状態と操作

/// モックのデータと操作をまとめた入れもの。起動し直すと初期データに戻る。
@Observable
final class MockStore {
    enum Mode: String, CaseIterable, Identifiable {
        case giver = "贈る側"
        case receiver = "もらう側"

        var id: String { rawValue }
    }

    var mode: Mode = .giver
    var users: [MockUser] = []
    var currentUserID: UUID?
    var groups: [MockGroup] = []
    var path: [MockRoute] = []
    /// 開発用：true のとき NFC の書き込みが失敗する
    var nfcWriteFails = false
    /// もらう側が NFC を読み取ったときに出す寄せ書き
    var lastWrittenGroupID: UUID?

    private var codeCounter = 0

    init() {
        loadInitial()
    }

    // MARK: 初期データ

    func loadInitial() {
        let sakura = MockUser(name: "さくら", icon: "🌸")
        let yuta = MockUser(name: "ゆうた", icon: "⚽️")
        let mio = MockUser(name: "みお", icon: "🎀")

        users = [sakura, yuta, mio]
        currentUserID = nil
        mode = .giver
        path = []
        nfcWriteFails = false
        codeCounter = 0

        // もらう側を試すための、できあがった寄せ書き
        let seed = MockGroup(
            name: "ひまりへ 誕生日おめでとう",
            code: "HIMARI",
            ownerID: sakura.id,
            memberIDs: [sakura.id, yuta.id, mio.id],
            messages: [
                MockMessage(authorID: sakura.id, kind: .text, text: "ひまり、お誕生日おめでとう！いつも笑顔をありがとう。今年もいっぱい遊ぼうね！"),
                MockMessage(authorID: yuta.id, kind: .text, text: "おめでとう！今度いっしょにサッカーしよう！"),
                MockMessage(authorID: mio.id, kind: .voice, voiceSeconds: 12)
            ],
            style: .letter,
            color: .pink,
            isFinished: true,
            isNFCWritten: true
        )
        groups = [seed]
        lastWrittenGroupID = seed.id
    }

    func reset() {
        loadInitial()
    }

    // MARK: 読み取り用

    var currentUser: MockUser? {
        users.first { $0.id == currentUserID }
    }

    var myGroups: [MockGroup] {
        guard let me = currentUserID else { return [] }
        return groups.filter { $0.memberIDs.contains(me) }
    }

    func name(of userID: UUID) -> String {
        users.first { $0.id == userID }?.name ?? "だれか"
    }

    func group(_ id: UUID) -> MockGroup? {
        groups.first { $0.id == id }
    }

    func hasWritten(groupID: UUID) -> Bool {
        guard let me = currentUserID, let g = group(groupID) else { return false }
        return g.messages.contains { $0.authorID == me }
    }

    func myMessage(groupID: UUID) -> MockMessage? {
        guard let me = currentUserID, let g = group(groupID) else { return nil }
        return g.messages.first { $0.authorID == me }
    }

    // MARK: ユーザー

    func register(name: String) {
        let user = MockUser(name: name, icon: "😊")
        users.append(user)
        signIn(user)
    }

    func signIn(_ user: MockUser) {
        currentUserID = user.id
        mode = .giver
        path = []
    }

    func signOut() {
        currentUserID = nil
        path = []
    }

    // MARK: グループ

    /// グループをつくる。できたグループの id を返す
    func createGroup(name: String) -> UUID? {
        guard let me = currentUserID else { return nil }
        let codes = ["K7M2QX", "P4D9TW", "R8H3ZN", "C5V6BJ"]
        let code = codes[codeCounter % codes.count]
        codeCounter += 1
        let group = MockGroup(name: name, code: code, ownerID: me, memberIDs: [me])
        groups.append(group)
        return group.id
    }

    /// コードでグループに参加する。見つからなければ nil
    func joinGroup(code: String) -> UUID? {
        let key = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard let me = currentUserID,
              let i = groups.firstIndex(where: { $0.code == key }) else { return nil }
        if !groups[i].memberIDs.contains(me) {
            groups[i].memberIDs.append(me)
        }
        return groups[i].id
    }

    /// 自分のメッセージを保存する（1 人 1 つ。書き直すと置き換わる）
    func saveMessage(groupID: UUID, kind: MockMessageKind, text: String, seconds: Int) {
        guard let me = currentUserID,
              let i = groups.firstIndex(where: { $0.id == groupID }) else { return }
        let message = MockMessage(authorID: me, kind: kind, text: text, voiceSeconds: seconds)
        if let j = groups[i].messages.firstIndex(where: { $0.authorID == me }) {
            groups[i].messages[j] = message
        } else {
            groups[i].messages.append(message)
        }
    }

    /// 寄せ書きのデコを決める
    func decorate(groupID: UUID, style: MockCardStyle, color: MockCardColor) {
        guard let i = groups.firstIndex(where: { $0.id == groupID }) else { return }
        groups[i].style = style
        groups[i].color = color
        groups[i].isFinished = true
    }

    /// NFC カードへの書き込み（モック）。成功したら true
    func writeNFC(groupID: UUID) -> Bool {
        if nfcWriteFails { return false }
        guard let i = groups.firstIndex(where: { $0.id == groupID }) else { return false }
        groups[i].isNFCWritten = true
        lastWrittenGroupID = groupID
        return true
    }

    // MARK: 開発用

    /// 自分が入っているグループに、ほかのテストユーザーのメッセージを足す
    func addTestMessages() {
        guard let me = currentUserID else { return }
        for i in groups.indices where !groups[i].isFinished && groups[i].memberIDs.contains(me) {
            for user in users where user.id != me {
                if !groups[i].memberIDs.contains(user.id) {
                    groups[i].memberIDs.append(user.id)
                }
                if !groups[i].messages.contains(where: { $0.authorID == user.id }) {
                    groups[i].messages.append(sampleMessage(for: user))
                }
            }
        }
    }

    private func sampleMessage(for user: MockUser) -> MockMessage {
        switch user.name {
        case "みお":
            return MockMessage(authorID: user.id, kind: .voice, voiceSeconds: 8)
        case "ゆうた":
            return MockMessage(authorID: user.id, kind: .text, text: "おめでとう！これからもよろしくね！")
        default:
            return MockMessage(authorID: user.id, kind: .text, text: "いつもありがとう。ずっと友だちでいてね。")
        }
    }

    /// プレビュー用：さくらでログイン済み。書きかけのグループが 1 つある
    static func preview() -> MockStore {
        let store = MockStore()
        store.signIn(store.users[0])
        _ = store.createGroup(name: "テスト用グループ")
        store.addTestMessages()
        return store
    }
}
