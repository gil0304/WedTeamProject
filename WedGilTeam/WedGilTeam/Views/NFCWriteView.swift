import SwiftUI

/// NFC カードに寄せ書きの URL を書く画面（贈る側）
struct NFCWriteView: View {
    let card: YosegakiCard
    @State private var nfc = NFCViewModel()

    var body: some View {
        VStack(spacing: 24) {
            CardPreviewView(title: card.title, shape: card.cardShape, color: card.cardColor)
                .padding(.horizontal)

            Text(nfc.statusText.isEmpty ? "NFC カードを用意して、書き込むボタンを押してね" : nfc.statusText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if nfc.didWrite {
                Text("カードを相手に手渡してね！")
                    .font(.headline)
            } else {
                Button {
                    nfc.writeCard(cardID: card.id)
                } label: {
                    Text("カードに書き込む")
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
        .navigationTitle("NFC に書く")
        .navigationBarTitleDisplayMode(.inline)
    }
}
