import Foundation
import simd

/// A humanoid avatar used as the collision target for garment simulation.
///
/// The avatar has two representations:
/// 1. A visual mesh (high resolution) for rendering
/// 2. Collision bodies (simplified shapes) for simulation performance
public struct Avatar: Codable, Sendable {
    public var visualMesh: TriangleMesh
    public var collisionBodies: [CollisionBody]
    public var transform: Transform3D

    public init(
        visualMesh: TriangleMesh = TriangleMesh(),
        collisionBodies: [CollisionBody] = [],
        transform: Transform3D = .identity
    ) {
        self.visualMesh = visualMesh
        self.collisionBodies = collisionBodies
        self.transform = transform
    }
}

/// Simplified collision shape for efficient cloth-body collision detection.
///
/// Using primitive shapes (spheres, capsules) is much faster than mesh-mesh
/// collision for real-time simulation. The avatar's body is approximated by
/// a set of these primitives.
public enum CollisionBody: Codable, Sendable {
    case sphere(center: Point3D, radius: Float)
    case capsule(pointA: Point3D, pointB: Point3D, radius: Float)

    /// Test if a point is inside or on the surface of this collision body
    public func contains(_ point: Point3D) -> Bool {
        switch self {
        case .sphere(let center, let radius):
            return length(point - center) <= radius

        case .capsule(let a, let b, let radius):
            let ab = b - a
            let ap = point - a
            let t = max(0, min(1, dot(ap, ab) / dot(ab, ab)))
            let closest = a + t * ab
            return length(point - closest) <= radius
        }
    }

    /// Project a point to the surface of this collision body (nearest point outside)
    public func projectOut(_ point: Point3D) -> (position: Point3D, normal: Normal3D)? {
        switch self {
        case .sphere(let center, let radius):
            let diff = point - center
            let dist = length(diff)
            guard dist < radius else { return nil }
            let normal = dist > 1e-6 ? diff / dist : Normal3D(0, 1, 0)
            return (center + normal * radius, normal)

        case .capsule(let a, let b, let radius):
            let ab = b - a
            let ap = point - a
            let t = max(0, min(1, dot(ap, ab) / dot(ab, ab)))
            let closest = a + t * ab
            let diff = point - closest
            let dist = length(diff)
            guard dist < radius else { return nil }
            let normal = dist > 1e-6 ? diff / dist : Normal3D(0, 1, 0)
            return (closest + normal * radius, normal)
        }
    }
}

// MARK: - Default avatar collision approximation

extension Avatar {
    /// Creates a simple humanoid collision body from capsules and spheres.
    /// Dimensions based on a generic medium-sized body (approximately 170cm tall).
    public static func defaultCollisionBodies() -> [CollisionBody] {
        [
            // Head
            .sphere(center: Point3D(0, 155, 0), radius: 10),
            // Neck
            .capsule(pointA: Point3D(0, 142, 0), pointB: Point3D(0, 148, 0), radius: 5),
            // Torso (upper)
            .capsule(pointA: Point3D(0, 120, 0), pointB: Point3D(0, 142, 0), radius: 16),
            // Torso (lower)
            .capsule(pointA: Point3D(0, 95, 0), pointB: Point3D(0, 120, 0), radius: 14),
            // Hips/pelvis
            .capsule(pointA: Point3D(-10, 88, 0), pointB: Point3D(10, 88, 0), radius: 14),
            // Left upper arm
            .capsule(pointA: Point3D(-18, 138, 0), pointB: Point3D(-28, 110, 0), radius: 5),
            // Right upper arm
            .capsule(pointA: Point3D(18, 138, 0), pointB: Point3D(28, 110, 0), radius: 5),
            // Left forearm
            .capsule(pointA: Point3D(-28, 110, 0), pointB: Point3D(-30, 85, 0), radius: 4),
            // Right forearm
            .capsule(pointA: Point3D(28, 110, 0), pointB: Point3D(30, 85, 0), radius: 4),
            // Left upper leg
            .capsule(pointA: Point3D(-10, 88, 0), pointB: Point3D(-10, 50, 0), radius: 8),
            // Right upper leg
            .capsule(pointA: Point3D(10, 88, 0), pointB: Point3D(10, 50, 0), radius: 8),
            // Left lower leg
            .capsule(pointA: Point3D(-10, 50, 0), pointB: Point3D(-10, 5, 0), radius: 5),
            // Right lower leg
            .capsule(pointA: Point3D(10, 50, 0), pointB: Point3D(10, 5, 0), radius: 5),
        ]
    }
}
