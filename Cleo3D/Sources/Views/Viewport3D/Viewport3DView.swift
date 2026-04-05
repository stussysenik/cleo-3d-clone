import SwiftUI
import MetalKit
import Cleo3DCore

/// SwiftUI wrapper for the Metal 3D viewport.
struct Viewport3DView: NSViewRepresentable {
    @EnvironmentObject var appState: AppState

    func makeCoordinator() -> Coordinator {
        Coordinator(appState: appState)
    }

    func makeNSView(context: Context) -> ViewportMetalView {
        let metalView = ViewportMetalView()
        metalView.enableSetNeedsDisplay = false
        metalView.isPaused = false

        guard let renderer = Renderer(metalView: metalView) else {
            return metalView
        }
        context.coordinator.renderer = renderer
        metalView.coordinator = context.coordinator

        context.coordinator.updateScene(appState.scene)

        return metalView
    }

    func updateNSView(_ nsView: ViewportMetalView, context: Context) {
        context.coordinator.appState = appState
        context.coordinator.updateScene(appState.scene)

        if appState.simulationState == .running || appState.simulationState == .paused {
            context.coordinator.updateSimulatedGarments(
                clothStates: appState.clothStates,
                clothIndices: appState.clothIndices,
                pieces: appState.scene.patternPieces,
                materials: appState.scene.materials
            )
        }
    }

    // MARK: - Coordinator

    final class Coordinator {
        var appState: AppState
        var renderer: Renderer?

        init(appState: AppState) {
            self.appState = appState
        }

        func updateScene(_ scene: Cleo3DCore.Scene) {
            guard let renderer = renderer else { return }

            if !scene.avatar.visualMesh.positions.isEmpty {
                renderer.updateAvatar(scene.avatar.visualMesh)
            }

            let garmentColors: [SIMD4<Float>] = [
                SIMD4<Float>(0.3, 0.5, 0.8, 1.0),
                SIMD4<Float>(0.8, 0.3, 0.3, 1.0),
                SIMD4<Float>(0.3, 0.7, 0.3, 1.0),
                SIMD4<Float>(0.8, 0.7, 0.2, 1.0),
                SIMD4<Float>(0.6, 0.3, 0.7, 1.0),
                SIMD4<Float>(0.3, 0.7, 0.7, 1.0),
            ]

            var meshes: [(TriangleMesh, SIMD4<Float>)] = []
            for (i, piece) in scene.patternPieces.enumerated() {
                let mesh = Self.triangulate(piece: piece)
                let color = garmentColors[i % garmentColors.count]
                meshes.append((mesh, color))
            }
            renderer.updateGarments(meshes)
        }

        func updateSimulatedGarments(
            clothStates: [UUID: ClothState],
            clothIndices: [UUID: [UInt32]],
            pieces: [PatternPiece],
            materials: [FabricMaterial]
        ) {
            guard let renderer = renderer else { return }

            let garmentColors: [SIMD4<Float>] = [
                SIMD4<Float>(0.3, 0.5, 0.8, 1.0),
                SIMD4<Float>(0.8, 0.3, 0.3, 1.0),
                SIMD4<Float>(0.3, 0.7, 0.3, 1.0),
                SIMD4<Float>(0.8, 0.7, 0.2, 1.0),
                SIMD4<Float>(0.6, 0.3, 0.7, 1.0),
                SIMD4<Float>(0.3, 0.7, 0.7, 1.0),
            ]

            var meshes: [(TriangleMesh, SIMD4<Float>)] = []
            for (i, piece) in pieces.enumerated() {
                if let state = clothStates[piece.id],
                   let indices = clothIndices[piece.id] {
                    var mesh = TriangleMesh(
                        positions: state.particles.map(\.position),
                        normals: [],
                        uvs: [],
                        indices: indices
                    )
                    mesh.recomputeFlatNormals()
                    meshes.append((mesh, garmentColors[i % garmentColors.count]))
                } else {
                    let mesh = Self.triangulate(piece: piece)
                    meshes.append((mesh, garmentColors[i % garmentColors.count]))
                }
            }
            renderer.updateGarments(meshes)
        }

        // MARK: - Mouse handling

        func handleScrollWheel(deltaY: CGFloat) {
            renderer?.camera.zoom(delta: Float(deltaY) * 0.05)
        }

        func handleDrag(dx: Float, dy: Float, isRightButton: Bool, isMiddleButton: Bool, optionKey: Bool) {
            if optionKey || isMiddleButton {
                renderer?.camera.pan(deltaX: -dx, deltaY: dy)
            } else if isRightButton {
                renderer?.camera.zoom(delta: dy * 0.01)
            } else {
                renderer?.camera.orbit(deltaAzimuth: dx * 0.005, deltaElevation: dy * 0.005)
            }
        }

        // MARK: - Triangulation helpers

        static func triangulate(piece: PatternPiece) -> TriangleMesh {
            let verts = piece.vertices
            guard verts.count >= 3 else { return TriangleMesh() }

            let transform = piece.initialPlacement
            var positions3D: [Point3D] = []
            for v in verts {
                let p3d = Point3D(v.x, 0, v.y)
                let rotated = transform.rotation.act(p3d)
                positions3D.append(rotated + transform.position)
            }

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

        static func triangulateIndices(vertexCount: Int) -> [UInt32] {
            var indices: [UInt32] = []
            for i in 1..<(vertexCount - 1) {
                indices.append(0)
                indices.append(UInt32(i))
                indices.append(UInt32(i + 1))
            }
            return indices
        }
    }
}

// MARK: - Custom MTKView subclass for mouse handling

final class ViewportMetalView: MTKView {
    var coordinator: Viewport3DView.Coordinator?
    private var lastMouseLocation: CGPoint = .zero

    override var acceptsFirstResponder: Bool { true }

    override func scrollWheel(with event: NSEvent) {
        coordinator?.handleScrollWheel(deltaY: event.scrollingDeltaY)
    }

    override func mouseDown(with event: NSEvent) {
        lastMouseLocation = event.locationInWindow
    }

    override func mouseDragged(with event: NSEvent) {
        let dx = Float(event.locationInWindow.x - lastMouseLocation.x)
        let dy = Float(event.locationInWindow.y - lastMouseLocation.y)
        lastMouseLocation = event.locationInWindow
        coordinator?.handleDrag(
            dx: dx, dy: dy,
            isRightButton: false,
            isMiddleButton: false,
            optionKey: event.modifierFlags.contains(.option)
        )
    }

    override func rightMouseDown(with event: NSEvent) {
        lastMouseLocation = event.locationInWindow
    }

    override func rightMouseDragged(with event: NSEvent) {
        let dx = Float(event.locationInWindow.x - lastMouseLocation.x)
        let dy = Float(event.locationInWindow.y - lastMouseLocation.y)
        lastMouseLocation = event.locationInWindow
        coordinator?.handleDrag(dx: dx, dy: dy, isRightButton: true, isMiddleButton: false, optionKey: false)
    }

    override func otherMouseDown(with event: NSEvent) {
        lastMouseLocation = event.locationInWindow
    }

    override func otherMouseDragged(with event: NSEvent) {
        let dx = Float(event.locationInWindow.x - lastMouseLocation.x)
        let dy = Float(event.locationInWindow.y - lastMouseLocation.y)
        lastMouseLocation = event.locationInWindow
        coordinator?.handleDrag(dx: dx, dy: dy, isRightButton: false, isMiddleButton: true, optionKey: false)
    }
}
