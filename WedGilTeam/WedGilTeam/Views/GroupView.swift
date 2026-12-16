import AVFoundation
import SwiftUI
import UIKit

/// グループの画面：コード、メンバー、メッセージ。作った人は寄せ書きを作れる
struct GroupView: View {
    @State private var vm: GroupViewModel
    @State private var copiedCode: String?

    init(groupID: UUID) {
        _vm = State(initialValue: GroupViewModel(groupID: groupID))
    }

    var body: some View {
        List {
            if let group = vm.group {
                Section("コード") {
                    HStack {
                        Text(group.code)
                            .font(.title2.monospaced().bold())
                            .textSelection(.enabled)

                        Spacer()

                        Button {
                            UIPasteboard.general.string = group.code
                            copiedCode = group.code
                        } label: {
                            Label(
                                copiedCode == group.code ? "コピー済み" : "コピー",
                                systemImage: copiedCode == group.code ? "checkmark" : "doc.on.doc"
                            )
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Section("メンバー") {
                    ForEach(vm.memberNames, id: \.self) { name in
                        Text(name)
                    }
                }

                Section("メッセージ（\(vm.messages.count)人）") {
                    if vm.messages.isEmpty {
                        Text("まだメッセージがないよ").foregroundStyle(.secondary)
                    }
                    ForEach(vm.messages) { message in
                        MessageRow(message: message)
                    }
                }

                Section {
                    NavigationLink {
                        WriteMessageView(groupID: group.id, existingText: vm.myMessage?.body)
                            .onDisappear { Task { await vm.load() } }
                    } label: {
                        Label(vm.myMessage == nil ? "メッセージを書く" : "メッセージを書きなおす", systemImage: "pencil")
                    }
                }

                if vm.isCreator {
                    Section("作った人だけ") {
                        NavigationLink {
                            DecorateView(group: group, current: vm.card, messages: vm.messages)
                        } label: {
                            Label("寄せ書きを作る", systemImage: "star.fill")
                        }
                        if let card = vm.card {
                            NavigationLink {
                                NFCWriteView(card: card)
                            } label: {
                                Label("カードに刻む", systemImage: "wave.3.right")
                            }
                        }
                    }
                }
            }

            if let error = vm.errorMessage {
                Section { Text(error).foregroundStyle(.red) }
            }
        }
        .paperBackground()
        .navigationTitle(vm.group?.name ?? "グループ")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await vm.load() }
        .onAppear { Task { await vm.load() } }
    }
}

/// メッセージ1件。音声は再生ボタンを出す
private struct MessageRow: View {
    let message: GroupMessage
    @State private var player: AVPlayer?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(message.authorName)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            if message.isVoice {
                Button {
                    if let urlString = message.audioUrl, let url = URL(string: urlString) {
                        player = AVPlayer(url: url)
                        player?.play()
                    }
                } label: {
                    Label("音声を聞く", systemImage: "play.circle.fill")
                }
            } else {
                Text(message.body ?? "")
            }
        }
    }
}
