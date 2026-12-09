import SafariServices
import SwiftUI

/// アプリの中で Web ページを開く部品（SFSafariViewController のラッパー）
/// NFC に書く前に、寄せ書きの Web ページがどう見えるかを確かめるために使う
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
