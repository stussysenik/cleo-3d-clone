import SwiftUI
import Cleo3DCore

/// Right-side inspector panel for editing properties of selected objects.
struct InspectorView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let selectedId = appState.selectedPieceId,
                   let piece = appState.scene.piece(id: selectedId) {
                    pieceInspector(piece)
                    materialInspector(piece)
                    seamInspector(piece)
                } else {
                    sceneOverview
                }
            }
            .padding(12)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    // MARK: - Scene Overview

    private var sceneOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Scene")
                .font(.system(size: 13, weight: .semibold))

            LabeledContent("Pieces") {
                Text("\(appState.scene.patternPieces.count)")
            }
            .font(.system(size: 11))

            LabeledContent("Seams") {
                Text("\(appState.scene.seamGraph.seams.count)")
            }
            .font(.system(size: 11))

            LabeledContent("Materials") {
                Text("\(appState.scene.materials.count)")
            }
            .font(.system(size: 11))

            Divider()

            Text("Templates")
                .font(.system(size: 12, weight: .medium))

            ForEach(GarmentTemplates.allTemplates, id: \.name) { template in
                Button(template.name) {
                    let factory = template.factory
                    let scene = GarmentTemplates.createScene(from: factory, material: .cotton)
                    appState.scene = scene
                }
                .buttonStyle(.bordered)
                .font(.system(size: 11))
            }

            Divider()

            Text("Select a pattern piece to edit its properties.")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Piece Inspector

    private func pieceInspector(_ piece: PatternPiece) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pattern Piece")
                .font(.system(size: 13, weight: .semibold))

            LabeledContent("Name") {
                Text(piece.name)
            }
            .font(.system(size: 11))

            LabeledContent("Vertices") {
                Text("\(piece.vertices.count)")
            }
            .font(.system(size: 11))

            LabeledContent("Area") {
                Text(String(format: "%.1f cm\u{00B2}", piece.area))
            }
            .font(.system(size: 11))

            LabeledContent("Perimeter") {
                Text(String(format: "%.1f cm", piece.perimeter))
            }
            .font(.system(size: 11))

            Divider()

            // Vertex list
            Text("Vertices")
                .font(.system(size: 12, weight: .medium))

            ForEach(piece.vertices.indices, id: \.self) { i in
                HStack {
                    Text("V\(i)")
                        .font(.system(size: 10, design: .monospaced))
                        .frame(width: 24, alignment: .leading)
                    Text(String(format: "(%.1f, %.1f)", piece.vertices[i].x, piece.vertices[i].y))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Material Inspector

    private func materialInspector(_ piece: PatternPiece) -> some View {
        let material = appState.scene.materialForPiece(piece)

        return VStack(alignment: .leading, spacing: 8) {
            Divider()

            Text("Material: \(material.name)")
                .font(.system(size: 13, weight: .semibold))

            Group {
                LabeledContent("Weight") {
                    Text(String(format: "%.0f g/m\u{00B2}", material.weightPerArea))
                }
                LabeledContent("Stretch (Warp)") {
                    Text(String(format: "%.2f", material.stretchWarp))
                }
                LabeledContent("Stretch (Weft)") {
                    Text(String(format: "%.2f", material.stretchWeft))
                }
                LabeledContent("Bend Stiffness") {
                    Text(String(format: "%.2f", material.bendStiffness))
                }
                LabeledContent("Shear") {
                    Text(String(format: "%.2f", material.shearStiffness))
                }
                LabeledContent("Friction") {
                    Text(String(format: "%.2f", material.friction))
                }
            }
            .font(.system(size: 11))

            // Material preset picker
            Picker("Preset", selection: materialPresetBinding(for: piece)) {
                ForEach(appState.scene.materials) { mat in
                    Text(mat.name).tag(mat.id)
                }
            }
            .pickerStyle(.menu)
            .font(.system(size: 11))
        }
    }

    private func materialPresetBinding(for piece: PatternPiece) -> Binding<UUID> {
        Binding(
            get: {
                piece.materialId ?? appState.scene.defaultMaterialId ?? UUID()
            },
            set: { newId in
                appState.updatePiece(id: piece.id) { $0.materialId = newId }
            }
        )
    }

    // MARK: - Seam Inspector

    private func seamInspector(_ piece: PatternPiece) -> some View {
        let pieceSeams = appState.scene.seamGraph.seams(for: piece.id)

        return VStack(alignment: .leading, spacing: 8) {
            Divider()

            Text("Seams (\(pieceSeams.count))")
                .font(.system(size: 13, weight: .semibold))

            if pieceSeams.isEmpty {
                Text("No seams assigned")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            } else {
                ForEach(pieceSeams) { seam in
                    HStack {
                        let otherPieceId = seam.pieceA == piece.id ? seam.pieceB : seam.pieceA
                        let otherName = appState.scene.piece(id: otherPieceId)?.name ?? "Unknown"
                        Text("Edge \(seam.pieceA == piece.id ? seam.edgeIndexA : seam.edgeIndexB)")
                            .font(.system(size: 10, design: .monospaced))
                        Text("→")
                        Text(otherName)
                            .font(.system(size: 10))
                        Text("(\(seam.stitchType.rawValue))")
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
}
