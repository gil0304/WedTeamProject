import SwiftUI

extension CardColor {
    /// 画面に出す色
    var swiftUIColor: Color {
        switch self {
        case .pink: return .pink
        case .yellow: return .orange
        case .blue: return .blue
        case .green: return .green
        }
    }
}

/// 寄せ書きの見本（かたちと色と題名）
struct CardPreviewView: View {
    let title: String
    let shape: CardShape
    let color: CardColor

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: shape == .letter ? "envelope.fill" : "rectangle.fill")
                .font(.largeTitle)
                .foregroundStyle(color.swiftUIColor)
            Text(title)
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text(shape.title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(color.swiftUIColor.opacity(0.15))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(color.swiftUIColor, lineWidth: 2)
        )
    }
}
