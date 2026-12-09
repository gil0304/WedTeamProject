import SwiftUI

/// S10 もらう側：NFC カードを読み取って、寄せ書きを見る
/// （本番では Web ページで開く部分。モックではアプリの中の画面で代わりにする）
struct MockReceiverView: View {
    @Environment(MockStore.self) private var store

    private enum Phase {
        case waiting
        case reading
        case shown(UUID)
        case empty
    }

    @State private var phase: Phase = .waiting

    var body: some View {
        switch phase {
        case .waiting:
            waitingView
        case .reading:
            VStack(spacing: 16) {
                ProgressView()
                Text("カードをよみとり中…")
                    .font(.title3.bold())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .shown(let id):
            shownView(groupID: id)
        case .empty:
            VStack(spacing: 20) {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 80))
                    .foregroundStyle(.secondary)
                Text("このカードには、まだ\n寄せ書きが入っていないよ")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                Button("もどる") {
                    phase = .waiting
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var waitingView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 110))
                .foregroundStyle(.pink)

            Text("もらったNFCカードを\niPhoneの上の方にかざしてね")
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            Button {
                scan()
            } label: {
                Text("かざした（モック）")
                    .frame(maxWidth: 240)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Spacer()
        }
        .padding()
    }

    private func shownView(groupID: UUID) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("みんなからの寄せ書きが届いたよ")
                    .font(.headline)

                if let group = store.group(groupID) {
                    MockCardView(group: group)
                }

                Text("（本番では、ここがWebページになります）")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("もう一度かざす") {
                    phase = .waiting
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
    }

    private func scan() {
        phase = .reading
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if let id = store.lastWrittenGroupID, store.group(id) != nil {
                phase = .shown(id)
            } else {
                phase = .empty
            }
        }
    }
}

#Preview {
    MockReceiverView()
        .environment(MockStore())
}
