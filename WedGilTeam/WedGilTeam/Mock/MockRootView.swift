import SwiftUI

/// どの画面を出すかの切り替え、モック表示の帯、開発用メニュー
struct MockRootView: View {
    @Environment(MockStore.self) private var store
    @State private var showDevMenu = false

    var body: some View {
        @Bindable var store = store

        Group {
            switch store.mode {
            case .receiver:
                MockReceiverView()
            case .giver:
                if store.currentUser == nil {
                    MockRegisterView()
                } else {
                    NavigationStack(path: $store.path) {
                        MockHomeView()
                            .navigationDestination(for: MockRoute.self) { route in
                                switch route {
                                case .createGroup:
                                    MockCreateGroupView()
                                case .joinGroup:
                                    MockJoinGroupView()
                                case .group(let id):
                                    MockGroupView(groupID: id)
                                case .writeMessage(let id):
                                    MockWriteMessageView(groupID: id)
                                case .decorate(let id):
                                    MockDecorateView(groupID: id)
                                case .nfcWrite(let id):
                                    MockNFCWriteView(groupID: id)
                                case .done(let id):
                                    MockDoneView(groupID: id)
                                }
                            }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            banner
        }
        .sheet(isPresented: $showDevMenu) {
            MockDevMenuView()
        }
    }

    /// 「モック表示中」の帯
    private var banner: some View {
        HStack(spacing: 8) {
            Image(systemName: "hammer.fill")
            Text("モック表示中")
            if store.mode == .giver, let me = store.currentUser {
                Text("・\(me.name)として")
            }
            Spacer()
            Button("開発用") {
                showDevMenu = true
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .font(.caption)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color.yellow.opacity(0.3))
    }
}

// MARK: - 開発用メニュー

struct MockDevMenuView: View {
    @Environment(MockStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                Section("立場") {
                    Picker("立場", selection: $store.mode) {
                        ForEach(MockStore.Mode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("テストユーザー（タップで切り替え）") {
                    ForEach(store.users) { user in
                        Button {
                            store.signIn(user)
                        } label: {
                            HStack {
                                Text("\(user.icon) \(user.name)")
                                Spacer()
                                if user.id == store.currentUserID {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                    Button("ログアウト（登録画面にもどる）", role: .destructive) {
                        store.signOut()
                    }
                }

                Section("グループのコード") {
                    ForEach(store.groups) { group in
                        HStack {
                            Text(group.name)
                            Spacer()
                            Text(group.code)
                                .font(.body.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("テスト用") {
                    Toggle("NFCの書き込みを失敗させる", isOn: $store.nfcWriteFails)
                    Button("ほかのテストユーザーのメッセージを集める") {
                        store.addTestMessages()
                    }
                }

                Section {
                    Button("モックデータをはじめにもどす", role: .destructive) {
                        store.reset()
                        dismiss()
                    }
                }
            }
            .navigationTitle("開発用メニュー")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    MockRootView()
        .environment(MockStore())
}

#Preview("開発用メニュー") {
    MockDevMenuView()
        .environment(MockStore.preview())
}
