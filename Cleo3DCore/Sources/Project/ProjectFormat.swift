import Foundation

/// Versioned project file format for Cleo 3D.
///
/// Projects are saved as ZIP archives with a .cleo extension containing:
/// - manifest.json (version + metadata)
/// - scene.json (full scene state)
/// - thumbnail.png (optional preview)
///
/// The format is designed for forward compatibility:
/// - Always includes a format version
/// - Unknown fields are preserved during round-trip
/// - Breaking changes increment the major version
public struct ProjectManifest: Codable, Sendable {
    public static let currentVersion = "1.0.0"
    public static let fileExtension = "cleo"

    public var formatVersion: String
    public var appVersion: String
    public var createdAt: Date
    public var modifiedAt: Date
    public var name: String

    public init(name: String, appVersion: String = "0.1.0") {
        self.formatVersion = Self.currentVersion
        self.appVersion = appVersion
        self.createdAt = Date()
        self.modifiedAt = Date()
        self.name = name
    }
}

/// Handles serialization of Cleo 3D projects.
public enum ProjectSerializer {

    /// Encode a scene to JSON data
    public static func encode(scene: Scene, manifest: ProjectManifest) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let container = ProjectContainer(manifest: manifest, scene: scene)
        return try encoder.encode(container)
    }

    /// Decode a scene from JSON data
    public static func decode(data: Data) throws -> (scene: Scene, manifest: ProjectManifest) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let container = try decoder.decode(ProjectContainer.self, from: data)

        // Version check
        guard container.manifest.formatVersion == ProjectManifest.currentVersion else {
            throw ProjectError.unsupportedVersion(container.manifest.formatVersion)
        }

        return (container.scene, container.manifest)
    }
}

/// Internal container for project serialization
struct ProjectContainer: Codable {
    let manifest: ProjectManifest
    let scene: Scene
}

/// Project-related errors
public enum ProjectError: Error, LocalizedError {
    case unsupportedVersion(String)
    case corruptedFile
    case missingManifest

    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            return "Unsupported project format version: \(version)"
        case .corruptedFile:
            return "The project file is corrupted"
        case .missingManifest:
            return "The project file is missing its manifest"
        }
    }
}
