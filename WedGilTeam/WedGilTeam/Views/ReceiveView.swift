import SwiftUI

/// もらう側：NFC カードを読んで、寄せ書きのページを Safari で開く（Web 連携）
struct ReceiveView: View {
    @State private var nfc = NFCViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.pink)

            Text(nfc.statusText.isEmpty ? "カードを iPhone にかざすと、寄せ書きが開くよ" : nfc.statusText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                nfc.readCard()
            } label: {
                Text("NFC をよみとる")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(nfc.isBusy)
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top, 40)
        .navigationTitle("もらう")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: nfc.readURL) { _, url in
            if let url { openURL(url) }
        }
    }
}
