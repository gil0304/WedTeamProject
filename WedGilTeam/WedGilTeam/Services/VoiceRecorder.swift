import AVFoundation
import Foundation

/// 音声メッセージの録音。録った音は一時ファイルに保存する。
final class VoiceRecorder {
    enum RecorderError: LocalizedError {
        case micNotSet
        case permissionDenied
        case notRecording

        var errorDescription: String? {
            switch self {
            case .micNotSet: return "マイクの設定がまだないよ（Xcode の設定が必要）"
            case .permissionDenied: return "マイクの使用を許可してね（設定アプリから）"
            case .notRecording: return "録音できていなかったよ"
            }
        }
    }

    private var recorder: AVAudioRecorder?
    private var fileURL: URL?

    /// マイクの使用を頼む。Info の説明文が無いとアプリが落ちるので、先に確かめる
    static func requestPermission() async throws {
        guard Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil else {
            throw RecorderError.micNotSet
        }
        let granted = await AVAudioApplication.requestRecordPermission()
        if !granted { throw RecorderError.permissionDenied }
    }

    func start() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default)
        try session.setActive(true)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("voice-\(UUID().uuidString).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        let r = try AVAudioRecorder(url: url, settings: settings)
        r.record()
        recorder = r
        fileURL = url
    }

    /// 録音を止める。ファイルの場所と、長さ（秒）を返す
    func stop() throws -> (url: URL, seconds: Int) {
        guard let recorder, let fileURL else { throw RecorderError.notRecording }
        let seconds = Int(recorder.currentTime.rounded())
        recorder.stop()
        self.recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        return (fileURL, max(seconds, 1))
    }

    var isRecording: Bool { recorder?.isRecording ?? false }

    /// 録音の途中の秒数
    var currentSeconds: Int { Int(recorder?.currentTime.rounded() ?? 0) }
}
