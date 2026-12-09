import SwiftUI

/// S07 寄せ書きをデコる（かたちと色を選ぶ）
struct MockDecorateView: View {
    let groupID: UUID
    @Environment(MockStore.self) private var store

    @State private var style: MockCardStyle = .letter
    @State private var color: MockCardColor = .pink

    var body: some View {
        if let group = store.group(groupID) {
            content(group)
        } else {
            Text("グループが見つからないよ")
        }
    }

    private func content(_ group: MockGroup) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                Picker("かたち", selection: $style) {
                    ForEach(MockCardStyle.allCases) { style in
                        Text(style.rawValue).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 20) {
                    ForEach(MockCardColor.allCases) { option in
                        Button {
                            color = option
                        } label: {
                            Circle()
                                .fill(option.color.opacity(0.6))
                                .frame(width: 44, height: 44)
                                .overlay {
                                    if color == option {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.white)
                                            .bold()
                                    }
                                }
                        }
                        .accessibilityLabel(option.rawValue)
                    }
                }

                MockCardView(group: preview(of: group))

                Button {
                    store.decorate(groupID: group.id, style: style, color: color)
                    store.path.append(.nfcWrite(group.id))
                } label: {
                    Text("これでOK！NFCに書き込む")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
        }
        .navigationTitle("寄せ書きをデコる")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 選んだかたちと色を反映した見本
    private func preview(of group: MockGroup) -> MockGroup {
        var copy = group
        copy.style = style
        copy.color = color
        return copy
    }
}

#Preview {
    let store = MockStore.preview()
    NavigationStack {
        MockDecorateView(groupID: store.groups.last!.id)
    }
    .environment(store)
}
