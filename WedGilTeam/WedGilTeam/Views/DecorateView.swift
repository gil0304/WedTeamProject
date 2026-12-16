import SwiftUI

/// 寄せ書きをデコする画面：形・色と、各メッセージの見た目・配置を決める
struct DecorateView: View {
    @State private var vm: DecorateViewModel

    init(group: AppGroup, current: YosegakiCard?, messages: [GroupMessage]) {
        _vm = State(initialValue: DecorateViewModel(group: group, current: current, messages: messages))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                MessageLayoutCanvas(
                    title: vm.group.name,
                    shape: vm.shape,
                    color: vm.color,
                    messages: vm.messages,
                    layouts: vm.layouts,
                    selectedMessageID: vm.selectedMessageID,
                    isEditable: true,
                    onSelect: { vm.select($0) },
                    onMove: { messageID, x, y in
                        vm.select(messageID)
                        vm.updateLayout(messageID) { layout in
                            layout.x = x
                            layout.y = y
                        }
                    },
                    onResize: { messageID, width, height in
                        vm.updateLayout(messageID) {
                            $0.width = width
                            $0.height = height
                        }
                    },
                    onRotate: { messageID, rotation in
                        vm.updateLayout(messageID) { $0.rotation = rotation }
                    }
                )

                Text("文字の範囲をドラッグして移動、上の丸い矢印で回転、右下の矢印で縦横の大きさを変えられるよ")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                messageSelector

                if vm.selectedLayout != nil {
                    selectedMessageControls
                }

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

    private var messageSelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("編集するメッセージ").font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(vm.messages) { message in
                        Button {
                            vm.select(message.id)
                        } label: {
                            Label(
                                message.authorName,
                                systemImage: message.isVoice ? "waveform" : "text.bubble"
                            )
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .background(
                            vm.selectedMessageID == message.id ? AppTheme.rose.opacity(0.18) : Color.secondary.opacity(0.10),
                            in: Capsule()
                        )
                        .overlay {
                            if vm.selectedMessageID == message.id {
                                Capsule().stroke(AppTheme.rose, lineWidth: 1.5)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var selectedMessageControls: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let message = vm.selectedMessage {
                Text("\(message.authorName)さんの見た目")
                    .font(.headline)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("文字の色")
                HStack(spacing: 14) {
                    ForEach(MessageTextColor.allCases) { textColor in
                        Button {
                            vm.updateSelected { $0.textColor = textColor }
                        } label: {
                            Circle()
                                .fill(textColor.swiftUIColor)
                                .frame(width: 30, height: 30)
                                .overlay {
                                    if vm.selectedLayout?.textColor == textColor {
                                        Circle().stroke(.primary, lineWidth: 3).padding(-4)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(textColor.title)
                    }
                }
            }

            if vm.shape == .card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("付箋のかたち")
                    HStack(spacing: 10) {
                        ForEach(StickyNoteShape.allCases) { stickyShape in
                            Button {
                                vm.updateSelected { $0.stickyShape = stickyShape }
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: stickyShape.systemImage)
                                        .font(.title3)
                                    Text(stickyShape.title)
                                        .font(.caption2)
                                }
                                .foregroundStyle(
                                    vm.selectedLayout?.noteShape == stickyShape ? Color.white : Color.primary
                                )
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(
                                    vm.selectedLayout?.noteShape == stickyShape
                                        ? AppTheme.rose
                                        : Color.secondary.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(stickyShape.title)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("付箋の色")
                    HStack(spacing: 14) {
                        ForEach(StickyNoteColor.allCases) { stickyColor in
                            Button {
                                vm.updateSelected { $0.stickyColor = stickyColor }
                            } label: {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(stickyColor.swiftUIColor)
                                    .frame(width: 34, height: 34)
                                    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                    .overlay {
                                        if vm.selectedLayout?.stickyColor == stickyColor {
                                            RoundedRectangle(cornerRadius: 5)
                                                .stroke(.primary, lineWidth: 3)
                                                .padding(-4)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(stickyColor.title)
                        }
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
    }
}
