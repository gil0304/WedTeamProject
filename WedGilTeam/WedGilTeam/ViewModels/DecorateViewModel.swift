import Foundation
import Observation

/// 寄せ書きをデコする画面の状態（形・色・メッセージの配置を決める）
@MainActor
@Observable
final class DecorateViewModel {
    let group: AppGroup
    let messages: [GroupMessage]
    var shape: CardShape
    var color: CardColor
    var layouts: [MessageLayout]
    var selectedMessageID: UUID?
    var isSaving = false
    var errorMessage: String?
    /// 作れた寄せ書き（NFC の書き込み画面へ進む合図にもする）
    var savedCard: YosegakiCard?

    private let service = GroupService()

    init(group: AppGroup, current: YosegakiCard?, messages: [GroupMessage]) {
        self.group = group
        self.messages = messages
        self.shape = current?.cardShape ?? .letter
        self.color = current?.cardColor ?? .pink

        let savedLayouts = Dictionary(
            uniqueKeysWithValues: (current?.messageLayouts ?? []).map { ($0.messageId, $0) }
        )
        self.layouts = messages.enumerated().map { index, message in
            savedLayouts[message.id] ?? Self.defaultLayout(
                messageID: message.id,
                index: index,
                count: messages.count
            )
        }
        self.selectedMessageID = messages.first?.id
    }

    var selectedMessage: GroupMessage? {
        guard let selectedMessageID else { return nil }
        return messages.first { $0.id == selectedMessageID }
    }

    var selectedLayout: MessageLayout? {
        guard let selectedMessageID else { return nil }
        return layouts.first { $0.messageId == selectedMessageID }
    }

    func select(_ messageID: UUID) {
        selectedMessageID = messageID
    }

    func updateLayout(_ messageID: UUID, change: (inout MessageLayout) -> Void) {
        guard let index = layouts.firstIndex(where: { $0.messageId == messageID }) else { return }
        change(&layouts[index])
    }

    func updateSelected(change: (inout MessageLayout) -> Void) {
        guard let selectedMessageID else { return }
        updateLayout(selectedMessageID, change: change)
    }

    private static func defaultLayout(messageID: UUID, index: Int, count: Int) -> MessageLayout {
        let columnCount = count == 1 ? 1 : 2
        let rowCount = max(1, Int(ceil(Double(count) / Double(columnCount))))
        let column = index % columnCount
        let row = index / columnCount
        let x = columnCount == 1 ? 0.5 : (column == 0 ? 0.28 : 0.72)
        let y = Double(row + 1) / Double(rowCount + 1)

        return MessageLayout(
            messageId: messageID,
            x: x,
            y: y,
            width: columnCount == 1 ? 0.68 : 0.40,
            height: 0.18,
            rotation: index.isMultiple(of: 2) ? -2 : 2,
            textColor: .ink,
            stickyColor: StickyNoteColor.allCases[index % StickyNoteColor.allCases.count],
            stickyShape: .square
        )
    }

    /// 寄せ書きと、各メッセージの見た目・配置をまとめて保存する
    func makeCard() async {
        isSaving = true
        defer { isSaving = false }
        do {
            savedCard = try await service.saveCard(
                groupID: group.id,
                title: group.name,
                shape: shape,
                color: color,
                layout: layouts
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
