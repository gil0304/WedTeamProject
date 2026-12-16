import SwiftUI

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

/// メッセージを自由に並べる寄せ書きキャンバス。
/// x・y を割合で扱うので、保存した値をWebでも同じように使える。
struct MessageLayoutCanvas: View {
    @State private var activeMoveID: UUID?
    @State private var moveStart = CGPoint.zero
    @State private var activeResizeID: UUID?
    @State private var resizeStartWidth = 0.4
    @State private var resizeStartHeight = 0.18
    @State private var resizeStartRotation = 0.0
    @State private var activeRotationID: UUID?
    @State private var rotationStartPointer = 0.0
    @State private var rotationStartValue = 0.0

    let title: String
    let shape: CardShape
    let color: CardColor
    let messages: [GroupMessage]
    let layouts: [MessageLayout]
    let selectedMessageID: UUID?
    let isEditable: Bool
    let onSelect: (UUID) -> Void
    let onMove: (UUID, Double, Double) -> Void
    let onResize: (UUID, Double, Double) -> Void
    let onRotate: (UUID, Double) -> Void

    private var canvasHeight: CGFloat {
        let rows = max(1, Int(ceil(Double(messages.count) / 2)))
        return max(430, CGFloat(rows * 200 + 80))
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                canvasBackground

                Text(title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 24)
                    .position(x: proxy.size.width / 2, y: 30)

                ForEach(messages) { message in
                    if let layout = layouts.first(where: { $0.messageId == message.id }) {
                        let itemWidth = max(90, proxy.size.width * layout.width)
                        let itemHeight = max(50, proxy.size.height * layout.layoutHeight)
                        let itemX = clamped(layout.x) * proxy.size.width
                        let itemY = 52 + clamped(layout.y) * (proxy.size.height - 68)

                        MessageLayoutItem(
                            message: message,
                            layout: layout,
                            shape: shape,
                            usesCompactText: messages.count > 6,
                            isSelected: selectedMessageID == message.id,
                            fixedHeight: itemHeight
                        )
                        .frame(width: itemWidth)
                        .contentShape(Rectangle())
                        .gesture(
                            moveGesture(
                                messageID: message.id,
                                startX: itemX,
                                startY: itemY,
                                canvasWidth: proxy.size.width,
                                canvasHeight: proxy.size.height
                            )
                        )
                        .overlay(alignment: .top) {
                            if isEditable && selectedMessageID == message.id {
                                VStack(spacing: 0) {
                                    editorHandle(systemImage: "arrow.clockwise")
                                        .rotationEffect(.degrees(-layout.rotation))
                                        .highPriorityGesture(
                                            rotationGesture(
                                                messageID: message.id,
                                                centerX: itemX,
                                                centerY: itemY,
                                                currentRotation: layout.rotation
                                            )
                                        )
                                        .accessibilityLabel("押しながらドラッグして回転")
                                    Rectangle()
                                        .fill(AppTheme.rose)
                                        .frame(width: 2, height: 18)
                                        .allowsHitTesting(false)
                                }
                                .offset(y: -62)
                            }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            if isEditable && selectedMessageID == message.id {
                                editorHandle(systemImage: "arrow.up.left.and.arrow.down.right")
                                    .rotationEffect(.degrees(-layout.rotation))
                                    .offset(x: 22, y: 22)
                                    .highPriorityGesture(
                                        resizeGesture(
                                            messageID: message.id,
                                            currentWidth: layout.width,
                                            currentHeight: layout.layoutHeight,
                                            rotation: layout.rotation,
                                            canvasWidth: proxy.size.width,
                                            canvasHeight: proxy.size.height
                                        )
                                    )
                                    .accessibilityLabel("ドラッグして縦横の大きさを変更")
                            }
                        }
                        .rotationEffect(.degrees(layout.rotation))
                        .position(x: itemX, y: itemY)
                        .onTapGesture { onSelect(message.id) }
                    }
                }

                if messages.isEmpty {
                    ContentUnavailableView(
                        "メッセージがまだないよ",
                        systemImage: "text.bubble",
                        description: Text("先にメッセージを集めてね")
                    )
                }
            }
            .coordinateSpace(name: "messageCanvas")
        }
        .frame(height: canvasHeight)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(color.swiftUIColor, lineWidth: 2)
        }
    }

    @ViewBuilder
    private var canvasBackground: some View {
        switch shape {
        case .letter:
            Color.white
        case .card:
            color.swiftUIColor.opacity(0.14)
        }
    }

    private func clamped(_ value: Double) -> Double {
        min(max(value, 0.08), 0.92)
    }

    private func editorHandle(systemImage: String) -> some View {
        ZStack {
            Circle()
                .fill(AppTheme.rose)
                .frame(width: 30, height: 30)
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
            Image(systemName: systemImage)
                .font(.caption.bold())
                .foregroundStyle(.white)
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
    }

    private func moveGesture(
        messageID: UUID,
        startX: CGFloat,
        startY: CGFloat,
        canvasWidth: CGFloat,
        canvasHeight: CGFloat
    ) -> some Gesture {
        DragGesture(coordinateSpace: .named("messageCanvas"))
            .onChanged { value in
                guard isEditable else { return }
                if activeMoveID != messageID {
                    activeMoveID = messageID
                    moveStart = CGPoint(x: startX, y: startY)
                    onSelect(messageID)
                }

                let movedX = moveStart.x + value.translation.width
                let movedY = moveStart.y + value.translation.height
                let x = clamped(movedX / canvasWidth)
                let y = clamped((movedY - 52) / (canvasHeight - 68))
                onMove(messageID, x, y)
            }
            .onEnded { _ in
                if activeMoveID == messageID { activeMoveID = nil }
            }
    }

    private func resizeGesture(
        messageID: UUID,
        currentWidth: Double,
        currentHeight: Double,
        rotation: Double,
        canvasWidth: CGFloat,
        canvasHeight: CGFloat
    ) -> some Gesture {
        DragGesture(coordinateSpace: .named("messageCanvas"))
            .onChanged { value in
                guard isEditable else { return }
                if activeResizeID != messageID {
                    activeResizeID = messageID
                    resizeStartWidth = currentWidth
                    resizeStartHeight = currentHeight
                    resizeStartRotation = rotation
                }

                let dx = Double(value.translation.width)
                let dy = Double(value.translation.height)
                let radians = resizeStartRotation * .pi / 180
                let localX = dx * cos(radians) + dy * sin(radians)
                let localY = -dx * sin(radians) + dy * cos(radians)
                let width = resizeStartWidth + localX * 2 / Double(canvasWidth)
                let height = resizeStartHeight + localY * 2 / Double(canvasHeight)
                let minimumHeight = 50 / Double(canvasHeight)
                onResize(
                    messageID,
                    min(max(width, 0.25), 0.82),
                    min(max(height, minimumHeight), 0.80)
                )
            }
            .onEnded { _ in
                if activeResizeID == messageID { activeResizeID = nil }
            }
    }

    private func rotationGesture(
        messageID: UUID,
        centerX: CGFloat,
        centerY: CGFloat,
        currentRotation: Double
    ) -> some Gesture {
        DragGesture(coordinateSpace: .named("messageCanvas"))
            .onChanged { value in
                guard isEditable else { return }
                let dx = Double(value.location.x - centerX)
                let dy = Double(value.location.y - centerY)
                let pointer = atan2(dy, dx) * 180 / .pi

                if activeRotationID != messageID {
                    activeRotationID = messageID
                    rotationStartPointer = pointer
                    rotationStartValue = currentRotation
                }

                let delta = normalizedDegrees(pointer - rotationStartPointer)
                onRotate(messageID, normalizedDegrees(rotationStartValue + delta))
            }
            .onEnded { _ in
                if activeRotationID == messageID { activeRotationID = nil }
            }
    }

    private func normalizedDegrees(_ degrees: Double) -> Double {
        var result = degrees.truncatingRemainder(dividingBy: 360)
        if result > 180 { result -= 360 }
        if result < -180 { result += 360 }
        return result
    }
}

private struct MessageLayoutItem: View {
    let message: GroupMessage
    let layout: MessageLayout
    let shape: CardShape
    let usesCompactText: Bool
    let isSelected: Bool
    let fixedHeight: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if message.isVoice {
                Label("音声メッセージ", systemImage: "play.circle.fill")
                    .font(.callout.bold())
                    .foregroundStyle(layout.textColor.swiftUIColor)
            } else {
                Text(message.body ?? "")
                    .font(messageFont)
                    .foregroundStyle(layout.textColor.swiftUIColor)
                    .multilineTextAlignment(.leading)
            }

            Text("— \(message.authorName)")
                .font(authorFont)
                .foregroundStyle(layout.textColor.swiftUIColor.opacity(0.75))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(itemPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .frame(height: fixedHeight)
        .clipped()
        .background {
            if usesBackground {
                if shape == .card {
                    StickyNoteBackground(
                        noteShape: layout.noteShape,
                        color: layout.stickyColor.swiftUIColor
                    )
                    .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
                }
            }
        }
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 7)
                    .stroke(AppTheme.rose, style: StrokeStyle(lineWidth: 2, dash: [5]))
            }
        }
    }

    /// 手紙の文字メッセージは背景なし。音声だけは再生部品だと分かる白いカードにする。
    private var usesBackground: Bool {
        shape == .card || message.isVoice
    }

    private var itemPadding: CGFloat {
        guard shape == .card else { return message.isVoice ? 10 : 4 }
        return layout.noteShape == .square ? 10 : 22
    }

    private var messageFont: Font {
        if shape == .letter {
            return .custom("Klee", size: scaledTextSize, relativeTo: .body)
        }
        return .system(size: scaledTextSize)
    }

    private var authorFont: Font {
        if shape == .letter {
            return .custom("Klee", size: max(10, scaledTextSize * 0.68), relativeTo: .caption)
        }
        return .system(size: max(10, scaledTextSize * 0.68))
    }

    /// 右下ハンドルで幅を変えたとき、文字自体もCanvaのように一緒に拡大縮小する。
    private var scaledTextSize: CGFloat {
        let progress = min(max((layout.width - 0.25) / (0.82 - 0.25), 0), 1)
        let minimum = usesCompactText ? 11.0 : 13.0
        let maximum = usesCompactText ? 19.0 : 28.0
        return CGFloat(minimum + (maximum - minimum) * progress)
    }
}

private struct StickyNoteBackground: View {
    let noteShape: StickyNoteShape
    let color: Color

    @ViewBuilder
    var body: some View {
        switch noteShape {
        case .square:
            RoundedRectangle(cornerRadius: 6).fill(color)
        case .heart:
            HeartShape().fill(color)
        case .star:
            StarShape().fill(color)
        case .circle:
            Circle().fill(color)
        }
    }
}

private struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.height * 0.34),
            control1: CGPoint(x: rect.width * 0.42, y: rect.height * 0.86),
            control2: CGPoint(x: rect.minX, y: rect.height * 0.60)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.height * 0.20),
            control1: CGPoint(x: rect.minX, y: rect.height * 0.02),
            control2: CGPoint(x: rect.width * 0.34, y: rect.height * 0.02)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.height * 0.34),
            control1: CGPoint(x: rect.width * 0.66, y: rect.height * 0.02),
            control2: CGPoint(x: rect.maxX, y: rect.height * 0.02)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control1: CGPoint(x: rect.maxX, y: rect.height * 0.60),
            control2: CGPoint(x: rect.width * 0.58, y: rect.height * 0.86)
        )
        path.closeSubpath()
        return path
    }
}

private struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerRadius = min(rect.width, rect.height) / 2
        let innerRadius = outerRadius * 0.46
        var path = Path()

        for point in 0..<10 {
            let radius = point.isMultiple(of: 2) ? outerRadius : innerRadius
            let angle = -Double.pi / 2 + Double(point) * Double.pi / 5
            let position = CGPoint(
                x: center.x + CGFloat(cos(angle)) * radius,
                y: center.y + CGFloat(sin(angle)) * radius
            )
            if point == 0 {
                path.move(to: position)
            } else {
                path.addLine(to: position)
            }
        }
        path.closeSubpath()
        return path
    }
}
