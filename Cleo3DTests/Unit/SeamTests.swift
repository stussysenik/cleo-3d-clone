import Testing
import Foundation
@testable import Cleo3DCore

@Suite("Seam Graph")
struct SeamTests {

    @Test("Add and retrieve seam")
    func addSeam() {
        var graph = SeamGraph()
        let pieceA = UUID()
        let pieceB = UUID()

        let seam = graph.addSeam(pieceA: pieceA, edgeA: 0, pieceB: pieceB, edgeB: 2)

        #expect(graph.seams.count == 1)
        #expect(seam.pieceA == pieceA)
        #expect(seam.edgeIndexA == 0)
        #expect(seam.pieceB == pieceB)
        #expect(seam.edgeIndexB == 2)
    }

    @Test("Remove seam")
    func removeSeam() {
        var graph = SeamGraph()
        let seam = graph.addSeam(pieceA: UUID(), edgeA: 0, pieceB: UUID(), edgeB: 0)
        #expect(graph.seams.count == 1)
        graph.removeSeam(id: seam.id)
        #expect(graph.seams.isEmpty)
    }

    @Test("Connected pieces")
    func connectedPieces() {
        var graph = SeamGraph()
        let a = UUID(), b = UUID(), c = UUID()

        _ = graph.addSeam(pieceA: a, edgeA: 0, pieceB: b, edgeB: 0)
        _ = graph.addSeam(pieceA: a, edgeA: 1, pieceB: c, edgeB: 0)

        let connected = graph.connectedPieces(from: a)
        #expect(connected.count == 2)
        #expect(connected.contains(b))
        #expect(connected.contains(c))
    }

    @Test("Has seam check")
    func hasSeam() {
        var graph = SeamGraph()
        let a = UUID(), b = UUID()
        _ = graph.addSeam(pieceA: a, edgeA: 0, pieceB: b, edgeB: 2)

        #expect(graph.hasSeam(piece: a, edgeIndex: 0))
        #expect(graph.hasSeam(piece: b, edgeIndex: 2))
        #expect(!graph.hasSeam(piece: a, edgeIndex: 1))
    }

    @Test("Validation — self-seam error")
    func selfSeamValidation() {
        var graph = SeamGraph()
        let a = UUID()
        _ = graph.addSeam(pieceA: a, edgeA: 0, pieceB: a, edgeB: 1)

        let errors = graph.validate(knownPieces: [a])
        #expect(errors.contains { error in
            if case .selfSeam = error { return true }
            return false
        })
    }

    @Test("Validation — missing piece error")
    func missingPieceValidation() {
        var graph = SeamGraph()
        let a = UUID(), b = UUID()
        _ = graph.addSeam(pieceA: a, edgeA: 0, pieceB: b, edgeB: 0)

        let errors = graph.validate(knownPieces: [a]) // b not in known pieces
        #expect(errors.contains { error in
            if case .missingPiece(let id) = error { return id == b }
            return false
        })
    }
}
