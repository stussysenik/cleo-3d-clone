import simd
import Foundation

// MARK: - Core type aliases

/// 2D point in pattern space (centimeters)
public typealias Point2D = SIMD2<Float>

/// 3D point in world space (centimeters)
public typealias Point3D = SIMD3<Float>

/// 3D normal vector
public typealias Normal3D = SIMD3<Float>

/// 2D texture coordinate
public typealias TexCoord = SIMD2<Float>

/// 4x4 transform matrix
public typealias Matrix4x4 = simd_float4x4

/// Edge index: pair of vertex indices
public struct EdgeIndex: Hashable, Codable, Sendable {
    public let a: Int
    public let b: Int

    public init(_ a: Int, _ b: Int) {
        self.a = a
        self.b = b
    }

    /// Canonical form for comparison (lower index first)
    public var canonical: EdgeIndex {
        a <= b ? self : EdgeIndex(b, a)
    }
}

// MARK: - Transform

public struct Transform3D: Sendable {
    public var position: Point3D
    public var rotation: simd_quatf
    public var scale: Point3D

    public static let identity = Transform3D(
        position: .zero,
        rotation: simd_quatf(ix: 0, iy: 0, iz: 0, r: 1),
        scale: Point3D(1, 1, 1)
    )

    public init(position: Point3D = .zero,
                rotation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1),
                scale: Point3D = Point3D(1, 1, 1)) {
        self.position = position
        self.rotation = rotation
        self.scale = scale
    }

    public var matrix: Matrix4x4 {
        let rotationMatrix = simd_float4x4(rotation)
        let scaleMatrix = simd_float4x4(diagonal: SIMD4<Float>(scale.x, scale.y, scale.z, 1))
        var translationMatrix = Matrix4x4(1)
        translationMatrix.columns.3 = SIMD4<Float>(position.x, position.y, position.z, 1)
        return translationMatrix * rotationMatrix * scaleMatrix
    }
}

// MARK: - Transform3D Codable (simd_quatf doesn't conform to Codable)

extension Transform3D: Codable {
    enum CodingKeys: String, CodingKey {
        case position, rotationX, rotationY, rotationZ, rotationW, scale
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(position, forKey: .position)
        try container.encode(rotation.imag.x, forKey: .rotationX)
        try container.encode(rotation.imag.y, forKey: .rotationY)
        try container.encode(rotation.imag.z, forKey: .rotationZ)
        try container.encode(rotation.real, forKey: .rotationW)
        try container.encode(scale, forKey: .scale)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        position = try container.decode(Point3D.self, forKey: .position)
        let ix = try container.decode(Float.self, forKey: .rotationX)
        let iy = try container.decode(Float.self, forKey: .rotationY)
        let iz = try container.decode(Float.self, forKey: .rotationZ)
        let r = try container.decode(Float.self, forKey: .rotationW)
        rotation = simd_quatf(ix: ix, iy: iy, iz: iz, r: r)
        scale = try container.decode(Point3D.self, forKey: .scale)
    }
}

// MARK: - Matrix4x4 convenience

extension simd_float4x4 {
    /// Identity matrix
    public init(_ scalar: Float) {
        self.init(diagonal: SIMD4<Float>(scalar, scalar, scalar, scalar))
    }

    /// Perspective projection matrix
    public static func perspective(fovY: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
        let yScale = 1.0 / tan(fovY * 0.5)
        let xScale = yScale / aspect
        let zRange = far - near
        return simd_float4x4(columns: (
            SIMD4<Float>(xScale, 0, 0, 0),
            SIMD4<Float>(0, yScale, 0, 0),
            SIMD4<Float>(0, 0, -(far + near) / zRange, -1),
            SIMD4<Float>(0, 0, -2 * far * near / zRange, 0)
        ))
    }

    /// Look-at view matrix
    public static func lookAt(eye: Point3D, center: Point3D, up: Point3D) -> simd_float4x4 {
        let z = normalize(eye - center)
        let x = normalize(cross(up, z))
        let y = cross(z, x)
        return simd_float4x4(columns: (
            SIMD4<Float>(x.x, y.x, z.x, 0),
            SIMD4<Float>(x.y, y.y, z.y, 0),
            SIMD4<Float>(x.z, y.z, z.z, 0),
            SIMD4<Float>(-dot(x, eye), -dot(y, eye), -dot(z, eye), 1)
        ))
    }
}

// MARK: - Geometry utilities

public enum GeometryMath {
    /// Shoelace formula for 2D polygon area
    public static func polygonArea(_ vertices: [Point2D]) -> Float {
        guard vertices.count >= 3 else { return 0 }
        var sum: Float = 0
        for i in vertices.indices {
            let j = (i + 1) % vertices.count
            sum += vertices[i].x * vertices[j].y
            sum -= vertices[j].x * vertices[i].y
        }
        return abs(sum) / 2.0
    }

    /// Point-in-polygon test (ray casting)
    public static func pointInPolygon(_ point: Point2D, polygon: [Point2D]) -> Bool {
        var inside = false
        var j = polygon.count - 1
        for i in polygon.indices {
            if (polygon[i].y > point.y) != (polygon[j].y > point.y) {
                let intersectX = polygon[j].x + (point.y - polygon[j].y) /
                    (polygon[i].y - polygon[j].y) * (polygon[i].x - polygon[j].x)
                if point.x < intersectX {
                    inside.toggle()
                }
            }
            j = i
        }
        return inside
    }

    /// Distance from point to line segment
    public static func pointToSegmentDistance(_ point: Point2D, segA: Point2D, segB: Point2D) -> Float {
        let ab = segB - segA
        let ap = point - segA
        let t = max(0, min(1, dot(ap, ab) / dot(ab, ab)))
        let closest = segA + t * ab
        return length(point - closest)
    }

    /// Triangle normal from three vertices
    public static func triangleNormal(_ a: Point3D, _ b: Point3D, _ c: Point3D) -> Normal3D {
        normalize(cross(b - a, c - a))
    }
}
