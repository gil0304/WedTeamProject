import Foundation

/// Supabase（データベース）と Web の場所の設定。
/// 値は Supabase のダッシュボードの「Project Settings → API」で確認する。
/// キーは会話やチャットに貼らない。値を入れるのはメンターと一緒に行う。
/// 入れるまでは、アプリに「まだ設定がないよ」と出る。
enum SupabaseConfig {
    /// Project URL（例: https://abcdxyz.supabase.co）
    static let projectURLString = "https://ztirwujjvopsvgcdqejz.supabase.co"
    /// anon（公開）キー。ログインなしで読み書きするための鍵
    static let anonKey = "sb_publishable_OLA7X6YGzlIEb4F-tNxRhg_wLA5u8cy"

    /// 寄せ書きの Web ページの場所（NFC カードに書く URL の前半）。Render にデプロイした Web
    static let webBaseURLString = "https://wedteamproject.onrender.com"
    /// 寄せ書きのページに出すアプリの URL（デモ用）
    static let appDemoURLString = "https://example.com/yosegaki-app"

    /// URL と鍵が入っているか
    static var isConfigured: Bool {
        !projectURLString.contains("YOUR-") && !anonKey.contains("YOUR-")
    }

    /// NFC に書く寄せ書きページの URL（例: https://example.com/yosegaki/cards/<id>）
    static func cardURL(cardID: UUID) -> URL {
        URL(string: "\(webBaseURLString)/cards/\(cardID.uuidString.lowercased())")!
    }
}
