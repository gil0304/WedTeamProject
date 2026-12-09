import Foundation
import Observation

/// 寄せ書きをデコする画面の状態（かたちと色を選んで、寄せ書きを作る）
@MainActor
@Observable
final class DecorateViewModel {
    let group: AppGroup
    var shape: CardShape
    var color: CardColor
    var isSaving = false
    var errorMessage: String?
    /// 作れた寄せ書き（NFC の書き込み画面へ進む合図にもする）
    var savedCard: YosegakiCard?

    private let service = GroupService()

    init(group: AppGroup, current: YosegakiCard?) {
        self.group = group
        self.shape = current?.cardShape ?? .letter
        self.color = current?.cardColor ?? .pink
    }

    /// 寄せ書きを保存する。「集まった！」はいつでも押せる（作った人だけ）
    func makeCard() async {
        isSaving = true
        defer { isSaving = false }
        do {
            savedCard = try await service.saveCard(
                groupID: group.id,
                title: group.name,
                shape: shape,
                color: color
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
