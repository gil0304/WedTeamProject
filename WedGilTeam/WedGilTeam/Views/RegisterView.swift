import SwiftUI

/// はじめの画面：名前を入れて始める（ログインの代わり）
struct RegisterView: View {
    let app: AppViewModel
    @State private var name = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("寄せ書き")
                .font(.largeTitle.bold())
            Text("名前を入れて、はじめよう")
                .foregroundStyle(.secondary)
            TextField("なまえ", text: $name)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 40)
            Button("はじめる") {
                app.register(name: name)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            Spacer()
        }
        .padding()
    }
}
