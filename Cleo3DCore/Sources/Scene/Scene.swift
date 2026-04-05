import Foundation
import simd

/// The complete scene state for a Cleo 3D project.
///
/// This is the single source of truth for all garment data.
/// The UI reads from this, the simulation mutates it, and
/// persistence serializes it.
public struct Scene: Codable, Sendable {
    public var patternPieces: [PatternPiece]
    public var seamGraph: SeamGraph
    public var avatar: Avatar
    public var materials: [FabricMaterial]

    /// Default material applied to new pattern pieces
    public var defaultMaterialId: UUID?

    public init(
        patternPieces: [PatternPiece] = [],
        seamGraph: SeamGraph = SeamGraph(),
        avatar: Avatar = Avatar(),
        materials: [FabricMaterial] = FabricMaterial.allPresets
    ) {
        self.patternPieces = patternPieces
        self.seamGraph = seamGraph
        self.avatar = avatar
        self.materials = materials
        self.defaultMaterialId = materials.first?.id
    }

    // MARK: - Pattern piece operations

    public mutating func addPiece(_ piece: PatternPiece) {
        patternPieces.append(piece)
    }

    public mutating func removePiece(id: UUID) {
        patternPieces.removeAll { $0.id == id }
        // Also remove any seams referencing this piece
        seamGraph.seams.removeAll { $0.pieceA == id || $0.pieceB == id }
    }

    public func piece(id: UUID) -> PatternPiece? {
        patternPieces.first { $0.id == id }
    }

    public mutating func updatePiece(id: UUID, _ transform: (inout PatternPiece) -> Void) {
        guard let index = patternPieces.firstIndex(where: { $0.id == id }) else { return }
        transform(&patternPieces[index])
    }

    // MARK: - Material operations

    public func material(id: UUID) -> FabricMaterial? {
        materials.first { $0.id == id }
    }

    public func materialForPiece(_ piece: PatternPiece) -> FabricMaterial {
        if let mid = piece.materialId, let mat = material(id: mid) {
            return mat
        }
        if let did = defaultMaterialId, let mat = material(id: did) {
            return mat
        }
        return .cotton
    }

    // MARK: - Validation

    public var pieceIds: Set<UUID> {
        Set(patternPieces.map(\.id))
    }

    public func validateSeams() -> [SeamGraph.SeamError] {
        seamGraph.validate(knownPieces: pieceIds)
    }
}
