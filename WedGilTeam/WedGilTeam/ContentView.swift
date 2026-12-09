import SwiftUI

/// 入口（本番）。名前が未登録なら「はじめる」画面、登録済みならホームを出す。
/// モックの画面（Mock/ フォルダ）は見本として残してあり、ここからは使わない。
struct ContentView: View {
    @State private var app = AppViewModel()

    var body: some View {
        if app.userName == nil {
            RegisterView(app: app)
                .tint(AppTheme.rose)
        } else {
            NavigationStack {
                HomeView(app: app)
            }
            // homeResetCount が変わると、この積み重ねを作り直してホームに戻る
            .id(app.homeResetCount)
            .environment(app)
            .tint(AppTheme.rose)
        }
    }
}

#Preview {
    ContentView()
}
