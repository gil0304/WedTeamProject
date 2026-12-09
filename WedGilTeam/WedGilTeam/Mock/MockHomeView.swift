import SwiftUI

/// S02 ホーム（グループ一覧）
struct MockHomeView: View {
    @Environment(MockStore.self) private var store

    var body: some View {
        List {
            Section {
                NavigationLink(value: MockRoute.createGroup) {
                    Label("グループをつくる", systemImage: "plus.circle.fill")
                }
                NavigationLink(value: MockRoute.joinGroup) {
                    Label("コードで参加する", systemImage: "number.circle.fill")
                }
            }

            Section("わたしのグループ") {
                if store.myGroups.isEmpty {
                    Text("まだグループがないよ。つくるか、コードで参加してね。")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.myGroups) { group in
                    NavigationLink(value: MockRoute.group(group.id)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.name)
                                .font(.headline)
                            Text(group.statusText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("ホーム")
    }
}

/// S03 グループをつくる
struct MockCreateGroupView: View {
    @Environment(MockStore.self) private var store
    @State private var name = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        Form {
            Section {
                TextField("グループの名前", text: $name)
            } header: {
                Text("グループの名前")
            } footer: {
                Text("例：ひまりへ 誕生日おめでとう")
            }

            Section {
                Button("つくる") {
                    if let id = store.createGroup(name: trimmedName) {
                        store.path = [.group(id)]
                    }
                }
                .disabled(trimmedName.isEmpty)
            }
        }
        .navigationTitle("グループをつくる")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// S04 コードで参加する
struct MockJoinGroupView: View {
    @Environment(MockStore.self) private var store
    @State private var code = ""
    @State private var notFound = false

    var body: some View {
        Form {
            Section {
                TextField("コード（例：K7M2QX）", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            } header: {
                Text("参加コード")
            } footer: {
                if notFound {
                    Text("そのコードのグループが見つからないよ。もう一度たしかめてね。")
                        .foregroundStyle(.red)
                } else {
                    Text("コードは、グループをつくった人に聞いてね。")
                }
            }

            Section {
                Button("参加する") {
                    if let id = store.joinGroup(code: code) {
                        store.path = [.group(id)]
                    } else {
                        notFound = true
                    }
                }
                .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .navigationTitle("コードで参加")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("ホーム") {
    NavigationStack {
        MockHomeView()
    }
    .environment(MockStore.preview())
}

#Preview("グループをつくる") {
    NavigationStack {
        MockCreateGroupView()
    }
    .environment(MockStore.preview())
}

#Preview("コードで参加") {
    NavigationStack {
        MockJoinGroupView()
    }
    .environment(MockStore.preview())
}
