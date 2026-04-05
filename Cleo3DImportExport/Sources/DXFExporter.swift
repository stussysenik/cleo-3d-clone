import Foundation
import Cleo3DCore

/// Exports 2D pattern pieces to DXF (Drawing Exchange Format).
///
/// Outputs DXF R12 format (ASCII) — widely compatible with CAD software
/// including AutoCAD, LibreCAD, and pattern cutting systems.
///
/// Each pattern piece is exported as a POLYLINE entity with closed outline.
public enum DXFExporter {

    /// Export pattern pieces to DXF string
    public static func export(_ pieces: [PatternPiece]) -> String {
        var lines: [String] = []

        // Header section
        lines.append("0\nSECTION\n2\nHEADER")
        lines.append("9\n$ACADVER\n1\nAC1009") // R12
        lines.append("0\nENDSEC")

        // Entities section
        lines.append("0\nSECTION\n2\nENTITIES")

        for (_, piece) in pieces.enumerated() {
            let layerName = piece.name.replacingOccurrences(of: " ", with: "_")

            // Closed polyline for piece outline
            lines.append("0\nPOLYLINE")
            lines.append("8\n\(layerName)")
            lines.append("66\n1")       // Vertices follow
            lines.append("70\n1")       // Closed polyline

            for vertex in piece.vertices {
                // Apply 2D transform (rotation + translation)
                let cos_r = cos(piece.rotation2D)
                let sin_r = sin(piece.rotation2D)
                let rotated = Point2D(
                    vertex.x * cos_r - vertex.y * sin_r,
                    vertex.x * sin_r + vertex.y * cos_r
                )
                let transformed = rotated + piece.position2D

                lines.append("0\nVERTEX")
                lines.append("8\n\(layerName)")
                lines.append("10\n\(transformed.x)")
                lines.append("20\n\(transformed.y)")
                lines.append("30\n0.0")
            }

            lines.append("0\nSEQEND")

            // Grain direction indicator as a LINE entity
            let center = piece.centroid + piece.position2D
            let grainEnd = center + piece.grainDirection * 5.0 // 5cm indicator
            lines.append("0\nLINE")
            lines.append("8\n\(layerName)_grain")
            lines.append("10\n\(center.x)")
            lines.append("20\n\(center.y)")
            lines.append("30\n0.0")
            lines.append("11\n\(grainEnd.x)")
            lines.append("21\n\(grainEnd.y)")
            lines.append("31\n0.0")
        }

        lines.append("0\nENDSEC")
        lines.append("0\nEOF")

        return lines.joined(separator: "\n")
    }

    /// Export and write to file
    public static func write(_ pieces: [PatternPiece], to url: URL) throws {
        let content = export(pieces)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
}
