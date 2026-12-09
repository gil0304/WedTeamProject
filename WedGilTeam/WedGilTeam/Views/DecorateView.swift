import SwiftUI

/// 寄せ書きをデコする画面：かたちと色を選んで「これでOK！」
struct DecorateView: View {
    @State private var vm: DecorateViewModel

    init(group: AppGroup, current: YosegakiCard?) {
        _vm = State(initialValue: DecorateViewModel(group: group, current: current))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                CardPreviewView(title: vm.group.name, shape: vm.shape, color: vm.color)

                VStack(alignment: .leading, spacing: 12) {
                    Text("かたち").font(.headline)
                    Picker("かたち", selection: $vm.shape) {
                        ForEach(CardShape.allCases) { shape in
                            Text(shape.title).tag(shape)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("色").font(.headline)
                    Picker("色", selection: $vm.color) {
                        ForEach(CardColor.allCases) { color in
                            Text(color.title).tag(color)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if let error = vm.errorMessage {
                    Text(error).foregroundStyle(.red)
                }

                Button {
                    Task { await vm.makeCard() }
                } label: {
                    Text(vm.isSaving ? "つくっています…" : "これでOK！")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(vm.isSaving)
            }
            .padding()
        }
        .paperBackground()
        .navigationTitle("寄せ書きをデコる")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $vm.savedCard) { card in
            NFCWriteView(card: card)
        }
    }
}
