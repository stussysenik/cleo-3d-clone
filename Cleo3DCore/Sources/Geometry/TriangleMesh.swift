import simd
import Foundation

/// A triangle mesh suitable for rendering and simulation.
/// Vertex data stored in struct-of-arrays layout for GPU efficiency.
public struct TriangleMesh: Codable, Sendable {
    public var positions: [Point3D]
    public var normals: [Normal3D]
    public var uvs: [TexCoord]
    public var indices: [UInt32]

    public var vertexCount: Int { positions.count }
    public var triangleCount: Int { indices.count / 3 }

    public init(positions: [Point3D] = [],
                normals: [Normal3D] = [],
                uvs: [TexCoord] = [],
                indices: [UInt32] = []) {
        self.positions = positions
        self.normals = normals
        self.uvs = uvs
        self.indices = indices
    }

    /// Recompute normals from triangle faces (flat shading)
    public mutating func recomputeFlatNormals() {
        normals = [Normal3D](repeating: .zero, count: positions.count)
        for i in stride(from: 0, to: indices.count, by: 3) {
            let i0 = Int(indices[i])
            let i1 = Int(indices[i + 1])
            let i2 = Int(indices[i + 2])
            let normal = GeometryMath.triangleNormal(positions[i0], positions[i1], positions[i2])
            normals[i0] += normal
            normals[i1] += normal
            normals[i2] += normal
        }
        for i in normals.indices {
            let len = length(normals[i])
            if len > 1e-6 {
                normals[i] /= len
            }
        }
    }

    /// Axis-aligned bounding box
    public var boundingBox: (min: Point3D, max: Point3D) {
        guard !positions.isEmpty else {
            return (.zero, .zero)
        }
        var minP = positions[0]
        var maxP = positions[0]
        for p in positions {
            minP = simd_min(minP, p)
            maxP = simd_max(maxP, p)
        }
        return (minP, maxP)
    }

    /// Center of bounding box
    public var center: Point3D {
        let bb = boundingBox
        return (bb.min + bb.max) * 0.5
    }

    /// Generate a simple quad (two triangles) from 4 corners
    public static func quad(
        topLeft: Point3D, topRight: Point3D,
        bottomLeft: Point3D, bottomRight: Point3D
    ) -> TriangleMesh {
        let normal = GeometryMath.triangleNormal(bottomLeft, bottomRight, topRight)
        return TriangleMesh(
            positions: [bottomLeft, bottomRight, topRight, topLeft],
            normals: [normal, normal, normal, normal],
            uvs: [
                TexCoord(0, 0), TexCoord(1, 0),
                TexCoord(1, 1), TexCoord(0, 1)
            ],
            indices: [0, 1, 2, 0, 2, 3]
        )
    }
}
