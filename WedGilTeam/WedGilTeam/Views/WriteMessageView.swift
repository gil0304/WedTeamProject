import SwiftUI

/// メッセージを書く画面：文字か音声で書く
struct WriteMessageView: View {
    @State private var vm: WriteMessageViewModel
    @State private var inputKind: InputKind = .text
    @Environment(\.dismiss) private var dismiss

    enum InputKind: String, CaseIterable, Identifiable {
        case text = "文字"
        case voice = "音声"
        var id: String { rawValue }
    }

    init(groupID: UUID, existingText: String?) {
        _vm = State(initialValue: WriteMessageViewModel(groupID: groupID, existingText: existingText))
    }

    var body: some View {
        Form {
            Section {
                Picker("書き方", selection: $inputKind) {
                    ForEach(InputKind.allCases) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            }

            switch inputKind {
            case .text:
                Section("メッセージ") {
                    TextEditor(text: $vm.text)
                        .frame(minHeight: 160)
                }
                Section {
                    Button {
                        Task {
                            await vm.sendText()
                            if vm.didSend { dismiss() }
                        }
                    } label: {
                        Text("送る").frame(maxWidth: .infinity)
                    }
                    .disabled(vm.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isSending)
                }

            case .voice:
                Section("音声メッセージ") {
                    if vm.isRecording {
                        Text("録音中…  \(String(format: "%d:%02d", vm.recordingSeconds / 60, vm.recordingSeconds % 60))")
                            .monospacedDigit()
                        Button("止めて送る", role: .destructive) {
                            Task {
                                await vm.stopAndSendVoice()
                                if vm.didSend { dismiss() }
                            }
                        }
                    } else {
                        Button("録音する") {
                            Task { await vm.startRecording() }
                        }
                        .disabled(vm.isSending)
                    }
                }
            }

            if vm.isSending {
                Section { ProgressView("送っています…") }
            }
            if let error = vm.errorMessage {
                Section { Text(error).foregroundStyle(.red) }
            }
        }
        .navigationTitle("メッセージを書く")
        .navigationBarTitleDisplayMode(.inline)
    }
}
