import Foundation
import Observation

/// アプリ全体の状態：名前と、参加しているグループ
@MainActor
@Observable
final class AppViewModel {
    /// 登録した名前。nil なら「はじめる」画面を出す
    var userName: String? = LocalStore.userName
    /// 参加しているグループ（ホームに並べる）
    var myGroups: [AppGroup] = []
    var errorMessage: String?

    /// ホームに戻る合図。値が変わると、画面の積み重ね（ナビゲーション）をホームまで戻す
    var homeResetCount = 0

    private let service = GroupService()

    /// ホームに戻る（NFC の書き込みが終わったあとなどに使う）
    func goHome() {
        homeResetCount += 1
    }

    /// 名前を登録する（ログインの代わり）
    func register(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        LocalStore.userName = trimmed
        userName = trimmed
    }

    /// 名前を変える（ホームの「名前を変える」から）
    func changeName() {
        LocalStore.userName = nil
        userName = nil
        myGroups = []
    }

    /// 参加しているグループを読み直す
    func loadMyGroups() async {
        do {
            var groups: [AppGroup] = []
            for id in LocalStore.joinedGroupIDs {
                if let group = try await service.fetchGroup(id: id) {
                    groups.append(group)
                }
            }
            myGroups = groups
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// グループをつくる。作った人は自動で参加する
    func createGroup(name: String) async throws -> AppGroup {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = try await service.createGroup(name: trimmed, creator: userName ?? "")
        LocalStore.remember(groupID: group.id)
        myGroups.append(group)
        return group
    }

    /// コードでグループに参加する。コードが違えば nil
    func joinGroup(code: String) async throws -> AppGroup? {
        guard let group = try await service.findGroup(code: code) else { return nil }
        LocalStore.remember(groupID: group.id)
        if !myGroups.contains(group) {
            myGroups.append(group)
        }
        return group
    }
}
