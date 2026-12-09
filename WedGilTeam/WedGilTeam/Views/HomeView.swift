import SwiftUI

/// ホーム：自分のグループの一覧。つくる・参加する・もらう（NFC を読む）への入口
struct HomeView: View {
    let app: AppViewModel
    @State private var showCreate = false
    @State private var showJoin = false

    var body: some View {
        List {
            Section {
                if app.myGroups.isEmpty {
                    Text("まだグループがないよ。つくるか、コードで参加してね")
                        .foregroundStyle(.secondary)
                }
                ForEach(app.myGroups) { group in
                    NavigationLink(value: group) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.name).font(.headline)
                            Text("コード: \(group.code)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if let error = app.errorMessage {
                Section {
                    Text(error).foregroundStyle(.red)
                }
            }

            Section {
                NavigationLink {
                    ReceiveView()
                } label: {
                    Label("寄せ書きをもらう（カード をよむ）", systemImage: "wave.3.right")
                }
            }
        }
        .paperBackground()
        .navigationTitle("ホーム")
        .navigationDestination(for: AppGroup.self) { group in
            GroupView(groupID: group.id)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("グループをつくる", systemImage: "plus") { showCreate = true }
                    Button("コードで参加する", systemImage: "person.badge.plus") { showJoin = true }
                    Button("名前を変える", systemImage: "person.crop.circle") { app.changeName() }
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showCreate) {
            CreateGroupView(app: app)
        }
        .sheet(isPresented: $showJoin) {
            JoinGroupView(app: app)
        }
        .task { await app.loadMyGroups() }
    }
}
