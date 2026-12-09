import SwiftUI

/// S08 NFC カードに書き込む（モック：ボタンで「かざした」ことにする）
struct MockNFCWriteView: View {
    let groupID: UUID
    @Environment(MockStore.self) private var store

    private enum Phase {
        case waiting
        case writing
        case failed
    }

    @State private var phase: Phase = .waiting

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 110))
                .foregroundStyle(phase == .failed ? Color.red : Color.accentColor)
                .symbolEffect(.pulse, isActive: phase == .writing)

            switch phase {
            case .waiting:
                Text("NFCカードを\niPhoneの上の方にかざしてね")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                Button {
                    write()
                } label: {
                    Text("かざした（モック）")
                        .frame(maxWidth: 240)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

            case .writing:
                Text("書き込み中…カードを動かさないでね")
                    .font(.title3.bold())
                ProgressView()

            case .failed:
                Text("うまく書き込めなかったよ。\nもう一度かざしてみよう")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                Button {
                    write()
                } label: {
                    Text("もう一度")
                        .frame(maxWidth: 240)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Spacer()
        }
        .padding()
        .navigationTitle("NFCに書き込む")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func write() {
        phase = .writing
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if store.writeNFC(groupID: groupID) {
                store.path = [.group(groupID), .done(groupID)]
            } else {
                phase = .failed
            }
        }
    }
}

/// S09 書き込み完了
struct MockDoneView: View {
    let groupID: UUID
    @Environment(MockStore.self) private var store

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 90))
                .foregroundStyle(.green)

            Text("書き込み完了！")
                .font(.title.bold())

            if let group = store.group(groupID) {
                Text(group.name)
                    .font(.headline)
            }

            Text("NFCカードを、贈る相手に手渡そう。\nもらった人は、カードをかざすと\nいつでも寄せ書きを見返せるよ。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button {
                store.path = []
            } label: {
                Text("ホームにもどる")
                    .frame(maxWidth: 240)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Spacer()
        }
        .padding()
        .navigationBarBackButtonHidden(true)
    }
}

#Preview("NFCに書き込む") {
    let store = MockStore.preview()
    NavigationStack {
        MockNFCWriteView(groupID: store.groups.last!.id)
    }
    .environment(store)
}

#Preview("書き込み完了") {
    let store = MockStore.preview()
    NavigationStack {
        MockDoneView(groupID: store.groups.first!.id)
    }
    .environment(store)
}
