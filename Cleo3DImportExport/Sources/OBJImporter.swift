import Foundation
import Cleo3DCore

/// Imports Wavefront OBJ mesh files.
///
/// Supports a subset of the OBJ spec sufficient for avatar and reference meshes:
/// - v (vertex positions)
/// - vn (vertex normals)
/// - vt (texture coordinates)
/// - f (faces — triangles and quads, auto-triangulated)
///
/// Does not support: materials (.mtl), curves, groups, smoothing groups.
public enum OBJImporter {

    public enum OBJError: Error, LocalizedError {
        case invalidFile(String)
        case noVertices
        case degenerateTriangle(Int)

        public var errorDescription: String? {
            switch self {
            case .invalidFile(let reason): return "Invalid OBJ file: \(reason)"
            case .noVertices: return "OBJ file contains no vertices"
            case .degenerateTriangle(let index): return "Degenerate triangle at face index \(index)"
            }
        }
    }

    /// Parse an OBJ file from string content
    public static func parse(_ content: String) throws -> TriangleMesh {
        var positions: [Point3D] = []
        var normals: [Normal3D] = []
        var uvs: [TexCoord] = []

        var meshPositions: [Point3D] = []
        var meshNormals: [Normal3D] = []
        var meshUVs: [TexCoord] = []
        var meshIndices: [UInt32] = []
        var vertexMap: [String: UInt32] = [:]

        for line in content.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }

            let parts = trimmed.split(separator: " ", maxSplits: 10)
            guard !parts.isEmpty else { continue }

            switch parts[0] {
            case "v" where parts.count >= 4:
                guard let x = Float(parts[1]),
                      let y = Float(parts[2]),
                      let z = Float(parts[3]) else { continue }
                positions.append(Point3D(x, y, z))

            case "vn" where parts.count >= 4:
                guard let x = Float(parts[1]),
                      let y = Float(parts[2]),
                      let z = Float(parts[3]) else { continue }
                normals.append(Normal3D(x, y, z))

            case "vt" where parts.count >= 3:
                guard let u = Float(parts[1]),
                      let v = Float(parts[2]) else { continue }
                uvs.append(TexCoord(u, v))

            case "f" where parts.count >= 4:
                // Parse face vertices and triangulate
                var faceVertexIndices: [UInt32] = []

                for i in 1..<parts.count {
                    let key = String(parts[i])
                    if let existingIndex = vertexMap[key] {
                        faceVertexIndices.append(existingIndex)
                    } else {
                        let components = key.split(separator: "/", omittingEmptySubsequences: false)
                        guard let posIdx = Int(components[0]), posIdx > 0, posIdx <= positions.count else { continue }

                        let pos = positions[posIdx - 1]
                        meshPositions.append(pos)

                        if components.count > 1, let uvIdx = Int(components[1]),
                           uvIdx > 0, uvIdx <= uvs.count {
                            meshUVs.append(uvs[uvIdx - 1])
                        } else {
                            meshUVs.append(.zero)
                        }

                        if components.count > 2, let nIdx = Int(components[2]),
                           nIdx > 0, nIdx <= normals.count {
                            meshNormals.append(normals[nIdx - 1])
                        } else {
                            meshNormals.append(.zero)
                        }

                        let newIndex = UInt32(meshPositions.count - 1)
                        vertexMap[key] = newIndex
                        faceVertexIndices.append(newIndex)
                    }
                }

                // Triangulate (fan triangulation for convex polygons)
                for i in 2..<faceVertexIndices.count {
                    meshIndices.append(faceVertexIndices[0])
                    meshIndices.append(faceVertexIndices[i - 1])
                    meshIndices.append(faceVertexIndices[i])
                }

            default:
                continue
            }
        }

        guard !meshPositions.isEmpty else {
            throw OBJError.noVertices
        }

        var mesh = TriangleMesh(
            positions: meshPositions,
            normals: meshNormals,
            uvs: meshUVs,
            indices: meshIndices
        )

        // Recompute normals if none were provided
        if normals.isEmpty {
            mesh.recomputeFlatNormals()
        }

        return mesh
    }

    /// Load an OBJ file from a URL
    public static func load(from url: URL) throws -> TriangleMesh {
        let content = try String(contentsOf: url, encoding: .utf8)
        return try parse(content)
    }
}
