import Foundation
import Cleo3DCore

/// Exports 3D meshes to Wavefront OBJ format.
public enum OBJExporter {

    /// Export a triangle mesh to OBJ string
    public static func export(_ mesh: TriangleMesh, name: String = "mesh") -> String {
        var lines: [String] = []
        lines.append("# Cleo 3D Export")
        lines.append("# \(Date())")
        lines.append("o \(name)")
        lines.append("")

        // Vertices
        for pos in mesh.positions {
            lines.append("v \(pos.x) \(pos.y) \(pos.z)")
        }
        lines.append("")

        // Normals
        for norm in mesh.normals {
            lines.append("vn \(norm.x) \(norm.y) \(norm.z)")
        }
        lines.append("")

        // UVs
        for uv in mesh.uvs {
            lines.append("vt \(uv.x) \(uv.y)")
        }
        lines.append("")

        // Faces (1-indexed)
        for i in stride(from: 0, to: mesh.indices.count, by: 3) {
            let i0 = mesh.indices[i] + 1
            let i1 = mesh.indices[i + 1] + 1
            let i2 = mesh.indices[i + 2] + 1

            if !mesh.normals.isEmpty && !mesh.uvs.isEmpty {
                lines.append("f \(i0)/\(i0)/\(i0) \(i1)/\(i1)/\(i1) \(i2)/\(i2)/\(i2)")
            } else if !mesh.normals.isEmpty {
                lines.append("f \(i0)//\(i0) \(i1)//\(i1) \(i2)//\(i2)")
            } else {
                lines.append("f \(i0) \(i1) \(i2)")
            }
        }

        return lines.joined(separator: "\n")
    }

    /// Export and write to file
    public static func write(_ mesh: TriangleMesh, to url: URL, name: String = "mesh") throws {
        let content = export(mesh, name: name)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
}
