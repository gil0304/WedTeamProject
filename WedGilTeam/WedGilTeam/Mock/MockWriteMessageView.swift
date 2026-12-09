import SwiftUI

/// S06 メッセージを書く（文字／音声）
struct MockWriteMessageView: View {
    let groupID: UUID
    @Environment(MockStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var kind: MockMessageKind = .text
    @State private var text = ""
    @State private var seconds = 0
    @State private var isRecording = false

    private var canSend: Bool {
        switch kind {
        case .text:
            return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .voice:
            return seconds > 0 && !isRecording
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Picker("かたち", selection: $kind) {
                    Text("文字").tag(MockMessageKind.text)
                    Text("音声").tag(MockMessageKind.voice)
                }
                .pickerStyle(.segmented)

                switch kind {
                case .text:
                    textEditor
                case .voice:
                    voiceRecorder
                }

                Button {
                    store.saveMessage(
                        groupID: groupID,
                        kind: kind,
                        text: kind == .text ? text : "",
                        seconds: kind == .voice ? seconds : 0
                    )
                    dismiss()
                } label: {
                    Text("このメッセージを送る")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canSend)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("メッセージを書く")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadMyMessage)
        .task(id: isRecording) {
            // 録音中は 1 秒ごとに秒数を進める（実際には録音しない）
            guard isRecording else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                seconds += 1
            }
        }
    }

    private var textEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("贈る相手へのメッセージ")
                .font(.headline)
            TextEditor(text: $text)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 200)
                .padding(8)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var voiceRecorder: some View {
        VStack(spacing: 16) {
            Button {
                if !isRecording { seconds = 0 }
                isRecording.toggle()
            } label: {
                Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.system(size: 96))
                    .foregroundStyle(isRecording ? Color.red : Color.accentColor)
            }

            Text(mockTimeText(seconds))
                .font(.largeTitle.monospacedDigit())

            Text(voiceHint)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("（モック：実際には録音しません）")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 24)
    }

    private var voiceHint: String {
        if isRecording { return "録音中…もう一度おすと止まるよ" }
        if seconds > 0 { return "録音できたよ。おすと録り直せるよ" }
        return "マイクをおして話してね"
    }

    /// 前に書いたメッセージがあれば、入力欄に出す
    private func loadMyMessage() {
        guard let message = store.myMessage(groupID: groupID) else { return }
        kind = message.kind
        text = message.text
        seconds = message.voiceSeconds
    }
}

#Preview {
    let store = MockStore.preview()
    NavigationStack {
        MockWriteMessageView(groupID: store.groups.last!.id)
    }
    .environment(store)
}
