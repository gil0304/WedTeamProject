import SwiftUI

/// NFC カードに寄せ書きの URL を書く画面（贈る側）
struct NFCWriteView: View {
    let card: YosegakiCard
    @State private var nfc = NFCViewModel()
    @State private var showWebPreview = false
    @State private var messages: [GroupMessage] = []
    @Environment(AppViewModel.self) private var app

    var body: some View {
        VStack(spacing: 24) {
            if messages.isEmpty {
                CardPreviewView(title: card.title, shape: card.cardShape, color: card.cardColor)
                    .padding(.horizontal)
            } else {
                MessageLayoutCanvas(
                    title: card.title,
                    shape: card.cardShape,
                    color: card.cardColor,
                    messages: messages,
                    layouts: card.messageLayouts,
                    selectedMessageID: nil,
                    isEditable: false,
                    onSelect: { _ in },
                    onMove: { _, _, _ in },
                    onResize: { _, _, _ in },
                    onRotate: { _, _ in }
                )
                .padding(.horizontal)
            }

            // 書き込む前に、Web ページがどう見えるかを確かめる
            Button {
                showWebPreview = true
            } label: {
                Text("Webでプレビュー")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(.horizontal)

            Text(nfc.statusText.isEmpty ? "カードを用意して、ボタンを押してね" : nfc.statusText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if nfc.didWrite {
                Text("カードを相手に手渡してね！")
                    .font(.headline)

                Button {
                    app.goHome()
                } label: {
                    Text("ホームに戻る")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
            } else {
                Button {
                    nfc.writeCard(cardID: card.id)
                } label: {
                    Text("カードに刻む")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(nfc.isBusy)
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top)
        .paperBackground()
        .navigationTitle("カード に刻む")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWebPreview) {
            // 寄せ書きの URL を、アプリの中で開く（Render が起きるまで少し待つことがある）
            SafariView(url: SupabaseConfig.cardURL(cardID: card.id))
                .ignoresSafeArea()
        }
        .task {
            messages = (try? await GroupService().fetchMessages(groupID: card.groupId)) ?? []
        }
    }
}
