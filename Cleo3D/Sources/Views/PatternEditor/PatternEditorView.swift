import SwiftUI
import Cleo3DCore

/// 2D pattern workspace — displays pattern pieces flat with editing tools.
struct PatternEditorView: View {
    @EnvironmentObject var appState: AppState

    @State private var canvasOffset: CGSize = .zero
    @State private var canvasScale: CGFloat = 2.0 // pixels per cm
    @State private var dragStart: CGPoint?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("2D Pattern")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Button("Add Rectangle") {
                    addRectangle()
                }
                .font(.system(size: 11))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(nsColor: .controlBackgroundColor))

            // Canvas
            GeometryReader { geometry in
                ZStack {
                    // Background
                    Color(nsColor: .textBackgroundColor)

                    // Grid
                    Canvas { context, size in
                        drawGrid(context: context, size: size)
                    }

                    // Pattern pieces
                    Canvas { context, size in
                        drawPatternPieces(context: context, size: size)
                    }
                }
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            if appState.activeTool == .select || appState.activeTool == .move {
                                // Pan canvas
                                canvasOffset = CGSize(
                                    width: canvasOffset.width + value.translation.width - (dragStart?.x ?? 0),
                                    height: canvasOffset.height + value.translation.height - (dragStart?.y ?? 0)
                                )
                                dragStart = CGPoint(x: value.translation.width, y: value.translation.height)
                            }
                        }
                        .onEnded { _ in
                            dragStart = nil
                        }
                )
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            canvasScale = max(0.5, min(10, canvasScale * value))
                        }
                )
                .onTapGesture { location in
                    handleTap(at: location, in: geometry.size)
                }
            }

            // Piece list
            List(appState.scene.patternPieces) { piece in
                HStack {
                    Text(piece.name)
                        .font(.system(size: 11))
                    Spacer()
                    Text("\(Int(piece.area)) cm\u{00B2}")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                .background(
                    appState.selectedPieceId == piece.id
                        ? Color.accentColor.opacity(0.1)
                        : Color.clear
                )
                .onTapGesture {
                    appState.selectedPieceId = piece.id
                }
            }
            .frame(height: 150)
        }
    }

    // MARK: - Drawing

    private func drawGrid(context: GraphicsContext, size: CGSize) {
        let step = canvasScale * 10 // 10cm grid
        let centerX = size.width / 2 + canvasOffset.width
        let centerY = size.height / 2 + canvasOffset.height

        let color = Color(nsColor: .separatorColor).opacity(0.3)

        // Vertical lines
        let startX = centerX.truncatingRemainder(dividingBy: step)
        var x = startX
        while x < size.width {
            context.stroke(
                Path { p in
                    p.move(to: CGPoint(x: x, y: 0))
                    p.addLine(to: CGPoint(x: x, y: size.height))
                },
                with: .color(color),
                lineWidth: 0.5
            )
            x += step
        }

        // Horizontal lines
        let startY = centerY.truncatingRemainder(dividingBy: step)
        var y = startY
        while y < size.height {
            context.stroke(
                Path { p in
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                },
                with: .color(color),
                lineWidth: 0.5
            )
            y += step
        }
    }

    private func drawPatternPieces(context: GraphicsContext, size: CGSize) {
        let centerX = size.width / 2 + canvasOffset.width
        let centerY = size.height / 2 + canvasOffset.height

        let colors: [Color] = [.blue, .red, .green, .orange, .purple, .teal]

        for (i, piece) in appState.scene.patternPieces.enumerated() {
            let isSelected = appState.selectedPieceId == piece.id
            let color = colors[i % colors.count]

            // Transform vertices to screen space
            let screenVerts = piece.vertices.map { v -> CGPoint in
                let worldX = CGFloat(v.x + piece.position2D.x)
                let worldY = CGFloat(v.y + piece.position2D.y)
                return CGPoint(
                    x: centerX + worldX * canvasScale,
                    y: centerY - worldY * canvasScale // Flip Y
                )
            }

            guard !screenVerts.isEmpty else { continue }

            // Fill
            var path = Path()
            path.move(to: screenVerts[0])
            for v in screenVerts.dropFirst() {
                path.addLine(to: v)
            }
            path.closeSubpath()

            context.fill(path, with: .color(color.opacity(0.15)))

            // Outline
            context.stroke(
                path,
                with: .color(color.opacity(isSelected ? 1.0 : 0.6)),
                lineWidth: isSelected ? 2 : 1
            )

            // Vertices
            for (j, sv) in screenVerts.enumerated() {
                let vertSize: CGFloat = isSelected ? 6 : 4
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: sv.x - vertSize/2,
                        y: sv.y - vertSize/2,
                        width: vertSize,
                        height: vertSize
                    )),
                    with: .color(color)
                )
            }

            // Label
            let labelPos = screenVerts[0]
            context.draw(
                Text(piece.name).font(.system(size: 9)).foregroundColor(color),
                at: CGPoint(x: labelPos.x + 8, y: labelPos.y - 8),
                anchor: .topLeading
            )

            // Grain direction arrow
            let center = CGPoint(
                x: centerX + CGFloat(piece.centroid.x + piece.position2D.x) * canvasScale,
                y: centerY - CGFloat(piece.centroid.y + piece.position2D.y) * canvasScale
            )
            let grainEnd = CGPoint(
                x: center.x + CGFloat(piece.grainDirection.x) * 15,
                y: center.y - CGFloat(piece.grainDirection.y) * 15
            )
            context.stroke(
                Path { p in
                    p.move(to: center)
                    p.addLine(to: grainEnd)
                },
                with: .color(color.opacity(0.5)),
                style: StrokeStyle(lineWidth: 1, dash: [3, 3])
            )
        }

        // Draw seam connections
        for seam in appState.scene.seamGraph.seams {
            guard let pieceA = appState.scene.piece(id: seam.pieceA),
                  let pieceB = appState.scene.piece(id: seam.pieceB) else { continue }

            let (a1, a2) = pieceA.edge(at: seam.edgeIndexA % pieceA.edgeCount)
            let (b1, b2) = pieceB.edge(at: seam.edgeIndexB % pieceB.edgeCount)

            let midA = CGPoint(
                x: centerX + CGFloat((a1.x + a2.x) / 2 + pieceA.position2D.x) * canvasScale,
                y: centerY - CGFloat((a1.y + a2.y) / 2 + pieceA.position2D.y) * canvasScale
            )
            let midB = CGPoint(
                x: centerX + CGFloat((b1.x + b2.x) / 2 + pieceB.position2D.x) * canvasScale,
                y: centerY - CGFloat((b1.y + b2.y) / 2 + pieceB.position2D.y) * canvasScale
            )

            context.stroke(
                Path { p in
                    p.move(to: midA)
                    p.addLine(to: midB)
                },
                with: .color(.orange.opacity(0.5)),
                style: StrokeStyle(lineWidth: 1, dash: [4, 4])
            )
        }
    }

    // MARK: - Interaction

    private func handleTap(at location: CGPoint, in size: CGSize) {
        // Hit test pattern pieces
        let centerX = size.width / 2 + canvasOffset.width
        let centerY = size.height / 2 + canvasOffset.height

        let worldX = Float((location.x - centerX) / canvasScale)
        let worldY = Float(-(location.y - centerY) / canvasScale) // Flip Y

        for piece in appState.scene.patternPieces {
            let localPoint = Point2D(worldX - piece.position2D.x, worldY - piece.position2D.y)
            if GeometryMath.pointInPolygon(localPoint, polygon: piece.vertices) {
                appState.selectedPieceId = piece.id
                return
            }
        }
        appState.selectedPieceId = nil
    }

    private func addRectangle() {
        let piece = PatternPiece.rectangle(
            width: 25,
            height: 35,
            name: "Panel \(appState.scene.patternPieces.count + 1)"
        )
        appState.addPatternPiece(piece)
    }
}
