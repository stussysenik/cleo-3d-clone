import Foundation
import simd

/// A 2D garment pattern piece defined by an ordered set of boundary vertices.
///
/// Pattern pieces represent the flat shapes that, when sewn together, form a 3D garment.
/// Each piece has a grain direction that affects how the fabric behaves during simulation
/// (warp vs. weft stretch properties align with the grain).
public struct PatternPiece: Identifiable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var vertices: [Point2D]
    public var grainDirection: Point2D

    // 2D workspace positioning
    public var position2D: Point2D
    public var rotation2D: Float

    // 3D initial placement (where to drape around avatar)
    public var initialPlacement: Transform3D

    // Material assignment
    public var materialId: UUID?

    public init(
        id: UUID = UUID(),
        name: String = "Untitled Piece",
        vertices: [Point2D] = [],
        grainDirection: Point2D = Point2D(0, 1),
        position2D: Point2D = .zero,
        rotation2D: Float = 0,
        initialPlacement: Transform3D = .identity,
        materialId: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.vertices = vertices
        self.grainDirection = grainDirection
        self.position2D = position2D
        self.rotation2D = rotation2D
        self.initialPlacement = initialPlacement
        self.materialId = materialId
    }

    // MARK: - Computed properties

    /// Number of edges (= number of vertices for a closed polygon)
    public var edgeCount: Int { vertices.count }

    /// Returns the edge at the given index as a pair of vertex positions
    public func edge(at index: Int) -> (Point2D, Point2D) {
        let a = vertices[index]
        let b = vertices[(index + 1) % vertices.count]
        return (a, b)
    }

    /// Area of the pattern piece in square centimeters
    public var area: Float {
        GeometryMath.polygonArea(vertices)
    }

    /// Perimeter in centimeters
    public var perimeter: Float {
        guard vertices.count >= 2 else { return 0 }
        var total: Float = 0
        for i in vertices.indices {
            let j = (i + 1) % vertices.count
            total += length(vertices[j] - vertices[i])
        }
        return total
    }

    /// Center of mass (centroid)
    public var centroid: Point2D {
        guard !vertices.isEmpty else { return .zero }
        let sum = vertices.reduce(Point2D.zero, +)
        return sum / Float(vertices.count)
    }

    /// Bounding box in 2D
    public var boundingBox: (min: Point2D, max: Point2D) {
        guard !vertices.isEmpty else { return (.zero, .zero) }
        var minP = vertices[0]
        var maxP = vertices[0]
        for v in vertices {
            minP = simd_min(minP, v)
            maxP = simd_max(maxP, v)
        }
        return (minP, maxP)
    }

    // MARK: - Mutation

    /// Create a rectangular pattern piece
    public static func rectangle(
        width: Float,
        height: Float,
        name: String = "Rectangle",
        center: Point2D = .zero
    ) -> PatternPiece {
        let hw = width / 2
        let hh = height / 2
        return PatternPiece(
            name: name,
            vertices: [
                center + Point2D(-hw, -hh),
                center + Point2D( hw, -hh),
                center + Point2D( hw,  hh),
                center + Point2D(-hw,  hh),
            ]
        )
    }

    /// Insert a vertex on the edge at `edgeIndex`, splitting it
    public mutating func splitEdge(at edgeIndex: Int, parameter t: Float = 0.5) {
        let (a, b) = edge(at: edgeIndex)
        let midpoint = a + (b - a) * t
        vertices.insert(midpoint, at: edgeIndex + 1)
    }

    /// Remove a vertex at the given index
    public mutating func removeVertex(at index: Int) {
        guard vertices.count > 3 else { return } // Minimum triangle
        vertices.remove(at: index)
    }

    /// Move a vertex to a new position
    public mutating func moveVertex(at index: Int, to position: Point2D) {
        vertices[index] = position
    }
}
