import Foundation
import simd

/// Generates a simple procedural humanoid mesh from primitive shapes.
/// Used as the default avatar when no OBJ is loaded.
/// Dimensions match the collision bodies in Avatar.defaultCollisionBodies().
public enum ProceduralAvatar {

    /// Generate a complete humanoid mesh (~170cm tall, centered at feet)
    public static func generate(segments: Int = 12, rings: Int = 8) -> TriangleMesh {
        var allPositions: [Point3D] = []
        var allNormals: [Normal3D] = []
        var allUVs: [TexCoord] = []
        var allIndices: [UInt32] = []

        func append(_ mesh: TriangleMesh) {
            let offset = UInt32(allPositions.count)
            allPositions.append(contentsOf: mesh.positions)
            allNormals.append(contentsOf: mesh.normals)
            allUVs.append(contentsOf: mesh.uvs)
            allIndices.append(contentsOf: mesh.indices.map { $0 + offset })
        }

        // Head
        append(sphere(center: Point3D(0, 155, 0), radius: 10, segments: segments, rings: rings))

        // Neck
        append(capsuleMesh(from: Point3D(0, 145, 0), to: Point3D(0, 150, 0), radius: 5.5, segments: segments))

        // Torso upper
        append(capsuleMesh(from: Point3D(0, 120, 0), to: Point3D(0, 143, 0), radius: 16, segments: segments))

        // Torso lower (slightly tapered)
        append(capsuleMesh(from: Point3D(0, 95, 0), to: Point3D(0, 122, 0), radius: 14, segments: segments))

        // Hips
        append(capsuleMesh(from: Point3D(-10, 88, 0), to: Point3D(10, 88, 0), radius: 14, segments: segments))

        // Left upper arm
        append(capsuleMesh(from: Point3D(-20, 138, 0), to: Point3D(-30, 108, 0), radius: 5.5, segments: segments))
        // Right upper arm
        append(capsuleMesh(from: Point3D(20, 138, 0), to: Point3D(30, 108, 0), radius: 5.5, segments: segments))

        // Left forearm
        append(capsuleMesh(from: Point3D(-30, 108, 0), to: Point3D(-32, 82, 0), radius: 4, segments: segments))
        // Right forearm
        append(capsuleMesh(from: Point3D(30, 108, 0), to: Point3D(32, 82, 0), radius: 4, segments: segments))

        // Left upper leg
        append(capsuleMesh(from: Point3D(-10, 86, 0), to: Point3D(-10, 48, 0), radius: 8.5, segments: segments))
        // Right upper leg
        append(capsuleMesh(from: Point3D(10, 86, 0), to: Point3D(10, 48, 0), radius: 8.5, segments: segments))

        // Left lower leg
        append(capsuleMesh(from: Point3D(-10, 48, 0), to: Point3D(-10, 5, 0), radius: 5.5, segments: segments))
        // Right lower leg
        append(capsuleMesh(from: Point3D(10, 48, 0), to: Point3D(10, 5, 0), radius: 5.5, segments: segments))

        // Left foot
        append(capsuleMesh(from: Point3D(-10, 4, -3), to: Point3D(-10, 4, 10), radius: 4, segments: segments))
        // Right foot
        append(capsuleMesh(from: Point3D(10, 4, -3), to: Point3D(10, 4, 10), radius: 4, segments: segments))

        return TriangleMesh(
            positions: allPositions,
            normals: allNormals,
            uvs: allUVs,
            indices: allIndices
        )
    }

    // MARK: - Sphere

    static func sphere(center: Point3D, radius: Float, segments: Int, rings: Int) -> TriangleMesh {
        var positions: [Point3D] = []
        var normals: [Normal3D] = []
        var uvs: [TexCoord] = []
        var indices: [UInt32] = []

        for ring in 0...rings {
            let phi = Float(ring) / Float(rings) * .pi
            let sinPhi = sin(phi)
            let cosPhi = cos(phi)

            for seg in 0...segments {
                let theta = Float(seg) / Float(segments) * 2.0 * .pi
                let sinTheta = sin(theta)
                let cosTheta = cos(theta)

                let normal = Normal3D(sinPhi * cosTheta, cosPhi, sinPhi * sinTheta)
                positions.append(center + normal * radius)
                normals.append(normal)
                uvs.append(TexCoord(Float(seg) / Float(segments), Float(ring) / Float(rings)))
            }
        }

        let vertsPerRow = segments + 1
        for ring in 0..<rings {
            for seg in 0..<segments {
                let tl = UInt32(ring * vertsPerRow + seg)
                let tr = tl + 1
                let bl = tl + UInt32(vertsPerRow)
                let br = bl + 1
                indices.append(contentsOf: [tl, bl, tr, tr, bl, br])
            }
        }

        return TriangleMesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
    }

    // MARK: - Capsule (cylinder with hemisphere caps)

    static func capsuleMesh(from pointA: Point3D, to pointB: Point3D, radius: Float, segments: Int) -> TriangleMesh {
        var positions: [Point3D] = []
        var normals: [Normal3D] = []
        var uvs: [TexCoord] = []
        var indices: [UInt32] = []

        let axis = pointB - pointA
        let height = length(axis)
        guard height > 0.001 else {
            return sphere(center: pointA, radius: radius, segments: segments, rings: 6)
        }

        let dir = axis / height
        // Build a coordinate frame
        let up = abs(dir.y) < 0.99 ? Normal3D(0, 1, 0) : Normal3D(1, 0, 0)
        let right = normalize(cross(dir, up))
        let forward = cross(right, dir)

        let capRings = 4
        let bodyRings = 2

        // Bottom hemisphere cap
        for ring in 0...capRings {
            let phi = Float.pi / 2.0 + Float(ring) / Float(capRings) * (Float.pi / 2.0)
            let sinPhi = sin(phi)
            let cosPhi = cos(phi)

            for seg in 0...segments {
                let theta = Float(seg) / Float(segments) * 2.0 * .pi
                let localNormal = right * (sinPhi * cos(theta)) + forward * (sinPhi * sin(theta)) + dir * cosPhi
                positions.append(pointA + localNormal * radius)
                normals.append(localNormal)
                uvs.append(TexCoord(Float(seg) / Float(segments), Float(ring) / Float(capRings + bodyRings + capRings)))
            }
        }

        // Cylinder body
        for ring in 0...bodyRings {
            let t = Float(ring) / Float(bodyRings)
            let center = pointA + axis * t

            for seg in 0...segments {
                let theta = Float(seg) / Float(segments) * 2.0 * .pi
                let localNormal = right * cos(theta) + forward * sin(theta)
                positions.append(center + localNormal * radius)
                normals.append(localNormal)
                uvs.append(TexCoord(Float(seg) / Float(segments), Float(capRings + ring) / Float(capRings + bodyRings + capRings)))
            }
        }

        // Top hemisphere cap
        for ring in 0...capRings {
            let phi = Float(ring) / Float(capRings) * (Float.pi / 2.0)
            let sinPhi = sin(phi)
            let cosPhi = cos(phi)

            for seg in 0...segments {
                let theta = Float(seg) / Float(segments) * 2.0 * .pi
                let localNormal = right * (sinPhi * cos(theta)) + forward * (sinPhi * sin(theta)) + dir * cosPhi
                positions.append(pointB + localNormal * radius)
                normals.append(localNormal)
                uvs.append(TexCoord(Float(seg) / Float(segments), Float(capRings + bodyRings + ring) / Float(capRings + bodyRings + capRings)))
            }
        }

        // Generate indices
        let totalRings = capRings + bodyRings + capRings
        let vertsPerRow = segments + 1
        for ring in 0..<totalRings {
            for seg in 0..<segments {
                let tl = UInt32(ring * vertsPerRow + seg)
                let tr = tl + 1
                let bl = tl + UInt32(vertsPerRow)
                let br = bl + 1
                indices.append(contentsOf: [tl, bl, tr, tr, bl, br])
            }
        }

        return TriangleMesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
    }
}
