import CoreNFC
import Foundation

/// NFC の読み書き。
/// 書き込み：カードに「寄せ書きページの URL」を1つ書く。
/// 読み取り：カードから URL を取り出す（もらう側は、そのページを Safari で開く）。
///
/// 注意：NFC は Apple の開発者アカウントの設定（権限・Info の項目）が必要。
/// それが済むまでは、ここで「まだ使えないよ」と返す。
final class NFCService: NSObject, NFCNDEFReaderSessionDelegate {
    enum NFCFlowError: LocalizedError {
        case unavailable
        case notWritable
        case notURL

        var errorDescription: String? {
            switch self {
            case .unavailable: return "この端末では NFC が使えないか、まだ設定がないよ"
            case .notWritable: return "このカードには書けないみたい。別のカードを試してね"
            case .notURL: return "カードに寄せ書きの URL が見つからなかったよ"
            }
        }
    }

    private var session: NFCNDEFReaderSession?
    private var writeURL: URL?
    private var writeDone: ((Result<Void, Error>) -> Void)?
    private var readDone: ((Result<URL, Error>) -> Void)?

    /// URL をカードに書く
    func write(url: URL, completion: @escaping (Result<Void, Error>) -> Void) {
        guard NFCNDEFReaderSession.readingAvailable else {
            completion(.failure(NFCFlowError.unavailable))
            return
        }
        writeURL = url
        writeDone = completion
        let s = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        s.alertMessage = "カードを iPhone の上のほうにかざしてね"
        session = s
        s.begin()
    }

    /// カードを1回読む
    func read(completion: @escaping (Result<URL, Error>) -> Void) {
        guard NFCNDEFReaderSession.readingAvailable else {
            completion(.failure(NFCFlowError.unavailable))
            return
        }
        readDone = completion
        let s = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        s.alertMessage = "カードを iPhone の上のほうにかざしてね"
        session = s
        s.begin()
    }

    // MARK: - NFCNDEFReaderSessionDelegate

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    /// 読み取りのとき
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let url = messages.first?.records.first?.wellKnownTypeURIPayload()
        if let url {
            readDone?(.success(url))
        } else {
            readDone?(.failure(NFCFlowError.notURL))
        }
        readDone = nil
    }

    /// 書き込みのとき（カードを見つけたら、書けるか確かめて書く）
    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first, let url = writeURL else {
            session.invalidate(errorMessage: "書き込みに失敗したよ")
            return
        }
        session.connect(to: tag) { [weak self] error in
            if error != nil {
                session.invalidate(errorMessage: "カードに接続できなかったよ")
                return
            }
            tag.queryNDEFStatus { status, _, error in
                guard error == nil, status == .readWrite,
                      let payload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url) else {
                    session.invalidate(errorMessage: "このカードには書けないみたい")
                    self?.finishWrite(.failure(NFCFlowError.notWritable))
                    return
                }
                tag.writeNDEF(NFCNDEFMessage(records: [payload])) { error in
                    if let error {
                        session.invalidate(errorMessage: "書き込みに失敗したよ")
                        self?.finishWrite(.failure(error))
                    } else {
                        session.alertMessage = "書き込みできたよ！"
                        session.invalidate()
                        self?.finishWrite(.success(()))
                    }
                }
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        // 読み取りの成功と、ユーザーがやめた場合は、ここでは何もしない（すでに完了を返している）
        if let nfcError = error as? NFCReaderError, nfcError.code == .readerSessionInvalidationErrorFirstNDEFTagRead {
            return
        }
        readDone?(.failure(error))
        readDone = nil
        finishWrite(.failure(error))
    }

    private func finishWrite(_ result: Result<Void, Error>) {
        writeDone?(result)
        writeDone = nil
        writeURL = nil
    }
}
