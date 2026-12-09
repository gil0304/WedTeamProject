import SwiftUI

/// 集めたメッセージを寄せ書きの形で見せる部品（デコの画面・できあがり・もらう側で使う）
struct MockCardView: View {
    let group: MockGroup
    @Environment(MockStore.self) private var store

    var body: some View {
        VStack(spacing: 16) {
            Text(group.name)
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            switch group.style {
            case .letter:
                letter
            case .board:
                board
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(group.color.color.opacity(0.18), in: RoundedRectangle(cornerRadius: 20))
    }

    /// 手紙：便せんに 1 通ずつ並べる
    private var letter: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(group.messages) { message in
                MockMessageBody(message: message, authorName: store.name(of: message.authorID))
                if message.id != group.messages.last?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
    }

    /// 色紙：カードを 2 列に少しずつ傾けて並べる
    private var board: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(Array(group.messages.enumerated()), id: \.element.id) { index, message in
                MockMessageBody(message: message, authorName: store.name(of: message.authorID))
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                    .background(group.color.color.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -1.5 : 1.5))
            }
        }
        .padding(.vertical, 4)
    }
}

/// 1 つ分のメッセージ（文字なら本文、音声なら再生ボタン）
struct MockMessageBody: View {
    let message: MockMessage
    let authorName: String
    @State private var isPlaying = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch message.kind {
            case .text:
                Text(message.text)
                    .font(.body)
            case .voice:
                Button {
                    isPlaying.toggle()
                } label: {
                    HStack {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title)
                        Text(isPlaying ? "再生中…" : "音声メッセージ")
                        Text(mockTimeText(message.voiceSeconds))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            Text("― \(authorName)")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

#Preview("手紙") {
    let store = MockStore()
    ScrollView {
        MockCardView(group: store.groups[0])
            .padding()
    }
    .environment(store)
}

/// プレビュー用：できあがりのグループの、かたちと色だけを変えたもの
private func mockSampleGroup(_ store: MockStore, style: MockCardStyle, color: MockCardColor) -> MockGroup {
    var group = store.groups[0]
    group.style = style
    group.color = color
    return group
}

#Preview("色紙") {
    let store = MockStore()
    ScrollView {
        MockCardView(group: mockSampleGroup(store, style: .board, color: .blue))
            .padding()
    }
    .environment(store)
}
