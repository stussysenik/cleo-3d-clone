import Testing
import Foundation
import simd
@testable import Cleo3DCore

@Suite("Serialization")
struct SerializationTests {

    @Test("Scene round-trip — empty scene")
    func emptySceneRoundTrip() throws {
        let scene = Scene()
        let manifest = ProjectManifest(name: "Test")

        let data = try ProjectSerializer.encode(scene: scene, manifest: manifest)
        let (decoded, decodedManifest) = try ProjectSerializer.decode(data: data)

        #expect(decoded.patternPieces.isEmpty)
        #expect(decoded.seamGraph.seams.isEmpty)
        #expect(decodedManifest.name == "Test")
    }

    @Test("Scene round-trip — with pattern pieces")
    func patternRoundTrip() throws {
        var scene = Scene()
        let piece = PatternPiece.rectangle(width: 20, height: 30, name: "Front Bodice")
        scene.addPiece(piece)

        let data = try ProjectSerializer.encode(scene: scene, manifest: ProjectManifest(name: "Test"))
        let (decoded, _) = try ProjectSerializer.decode(data: data)

        #expect(decoded.patternPieces.count == 1)
        #expect(decoded.patternPieces[0].name == "Front Bodice")
        #expect(decoded.patternPieces[0].vertices.count == 4)
        #expect(decoded.patternPieces[0].id == piece.id)
    }

    @Test("Scene round-trip — with seams")
    func seamRoundTrip() throws {
        var scene = Scene()
        let pieceA = PatternPiece.rectangle(width: 20, height: 30, name: "Front")
        let pieceB = PatternPiece.rectangle(width: 20, height: 30, name: "Back")
        scene.addPiece(pieceA)
        scene.addPiece(pieceB)
        _ = scene.seamGraph.addSeam(pieceA: pieceA.id, edgeA: 0, pieceB: pieceB.id, edgeB: 2)

        let data = try ProjectSerializer.encode(scene: scene, manifest: ProjectManifest(name: "Test"))
        let (decoded, _) = try ProjectSerializer.decode(data: data)

        #expect(decoded.seamGraph.seams.count == 1)
        #expect(decoded.seamGraph.seams[0].pieceA == pieceA.id)
    }

    @Test("Scene round-trip — with materials")
    func materialRoundTrip() throws {
        var scene = Scene()
        let custom = FabricMaterial(
            name: "Custom Silk",
            weightPerArea: 55,
            stretchWarp: 0.92,
            stretchWeft: 0.88,
            bendStiffness: 0.04,
            shearStiffness: 0.08,
            friction: 0.25
        )
        scene.materials.append(custom)

        let data = try ProjectSerializer.encode(scene: scene, manifest: ProjectManifest(name: "Test"))
        let (decoded, _) = try ProjectSerializer.decode(data: data)

        let found = decoded.materials.first { $0.name == "Custom Silk" }
        #expect(found != nil)
        #expect(abs(found!.weightPerArea - 55) < 1e-3)
    }

    @Test("PatternPiece Codable")
    func patternPieceCodable() throws {
        let piece = PatternPiece.rectangle(width: 15, height: 25, name: "Sleeve")
        let encoder = JSONEncoder()
        let data = try encoder.encode(piece)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(PatternPiece.self, from: data)
        #expect(decoded.id == piece.id)
        #expect(decoded.name == piece.name)
        #expect(decoded.vertices.count == piece.vertices.count)
    }

    @Test("FabricMaterial Codable")
    func materialCodable() throws {
        let material = FabricMaterial.denim
        let encoder = JSONEncoder()
        let data = try encoder.encode(material)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(FabricMaterial.self, from: data)
        #expect(decoded.name == "Denim")
        #expect(abs(decoded.weightPerArea - 350) < 1e-3)
    }
}
