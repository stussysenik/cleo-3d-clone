import Foundation

/// Defines the type of stitch connecting two edges
public enum StitchType: String, Codable, Sendable, CaseIterable {
    case standard    // Normal sewing seam
    case felled      // Flat-felled seam (jeans)
    case french      // French seam (enclosed raw edges)
    case overlock    // Serged/overlocked edge
}

/// A sewing relationship between two edges on different pattern pieces.
///
/// Each seam connects one edge from piece A to one edge from piece B.
/// During simulation, seam constraints pull the corresponding edges together.
public struct SeamEdge: Identifiable, Codable, Sendable {
    public let id: UUID
    public let pieceA: UUID
    public let edgeIndexA: Int
    public let pieceB: UUID
    public let edgeIndexB: Int
    public var stitchType: StitchType
    public var reversed: Bool  // If true, edge B is traversed in reverse direction

    public init(
        id: UUID = UUID(),
        pieceA: UUID,
        edgeIndexA: Int,
        pieceB: UUID,
        edgeIndexB: Int,
        stitchType: StitchType = .standard,
        reversed: Bool = false
    ) {
        self.id = id
        self.pieceA = pieceA
        self.edgeIndexA = edgeIndexA
        self.pieceB = pieceB
        self.edgeIndexB = edgeIndexB
        self.stitchType = stitchType
        self.reversed = reversed
    }
}

/// Manages all sewing relationships in a garment.
///
/// The seam graph is the topological backbone of the garment — it defines
/// which flat pattern pieces connect to each other and how they assemble
/// into a 3D shape during simulation.
public struct SeamGraph: Codable, Sendable {
    public var seams: [SeamEdge]

    public init(seams: [SeamEdge] = []) {
        self.seams = seams
    }

    /// Add a seam between two edges
    public mutating func addSeam(
        pieceA: UUID, edgeA: Int,
        pieceB: UUID, edgeB: Int,
        stitchType: StitchType = .standard,
        reversed: Bool = false
    ) -> SeamEdge {
        let seam = SeamEdge(
            pieceA: pieceA, edgeIndexA: edgeA,
            pieceB: pieceB, edgeIndexB: edgeB,
            stitchType: stitchType,
            reversed: reversed
        )
        seams.append(seam)
        return seam
    }

    /// Remove a seam by ID
    public mutating func removeSeam(id: UUID) {
        seams.removeAll { $0.id == id }
    }

    /// All seams involving a specific pattern piece
    public func seams(for pieceId: UUID) -> [SeamEdge] {
        seams.filter { $0.pieceA == pieceId || $0.pieceB == pieceId }
    }

    /// All pieces connected to a given piece via seams
    public func connectedPieces(from pieceId: UUID) -> [UUID] {
        var connected = Set<UUID>()
        for seam in seams {
            if seam.pieceA == pieceId { connected.insert(seam.pieceB) }
            if seam.pieceB == pieceId { connected.insert(seam.pieceA) }
        }
        return Array(connected)
    }

    /// Check if a specific edge already has a seam assigned
    public func hasSeam(piece: UUID, edgeIndex: Int) -> Bool {
        seams.contains { seam in
            (seam.pieceA == piece && seam.edgeIndexA == edgeIndex) ||
            (seam.pieceB == piece && seam.edgeIndexB == edgeIndex)
        }
    }

    // MARK: - Validation

    public enum SeamError: CustomStringConvertible {
        case duplicateEdge(piece: UUID, edge: Int)
        case selfSeam(piece: UUID)
        case missingPiece(UUID)

        public var description: String {
            switch self {
            case .duplicateEdge(let piece, let edge):
                return "Edge \(edge) on piece \(piece.uuidString.prefix(8)) has multiple seams"
            case .selfSeam(let piece):
                return "Piece \(piece.uuidString.prefix(8)) is sewn to itself"
            case .missingPiece(let id):
                return "Referenced piece \(id.uuidString.prefix(8)) not found"
            }
        }
    }

    /// Validate the seam graph for consistency
    public func validate(knownPieces: Set<UUID>) -> [SeamError] {
        var errors: [SeamError] = []
        var usedEdges: [String: Int] = [:]

        for seam in seams {
            // Check for self-seams
            if seam.pieceA == seam.pieceB {
                errors.append(.selfSeam(piece: seam.pieceA))
            }

            // Check for missing pieces
            if !knownPieces.contains(seam.pieceA) {
                errors.append(.missingPiece(seam.pieceA))
            }
            if !knownPieces.contains(seam.pieceB) {
                errors.append(.missingPiece(seam.pieceB))
            }

            // Check for duplicate edge assignments
            let keyA = "\(seam.pieceA)-\(seam.edgeIndexA)"
            let keyB = "\(seam.pieceB)-\(seam.edgeIndexB)"
            usedEdges[keyA, default: 0] += 1
            usedEdges[keyB, default: 0] += 1
        }

        for (key, count) in usedEdges where count > 1 {
            let parts = key.split(separator: "-")
            if let pieceId = UUID(uuidString: String(parts[0])),
               let edge = Int(parts[1]) {
                errors.append(.duplicateEdge(piece: pieceId, edge: edge))
            }
        }

        return errors
    }
}
