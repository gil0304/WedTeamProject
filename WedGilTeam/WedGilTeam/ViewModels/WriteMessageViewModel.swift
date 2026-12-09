import Foundation
import Observation

/// メッセージを書く画面の状態：文字と音声の入力、送信
@MainActor
@Observable
final class WriteMessageViewModel {
    let groupID: UUID
    var text: String
    var isRecording = false
    var recordingSeconds = 0
    var isSending = false
    var errorMessage: String?
    /// 送れたら true（画面を閉じるための合図）
    var didSend = false

    private let recorder = VoiceRecorder()
    private let service = GroupService()
    private let userName: String
    private var tickTask: Task<Void, Never>?

    init(groupID: UUID, existingText: String?) {
        self.groupID = groupID
        self.text = existingText ?? ""
        self.userName = LocalStore.userName ?? ""
    }

    /// 文字のメッセージを送る（同じ人の分は置き換わる）
    func sendText() async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        await send {
            try await self.service.saveMessage(NewMessage(
                groupId: self.groupID,
                authorName: self.userName,
                kind: "text",
                body: trimmed,
                audioUrl: nil
            ))
        }
    }

    /// 録音を始める（マイクの許可を確かめてから）
    func startRecording() async {
        do {
            try await VoiceRecorder.requestPermission()
            try recorder.start()
            isRecording = true
            recordingSeconds = 0
            tickTask = Task { [weak self] in
                while let self, self.recorder.isRecording, !Task.isCancelled {
                    self.recordingSeconds = self.recorder.currentSeconds
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 録音を止めて、音声をアップロードして送る
    func stopAndSendVoice() async {
        tickTask?.cancel()
        isRecording = false
        do {
            let (fileURL, _) = try recorder.stop()
            let data = try Data(contentsOf: fileURL)
            let fileName = "\(groupID.uuidString.lowercased())-\(UUID().uuidString.lowercased()).m4a"
            await send {
                let audioURL = try await self.service.client.uploadVoice(data, fileName: fileName)
                try await self.service.saveMessage(NewMessage(
                    groupId: self.groupID,
                    authorName: self.userName,
                    kind: "voice",
                    body: nil,
                    audioUrl: audioURL
                ))
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func send(_ work: @escaping () async throws -> Void) async {
        isSending = true
        defer { isSending = false }
        do {
            try await work()
            didSend = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
