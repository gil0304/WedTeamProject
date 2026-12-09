import Foundation

/// この端末に覚えておくこと（名前と、参加したグループ）。
/// ログインはまだないので、「その人」はこの名前で決める。
enum LocalStore {
    private static let nameKey = "userName"
    private static let groupsKey = "joinedGroupIDs"

    /// 登録した名前。まだなら nil
    static var userName: String? {
        get { UserDefaults.standard.string(forKey: nameKey) }
        set { UserDefaults.standard.set(newValue, forKey: nameKey) }
    }

    /// 参加したグループの id 一覧
    static var joinedGroupIDs: [UUID] {
        get {
            let strings = UserDefaults.standard.stringArray(forKey: groupsKey) ?? []
            return strings.compactMap { UUID(uuidString: $0) }
        }
        set {
            UserDefaults.standard.set(newValue.map { $0.uuidString }, forKey: groupsKey)
        }
    }

    /// グループに参加した・作ったことを覚える
    static func remember(groupID: UUID) {
        var ids = joinedGroupIDs
        if !ids.contains(groupID) {
            ids.append(groupID)
            joinedGroupIDs = ids
        }
    }
}
