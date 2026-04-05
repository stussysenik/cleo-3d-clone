import Foundation
import simd

/// Generates a triangulated cloth mesh from a 2D pattern piece.
///
/// The pattern piece outline is filled with a regular triangle grid at the
/// specified resolution. This gives the cloth simulation enough particles
/// to produce realistic drape.
///
/// Target density: ~2cm spacing (matching CLO's default 20mm particle distance)
public enum ClothMeshGenerator {

    /// Generate a simulation-ready mesh from a pattern piece
    /// - Parameters:
    ///   - piece: The pattern piece to triangulate
    ///   - spacing: Distance between particles in cm (smaller = more detail, slower)
    /// - Returns: Positions in 3D (placed via initialPlacement) and triangle indices
    public static func generateClothMesh(
        piece: PatternPiece,
        spacing: Float = 2.0
    ) -> (positions3D: [Point3D], uvs: [TexCoord], indices: [UInt32]) {
        let bb = piece.boundingBox
        let width = bb.max.x - bb.min.x
        let height = bb.max.y - bb.min.y

        guard width > 0, height > 0 else {
            return ([], [], [])
        }

        let cols = max(2, Int(ceil(width / spacing)) + 1)
        let rows = max(2, Int(ceil(height / spacing)) + 1)

        let actualSpacingX = width / Float(cols - 1)
        let actualSpacingY = height / Float(rows - 1)

        // Generate grid points, keep only those inside the polygon
        var gridPoints: [Point2D] = []
        var gridIndices: [Int] = []  // Maps grid position to point index, -1 if outside
        var indexMap = [Int](repeating: -1, count: rows * cols)

        for row in 0..<rows {
            for col in 0..<cols {
                let x = bb.min.x + Float(col) * actualSpacingX
                let y = bb.min.y + Float(row) * actualSpacingY

                let point = Point2D(x, y)

                // Check if point is inside the polygon (with small margin)
                let inside = GeometryMath.pointInPolygon(point, polygon: piece.vertices) ||
                             isNearEdge(point, polygon: piece.vertices, threshold: spacing * 0.3)

                if inside {
                    let idx = gridPoints.count
                    indexMap[row * cols + col] = idx
                    gridPoints.append(point)
                    gridIndices.append(idx)
                }
            }
        }

        guard gridPoints.count >= 3 else {
            // Fallback: use the polygon vertices directly with fan triangulation
            return fallbackTriangulation(piece: piece)
        }

        // Generate triangles from grid
        var indices: [UInt32] = []
        for row in 0..<(rows - 1) {
            for col in 0..<(cols - 1) {
                let tl = indexMap[row * cols + col]
                let tr = indexMap[row * cols + col + 1]
                let bl = indexMap[(row + 1) * cols + col]
                let br = indexMap[(row + 1) * cols + col + 1]

                // Triangle 1: tl-bl-tr
                if tl >= 0 && bl >= 0 && tr >= 0 {
                    indices.append(UInt32(tl))
                    indices.append(UInt32(bl))
                    indices.append(UInt32(tr))
                }
                // Triangle 2: tr-bl-br
                if tr >= 0 && bl >= 0 && br >= 0 {
                    indices.append(UInt32(tr))
                    indices.append(UInt32(bl))
                    indices.append(UInt32(br))
                }
            }
        }

        // Transform 2D grid points to 3D using initial placement
        let transform = piece.initialPlacement
        var positions3D: [Point3D] = []
        var uvs: [TexCoord] = []

        for p in gridPoints {
            let p3d = Point3D(p.x, 0, p.y)
            let rotated = transform.rotation.act(p3d)
            positions3D.append(rotated + transform.position)

            // UV from 2D pattern coords (normalized)
            uvs.append(TexCoord(
                (p.x - bb.min.x) / max(width, 0.01),
                (p.y - bb.min.y) / max(height, 0.01)
            ))
        }

        return (positions3D, uvs, indices)
    }

    // MARK: - Helpers

    private static func isNearEdge(_ point: Point2D, polygon: [Point2D], threshold: Float) -> Bool {
        for i in polygon.indices {
            let j = (i + 1) % polygon.count
            let dist = GeometryMath.pointToSegmentDistance(point, segA: polygon[i], segB: polygon[j])
            if dist < threshold {
                return true
            }
        }
        return false
    }

    private static func fallbackTriangulation(piece: PatternPiece) -> (positions3D: [Point3D], uvs: [TexCoord], indices: [UInt32]) {
        let verts = piece.vertices
        guard verts.count >= 3 else { return ([], [], []) }

        let transform = piece.initialPlacement
        var positions3D: [Point3D] = []
        var uvs: [TexCoord] = []

        let bb = piece.boundingBox
        let width = max(bb.max.x - bb.min.x, 0.01)
        let height = max(bb.max.y - bb.min.y, 0.01)

        for v in verts {
            let p3d = Point3D(v.x, 0, v.y)
            let rotated = transform.rotation.act(p3d)
            positions3D.append(rotated + transform.position)
            uvs.append(TexCoord((v.x - bb.min.x) / width, (v.y - bb.min.y) / height))
        }

        var indices: [UInt32] = []
        for i in 1..<(verts.count - 1) {
            indices.append(0)
            indices.append(UInt32(i))
            indices.append(UInt32(i + 1))
        }

        return (positions3D, uvs, indices)
    }
}
