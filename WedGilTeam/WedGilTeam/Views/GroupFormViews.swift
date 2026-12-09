import SwiftUI

/// グループをつくる（名前を入れる）
struct CreateGroupView: View {
    let app: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("グループの名前") {
                    TextField("例：ひまりへ 誕生日おめでとう", text: $name)
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle("グループをつくる")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("やめる") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("つくる") {
                        Task { await create() }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                }
            }
        }
    }

    private func create() async {
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await app.createGroup(name: name)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// コードでグループに参加する
struct JoinGroupView: View {
    let app: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("グループのコード（6文字）") {
                    TextField("例：K7M2QX", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle("コードで参加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("やめる") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("参加する") {
                        Task { await join() }
                    }
                    .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                }
            }
        }
    }

    private func join() async {
        isSaving = true
        defer { isSaving = false }
        do {
            if try await app.joinGroup(code: code) != nil {
                dismiss()
            } else {
                errorMessage = "そのコードのグループは見つからなかったよ"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
