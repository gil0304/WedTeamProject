import Foundation
import Observation

/// グループの画面の状態：メンバー、メッセージ、寄せ書き
@MainActor
@Observable
final class GroupViewModel {
    let groupID: UUID
    var group: AppGroup?
    var messages: [GroupMessage] = []
    var card: YosegakiCard?
    var isLoading = false
    var errorMessage: String?

    private let service = GroupService()
    private let userName: String

    init(groupID: UUID) {
        self.groupID = groupID
        self.userName = LocalStore.userName ?? ""
    }

    /// 今の人が、このグループを作った人か（「集まった！」を押せる人）
    var isCreator: Bool {
        group?.createdBy == userName
    }

    /// 今の人が書いたメッセージ（まだなら nil）
    var myMessage: GroupMessage? {
        messages.first { $0.authorName == userName }
    }

    /// メンバーの名前（作った人と、メッセージを書いた人）
    var memberNames: [String] {
        var names: [String] = []
        if let creator = group?.createdBy { names.append(creator) }
        for message in messages where !names.contains(message.authorName) {
            names.append(message.authorName)
        }
        return names
    }

    /// 読み込み直す
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            group = try await service.fetchGroup(id: groupID)
            messages = try await service.fetchMessages(groupID: groupID)
            card = try await service.fetchCard(groupID: groupID)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
