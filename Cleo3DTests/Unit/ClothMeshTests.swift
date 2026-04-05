import Testing
import simd
@testable import Cleo3DCore

@Suite("Cloth Mesh Generator")
struct ClothMeshTests {

    @Test("Generates mesh from rectangular piece")
    func rectangleMesh() {
        let piece = PatternPiece.rectangle(width: 20, height: 30)
        let (positions, uvs, indices) = ClothMeshGenerator.generateClothMesh(piece: piece, spacing: 5.0)

        // Should have multiple grid points inside the rectangle
        #expect(positions.count > 4)
        #expect(indices.count > 0)
        #expect(indices.count % 3 == 0) // Must be triangles
        #expect(uvs.count == positions.count)
    }

    @Test("Smaller spacing produces more particles")
    func densityScaling() {
        let piece = PatternPiece.rectangle(width: 20, height: 20)
        let (coarse, _, _) = ClothMeshGenerator.generateClothMesh(piece: piece, spacing: 5.0)
        let (fine, _, _) = ClothMeshGenerator.generateClothMesh(piece: piece, spacing: 2.0)

        #expect(fine.count > coarse.count)
    }

    @Test("All indices are valid")
    func validIndices() {
        let piece = PatternPiece.rectangle(width: 15, height: 25)
        let (positions, _, indices) = ClothMeshGenerator.generateClothMesh(piece: piece, spacing: 3.0)

        for idx in indices {
            #expect(Int(idx) < positions.count, "Index \(idx) out of bounds (count: \(positions.count))")
        }
    }

    @Test("Procedural avatar generates valid mesh")
    func proceduralAvatar() {
        let mesh = ProceduralAvatar.generate(segments: 8, rings: 6)

        #expect(mesh.positions.count > 100) // Should have many vertices
        #expect(mesh.normals.count == mesh.positions.count)
        #expect(mesh.indices.count > 0)
        #expect(mesh.indices.count % 3 == 0)

        // All indices should be valid
        for idx in mesh.indices {
            #expect(Int(idx) < mesh.positions.count)
        }

        // Should span roughly 170cm in Y
        let bb = mesh.boundingBox
        let height = bb.max.y - bb.min.y
        #expect(height > 150 && height < 180, "Avatar height \(height) outside expected range")
    }

    @Test("T-shirt template produces valid scene")
    func tshirtTemplate() {
        let scene = GarmentTemplates.createScene(
            from: { GarmentTemplates.tShirt() },
            material: .cotton
        )

        #expect(scene.patternPieces.count == 4) // front, back, 2 sleeves
        #expect(scene.seamGraph.seams.count > 0)
        #expect(!scene.avatar.visualMesh.positions.isEmpty) // Has procedural mesh
        #expect(!scene.avatar.collisionBodies.isEmpty)
    }
}
