import SwiftUI

/// S01 ユーザー登録
struct MockRegisterView: View {
    @Environment(MockStore.self) private var store
    @State private var name = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "envelope.open.fill")
                .font(.system(size: 64))
                .foregroundStyle(.pink)

            Text("みんなのメッセージを集めて、\nNFCカードで贈ろう")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            TextField("あなたの名前", text: $name)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .padding(.horizontal, 32)

            Button {
                store.register(name: trimmedName)
            } label: {
                Text("はじめる")
                    .frame(maxWidth: 240)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(trimmedName.isEmpty)

            Spacer()
        }
        .padding()
    }
}

#Preview {
    MockRegisterView()
        .environment(MockStore())
}
