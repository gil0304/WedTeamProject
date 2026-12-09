import Foundation

/// Supabase の設定がない・通信に失敗したときのエラー
enum SupabaseError: LocalizedError {
    case notConfigured
    case badResponse
    case server(status: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "まだ Supabase の設定がないよ（SupabaseConfig.swift に URL とキーを入れてね）"
        case .badResponse:
            return "サーバーから正しい答えがもらえなかったよ"
        case .server(let status, let message):
            return "サーバーでエラー（\(status)）: \(message)"
        }
    }
}

/// Supabase の REST API を呼ぶ係。SDK は使わず URLSession で直接呼ぶ。
/// （SDK を入れると Xcode の設定を変えることになるため）
struct SupabaseClient {
    /// 1つの JSON の名前（camelCase）と、データベースの名前（snake_case）を自動でつなぐ
    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    /// 設定の値から作る。設定がまだなら通信のときにエラーになる
    static let shared = SupabaseClient()

    private let projectURLString: String
    private let anonKey: String

    init(projectURLString: String = SupabaseConfig.projectURLString, anonKey: String = SupabaseConfig.anonKey) {
        self.projectURLString = projectURLString
        self.anonKey = anonKey
    }

    /// 1回の通信。成功したら本文を返す
    func send(
        _ method: String,
        path: String,
        query: [URLQueryItem] = [],
        headers: [String: String] = [:],
        body: Data? = nil,
        contentType: String = "application/json"
    ) async throws -> Data {
        guard SupabaseConfig.isConfigured, let base = URL(string: projectURLString) else {
            throw SupabaseError.notConfigured
        }

        var components = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        components?.queryItems = query.isEmpty ? nil : query
        guard let url = components?.url else { throw SupabaseError.badResponse }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw SupabaseError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw SupabaseError.server(status: http.statusCode, message: String(data: data, encoding: .utf8) ?? "")
        }
        return data
    }

    /// 音声ファイルを Storage（保存場所）にアップロードして、公開 URL を返す
    func uploadVoice(_ data: Data, fileName: String) async throws -> String {
        _ = try await send(
            "POST",
            path: "storage/v1/object/voices/\(fileName)",
            body: data,
            contentType: "audio/m4a"
        )
        guard let base = URL(string: projectURLString) else { throw SupabaseError.notConfigured }
        return base.appendingPathComponent("storage/v1/object/public/voices/\(fileName)").absoluteString
    }
}
