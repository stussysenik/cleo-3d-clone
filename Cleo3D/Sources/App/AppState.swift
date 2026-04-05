import SwiftUI
import AppKit
import Cleo3DCore
import Cleo3DImportExport
import Combine
import UniformTypeIdentifiers

/// Template types for new projects
enum GarmentTemplate {
    case tShirt
    case hoodie
    case toteBag
}

/// Central application state. Owns the scene, simulation, undo stack, and tool mode.
@MainActor
final class AppState: ObservableObject {
    @Published var scene: Cleo3DCore.Scene
    @Published var activeTool: ToolMode = .select
    @Published var simulationState: SimState = .idle
    @Published var selectedPieceId: UUID?
    @Published var selectedEdgeIndex: Int?

    // Simulation
    private var solver = XPBDSolver(substeps: 10)
    @Published var clothStates: [UUID: ClothState] = [:]
    private var simulationTimer: Timer?

    // Undo/redo
    private var undoStack: [Cleo3DCore.Scene] = []
    private var redoStack: [Cleo3DCore.Scene] = []
    private let maxUndoLevels = 50

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    init() {
        // Start with a t-shirt template so there's something to see immediately
        let template = GarmentTemplates.createScene(
            from: { GarmentTemplates.tShirt() },
            material: .cotton
        )
        self.scene = template
    }

    // MARK: - Tool modes

    enum ToolMode: String, CaseIterable {
        case select = "Select"
        case move = "Move"
        case addVertex = "Add Vertex"
        case deleteVertex = "Delete Vertex"
        case assignSeam = "Assign Seam"
        case placePiece = "Place Piece"
    }

    // MARK: - Simulation

    enum SimState {
        case idle
        case running
        case paused
    }

    /// Triangle indices per piece, cached for rendering simulated cloth
    var clothIndices: [UUID: [UInt32]] = [:]

    func startSimulation() {
        guard simulationState != .running else { return }
        simulationState = .running

        // Initialize cloth states from pattern pieces using dense mesh
        for piece in scene.patternPieces {
            if clothStates[piece.id] == nil {
                let (positions, uvs, indices) = ClothMeshGenerator.generateClothMesh(
                    piece: piece,
                    spacing: 3.0 // 3cm spacing for reasonable particle count
                )
                let material = scene.materialForPiece(piece)
                clothStates[piece.id] = ClothState.fromMesh(
                    positions: positions,
                    indices: indices,
                    material: material
                )
                clothIndices[piece.id] = indices
            }
        }

        // Run simulation at ~30fps
        simulationTimer = Timer.scheduledTimer(withTimeInterval: 1.0/30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.stepSimulation()
            }
        }
    }

    func pauseSimulation() {
        simulationState = .paused
        simulationTimer?.invalidate()
        simulationTimer = nil
    }

    func resetSimulation() {
        simulationState = .idle
        simulationTimer?.invalidate()
        simulationTimer = nil
        clothStates.removeAll()
        clothIndices.removeAll()
    }

    private func stepSimulation() {
        for id in clothStates.keys {
            solver.step(
                dt: 1.0 / 30.0,
                cloth: &clothStates[id]!,
                collisionBodies: scene.avatar.collisionBodies
            )
        }
    }

    // MARK: - Scene mutations (with undo)

    func pushUndo() {
        undoStack.append(scene)
        if undoStack.count > maxUndoLevels {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(scene)
        scene = previous
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(scene)
        scene = next
    }

    func addPatternPiece(_ piece: PatternPiece) {
        pushUndo()
        scene.addPiece(piece)
    }

    func removePatternPiece(id: UUID) {
        pushUndo()
        scene.removePiece(id: id)
        clothStates.removeValue(forKey: id)
    }

    func updatePiece(id: UUID, _ transform: (inout PatternPiece) -> Void) {
        pushUndo()
        scene.updatePiece(id: id, transform)
    }

    func addSeam(pieceA: UUID, edgeA: Int, pieceB: UUID, edgeB: Int) {
        pushUndo()
        _ = scene.seamGraph.addSeam(pieceA: pieceA, edgeA: edgeA, pieceB: pieceB, edgeB: edgeB)
    }

    // MARK: - Templates

    func newFromTemplate(_ template: GarmentTemplate) {
        let factory: () -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)])
        let material: FabricMaterial

        switch template {
        case .tShirt:
            factory = { GarmentTemplates.tShirt() }
            material = .cotton
        case .hoodie:
            factory = { GarmentTemplates.hoodie() }
            material = .jersey
        case .toteBag:
            factory = { GarmentTemplates.toteBag() }
            material = .denim
        }

        undoStack.removeAll()
        redoStack.removeAll()
        clothStates.removeAll()
        scene = GarmentTemplates.createScene(from: factory, material: material)
    }

    func newEmptyProject() {
        undoStack.removeAll()
        redoStack.removeAll()
        clothStates.removeAll()
        scene = Cleo3DCore.Scene()
    }

    // MARK: - Export

    func exportOBJ() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "obj")!]
        panel.nameFieldStringValue = "garment.obj"
        panel.title = "Export 3D Garment (OBJ)"

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url, let self = self else { return }
            Task { @MainActor in
                // Combine all piece meshes into one
                var combined = TriangleMesh()
                for piece in self.scene.patternPieces {
                    if let state = self.clothStates[piece.id],
                       let indices = self.clothIndices[piece.id] {
                        // Use simulated positions
                        let offset = UInt32(combined.positions.count)
                        combined.positions.append(contentsOf: state.particles.map(\.position))
                        combined.normals.append(contentsOf: [Normal3D](repeating: .zero, count: state.particles.count))
                        combined.uvs.append(contentsOf: [TexCoord](repeating: .zero, count: state.particles.count))
                        combined.indices.append(contentsOf: indices.map { $0 + offset })
                    } else {
                        // Use static placement
                        let mesh = self.triangulate(piece: piece)
                        let offset = UInt32(combined.positions.count)
                        combined.positions.append(contentsOf: mesh.positions)
                        combined.normals.append(contentsOf: mesh.normals)
                        combined.uvs.append(contentsOf: mesh.uvs)
                        combined.indices.append(contentsOf: mesh.indices.map { $0 + offset })
                    }
                }
                combined.recomputeFlatNormals()

                do {
                    try OBJExporter.write(combined, to: url, name: "Cleo3D_Export")
                } catch {
                    print("OBJ export failed: \(error)")
                }
            }
        }
    }

    func exportDXF() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "dxf")!]
        panel.nameFieldStringValue = "patterns.dxf"
        panel.title = "Export 2D Patterns (DXF)"

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url, let self = self else { return }
            Task { @MainActor in
                do {
                    try DXFExporter.write(self.scene.patternPieces, to: url)
                } catch {
                    print("DXF export failed: \(error)")
                }
            }
        }
    }

    // MARK: - Project Save/Load

    func saveProject() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "cleo")!]
        panel.nameFieldStringValue = "project.cleo"
        panel.title = "Save Cleo 3D Project"

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url, let self = self else { return }
            Task { @MainActor in
                do {
                    let manifest = ProjectManifest(name: url.deletingPathExtension().lastPathComponent)
                    let data = try ProjectSerializer.encode(scene: self.scene, manifest: manifest)
                    try data.write(to: url)
                } catch {
                    print("Save failed: \(error)")
                }
            }
        }
    }

    func openProject() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.init(filenameExtension: "cleo")!]
        panel.title = "Open Cleo 3D Project"

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url, let self = self else { return }
            Task { @MainActor in
                do {
                    let data = try Data(contentsOf: url)
                    let (scene, _) = try ProjectSerializer.decode(data: data)
                    self.undoStack.removeAll()
                    self.redoStack.removeAll()
                    self.clothStates.removeAll()
                    self.clothIndices.removeAll()
                    self.scene = scene
                } catch {
                    print("Open failed: \(error)")
                }
            }
        }
    }

    // MARK: - Helpers

    /// Simple triangulation of a pattern piece (fan triangulation from centroid)
    private func triangulate(piece: PatternPiece) -> TriangleMesh {
        let verts = piece.vertices
        guard verts.count >= 3 else { return TriangleMesh() }

        // Place the piece in 3D using its initial placement
        let transform = piece.initialPlacement
        var positions3D: [Point3D] = []
        for v in verts {
            // Convert 2D pattern coordinates to 3D world coordinates
            let p3d = Point3D(v.x, 0, v.y)
            // Apply transform rotation and translation
            let rotated = transform.rotation.act(p3d)
            positions3D.append(rotated + transform.position)
        }

        // Fan triangulation from vertex 0
        var indices: [UInt32] = []
        for i in 1..<(verts.count - 1) {
            indices.append(0)
            indices.append(UInt32(i))
            indices.append(UInt32(i + 1))
        }

        var mesh = TriangleMesh(
            positions: positions3D,
            normals: [],
            uvs: verts.map { TexCoord($0.x, $0.y) },
            indices: indices
        )
        mesh.recomputeFlatNormals()
        return mesh
    }
}
