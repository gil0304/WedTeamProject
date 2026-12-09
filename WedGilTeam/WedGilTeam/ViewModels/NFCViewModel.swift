import Foundation
import Observation

/// NFC の画面の状態：書き込み（贈る側）と読み取り（もらう側）
@MainActor
@Observable
final class NFCViewModel {
    var statusText = ""
    var isBusy = false
    var didWrite = false
    /// 読み取れた URL（画面で Safari を開く合図にする）
    var readURL: URL?

    private let nfc = NFCService()

    /// 寄せ書きの URL をカードに書く
    func writeCard(cardID: UUID) {
        isBusy = true
        statusText = "カードを iPhone の上のほうにかざしてね"
        nfc.write(url: SupabaseConfig.cardURL(cardID: cardID)) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isBusy = false
                switch result {
                case .success:
                    self.didWrite = true
                    self.statusText = "書き込みできたよ！カードを渡せば準備完了"
                case .failure(let error):
                    self.statusText = error.localizedDescription
                }
            }
        }
    }

    /// カードを1回読んで、寄せ書きの URL を取り出す
    func readCard() {
        isBusy = true
        statusText = "カードを iPhone の上のほうにかざしてね"
        nfc.read { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isBusy = false
                switch result {
                case .success(let url):
                    self.statusText = "寄せ書きを開くね"
                    self.readURL = url
                case .failure(let error):
                    self.statusText = error.localizedDescription
                }
            }
        }
    }
}
