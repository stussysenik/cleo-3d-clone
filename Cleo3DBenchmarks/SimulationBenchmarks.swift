import XCTest
import simd
@testable import Cleo3DCore

final class SimulationBenchmarks: XCTestCase {

    /// Benchmark XPBD solver step for a simple cloth grid
    func testSimulationStepPerformance() {
        let gridSize = 50  // 50x50 = 2500 particles
        let cloth = makeClothGrid(size: gridSize)
        var state = cloth
        let solver = XPBDSolver(substeps: 5)
        let collisionBodies = Avatar.defaultCollisionBodies()

        measure {
            solver.step(dt: 1.0 / 30.0, cloth: &state, collisionBodies: collisionBodies)
        }
    }

    /// Benchmark pattern piece creation and area calculation
    func testPatternCreationPerformance() {
        measure {
            for _ in 0..<1000 {
                let piece = PatternPiece.rectangle(width: 30, height: 50)
                _ = piece.area
                _ = piece.perimeter
            }
        }
    }

    /// Benchmark serialization round-trip
    func testSerializationPerformance() throws {
        var scene = Scene()
        for i in 0..<20 {
            scene.addPiece(PatternPiece.rectangle(
                width: Float.random(in: 10...50),
                height: Float.random(in: 10...60),
                name: "Piece \(i)"
            ))
        }

        let manifest = ProjectManifest(name: "Benchmark")

        measure {
            do {
                let data = try ProjectSerializer.encode(scene: scene, manifest: manifest)
                _ = try ProjectSerializer.decode(data: data)
            } catch {
                XCTFail("Serialization failed: \(error)")
            }
        }
    }

    // MARK: - Helpers

    private func makeClothGrid(size: Int) -> ClothState {
        var particles: [Particle] = []
        var constraints: [Constraint] = []

        let spacing: Float = 1.0

        // Create particle grid
        for y in 0..<size {
            for x in 0..<size {
                let pos = Point3D(Float(x) * spacing, 100, Float(y) * spacing)
                let pinned = y == 0 // Pin top row
                particles.append(Particle(position: pos, inverseMass: pinned ? 0 : 1.0))
            }
        }

        // Create distance constraints (horizontal + vertical)
        for y in 0..<size {
            for x in 0..<size {
                let idx = y * size + x
                // Horizontal
                if x < size - 1 {
                    constraints.append(Constraint(
                        particles: [idx, idx + 1],
                        kind: .distance(restLength: spacing),
                        compliance: 0.0001
                    ))
                }
                // Vertical
                if y < size - 1 {
                    constraints.append(Constraint(
                        particles: [idx, idx + size],
                        kind: .distance(restLength: spacing),
                        compliance: 0.0001
                    ))
                }
            }
        }

        return ClothState(particles: particles, constraints: constraints)
    }
}
