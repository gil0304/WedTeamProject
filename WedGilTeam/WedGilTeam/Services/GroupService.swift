import Foundation

/// グループ・メッセージ・寄せ書きの読み書き（データベースの表とのやりとり）
struct GroupService {
    let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    /// 参加に使う6文字のコード（まぎらわしい文字 0O1IL は入れない）
    static func makeCode() -> String {
        let letters = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in letters.randomElement()! })
    }

    /// グループをつくる
    func createGroup(name: String, creator: String) async throws -> AppGroup {
        let body = try SupabaseClient.encoder.encode(
            NewGroup(name: name, code: Self.makeCode(), createdBy: creator)
        )
        let data = try await client.send(
            "POST",
            path: "rest/v1/groups",
            headers: ["Prefer": "return=representation"],
            body: body
        )
        let rows = try SupabaseClient.decoder.decode([AppGroup].self, from: data)
        guard let group = rows.first else { throw SupabaseError.badResponse }
        return group
    }

    /// コードでグループを探す。なければ nil
    func findGroup(code: String) async throws -> AppGroup? {
        let key = code.trimmingCharacters(in: .whitespaces).uppercased()
        let data = try await client.send(
            "GET",
            path: "rest/v1/groups",
            query: [URLQueryItem(name: "code", value: "eq.\(key)"), URLQueryItem(name: "select", value: "*")]
        )
        return try SupabaseClient.decoder.decode([AppGroup].self, from: data).first
    }

    /// id でグループを読む
    func fetchGroup(id: UUID) async throws -> AppGroup? {
        let data = try await client.send(
            "GET",
            path: "rest/v1/groups",
            query: [URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())"), URLQueryItem(name: "select", value: "*")]
        )
        return try SupabaseClient.decoder.decode([AppGroup].self, from: data).first
    }

    /// グループのメッセージを古い順に読む
    func fetchMessages(groupID: UUID) async throws -> [GroupMessage] {
        let data = try await client.send(
            "GET",
            path: "rest/v1/messages",
            query: [
                URLQueryItem(name: "group_id", value: "eq.\(groupID.uuidString.lowercased())"),
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "order", value: "created_at.asc")
            ]
        )
        return try SupabaseClient.decoder.decode([GroupMessage].self, from: data)
    }

    /// メッセージを保存する。同じ人の分は置き換える（1人1つ）
    func saveMessage(_ message: NewMessage) async throws {
        let body = try SupabaseClient.encoder.encode(message)
        _ = try await client.send(
            "POST",
            path: "rest/v1/messages",
            query: [URLQueryItem(name: "on_conflict", value: "group_id,author_name")],
            headers: ["Prefer": "resolution=merge-duplicates"],
            body: body
        )
    }

    /// 寄せ書きをつくる（作り直しても id は変わらない。NFC に書いた URL が生きたままになる）
    func saveCard(
        groupID: UUID,
        title: String,
        shape: CardShape,
        color: CardColor,
        layout: [MessageLayout]
    ) async throws -> YosegakiCard {
        let body = try SupabaseClient.encoder.encode(
            NewCard(
                groupId: groupID,
                title: title,
                shape: shape.rawValue,
                color: color.rawValue,
                layout: layout
            )
        )
        let data = try await client.send(
            "POST",
            path: "rest/v1/cards",
            query: [URLQueryItem(name: "on_conflict", value: "group_id")],
            headers: ["Prefer": "resolution=merge-duplicates,return=representation"],
            body: body
        )
        let rows = try SupabaseClient.decoder.decode([YosegakiCard].self, from: data)
        guard let card = rows.first else { throw SupabaseError.badResponse }
        return card
    }

    /// グループの寄せ書き（まだなければ nil）
    func fetchCard(groupID: UUID) async throws -> YosegakiCard? {
        let data = try await client.send(
            "GET",
            path: "rest/v1/cards",
            query: [URLQueryItem(name: "group_id", value: "eq.\(groupID.uuidString.lowercased())"), URLQueryItem(name: "select", value: "*")]
        )
        return try SupabaseClient.decoder.decode([YosegakiCard].self, from: data).first
    }
}
