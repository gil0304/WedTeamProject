import SwiftUI
import UIKit

/// S05 グループの画面（メンバー・コード・メッセージを書く・集まった！）
struct MockGroupView: View {
    let groupID: UUID
    @Environment(MockStore.self) private var store
    @State private var copied = false

    var body: some View {
        if let group = store.group(groupID) {
            content(group)
        } else {
            Text("グループが見つからないよ")
        }
    }

    private func content(_ group: MockGroup) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if !group.isFinished {
                    codeCard(group)
                }
                membersSection(group)
                actions(group)
            }
            .padding()
        }
        .navigationTitle(group.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func codeCard(_ group: MockGroup) -> some View {
        VStack(spacing: 8) {
            Text("参加コード")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(group.code)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
            Text("みんなにこのコードを伝えてね")
                .font(.footnote)
            Button {
                UIPasteboard.general.string = group.code
                copied = true
            } label: {
                Label(copied ? "コピーしたよ" : "コードをコピー", systemImage: "doc.on.doc")
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.pink.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }

    private func membersSection(_ group: MockGroup) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("メンバー（\(group.memberIDs.count)人）")
                .font(.headline)
            ForEach(group.memberIDs, id: \.self) { memberID in
                let written = group.messages.contains { $0.authorID == memberID }
                HStack {
                    Text(store.name(of: memberID))
                    if memberID == group.ownerID {
                        Text("つくった人")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: Capsule())
                    }
                    Spacer()
                    if written {
                        Label("書いた", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else {
                        Text("まだ")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    @ViewBuilder
    private func actions(_ group: MockGroup) -> some View {
        let isOwner = group.ownerID == store.currentUserID

        if !group.isFinished {
            VStack(spacing: 12) {
                Button {
                    store.path.append(.writeMessage(group.id))
                } label: {
                    Label(store.hasWritten(groupID: group.id) ? "メッセージを書き直す" : "メッセージを書く",
                          systemImage: "pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                if isOwner {
                    Button {
                        store.path.append(.decorate(group.id))
                    } label: {
                        Label("集まった！寄せ書きをつくる", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .disabled(group.messages.isEmpty)

                    Text("メッセージが1つ以上あると、おせるよ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("みんなが書けたら、グループをつくった人が寄せ書きにしてくれるよ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            VStack(spacing: 12) {
                MockCardView(group: group)

                if group.isNFCWritten {
                    Label("NFCカードに書き込み済み", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                } else if isOwner {
                    Button {
                        store.path.append(.nfcWrite(group.id))
                    } label: {
                        Label("NFCカードに書き込む", systemImage: "wave.3.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else {
                    Text("グループをつくった人が、NFCカードに書き込むのを待っているよ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview("書いているとき") {
    let store = MockStore.preview()
    NavigationStack {
        MockGroupView(groupID: store.groups.last!.id)
    }
    .environment(store)
}

#Preview("できあがり") {
    let store = MockStore.preview()
    NavigationStack {
        MockGroupView(groupID: store.groups.first!.id)
    }
    .environment(store)
}
