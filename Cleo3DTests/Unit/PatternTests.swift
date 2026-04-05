import Testing
import simd
@testable import Cleo3DCore

@Suite("Pattern Piece")
struct PatternTests {

    @Test("Rectangle creation")
    func rectangleCreation() {
        let piece = PatternPiece.rectangle(width: 20, height: 30, name: "Test")
        #expect(piece.vertices.count == 4)
        #expect(piece.name == "Test")
        #expect(abs(piece.area - 600.0) < 1e-3) // 20 * 30
    }

    @Test("Perimeter calculation")
    func perimeter() {
        let piece = PatternPiece.rectangle(width: 10, height: 10)
        #expect(abs(piece.perimeter - 40.0) < 1e-3)
    }

    @Test("Centroid of rectangle")
    func centroid() {
        let piece = PatternPiece.rectangle(width: 20, height: 20, center: Point2D(5, 5))
        let c = piece.centroid
        #expect(abs(c.x - 5.0) < 1e-3)
        #expect(abs(c.y - 5.0) < 1e-3)
    }

    @Test("Edge count matches vertex count")
    func edgeCount() {
        let piece = PatternPiece.rectangle(width: 10, height: 10)
        #expect(piece.edgeCount == 4)
    }

    @Test("Split edge increases vertex count")
    func splitEdge() {
        var piece = PatternPiece.rectangle(width: 10, height: 10)
        #expect(piece.vertices.count == 4)
        piece.splitEdge(at: 0)
        #expect(piece.vertices.count == 5)
    }

    @Test("Remove vertex minimum enforcement")
    func removeVertexMinimum() {
        // Triangle — can't go below 3 vertices
        var piece = PatternPiece(vertices: [
            Point2D(0, 0), Point2D(1, 0), Point2D(0, 1)
        ])
        piece.removeVertex(at: 0)
        #expect(piece.vertices.count == 3) // No change — already at minimum
    }

    @Test("Move vertex updates position")
    func moveVertex() {
        var piece = PatternPiece.rectangle(width: 10, height: 10)
        let newPos = Point2D(99, 99)
        piece.moveVertex(at: 0, to: newPos)
        #expect(piece.vertices[0] == newPos)
    }

    @Test("Bounding box")
    func boundingBox() {
        let piece = PatternPiece.rectangle(width: 20, height: 10, center: .zero)
        let bb = piece.boundingBox
        #expect(abs(bb.min.x - (-10)) < 1e-3)
        #expect(abs(bb.max.x - 10) < 1e-3)
        #expect(abs(bb.min.y - (-5)) < 1e-3)
        #expect(abs(bb.max.y - 5) < 1e-3)
    }
}
