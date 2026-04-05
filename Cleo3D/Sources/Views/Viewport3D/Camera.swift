import simd
import Cleo3DCore

/// Orbital camera for the 3D viewport.
/// Orbits around a target point with distance, azimuth, and elevation.
final class OrbitalCamera {
    var target: Point3D = Point3D(0, 80, 0) // Look at torso height
    var distance: Float = 200               // Distance from target
    var azimuth: Float = 0                  // Horizontal angle (radians)
    var elevation: Float = 0.3              // Vertical angle (radians)

    var fovY: Float = Float.pi / 4         // 45 degrees
    var nearPlane: Float = 1
    var farPlane: Float = 2000

    /// Camera position in world space
    var position: Point3D {
        let x = distance * cos(elevation) * sin(azimuth)
        let y = distance * sin(elevation)
        let z = distance * cos(elevation) * cos(azimuth)
        return target + Point3D(x, y, z)
    }

    /// View matrix
    var viewMatrix: Matrix4x4 {
        Matrix4x4.lookAt(eye: position, center: target, up: Point3D(0, 1, 0))
    }

    /// Projection matrix
    func projectionMatrix(aspect: Float) -> Matrix4x4 {
        Matrix4x4.perspective(fovY: fovY, aspect: aspect, near: nearPlane, far: farPlane)
    }

    /// Orbit by delta angles
    func orbit(deltaAzimuth: Float, deltaElevation: Float) {
        azimuth += deltaAzimuth
        elevation = max(-Float.pi / 2 + 0.01, min(Float.pi / 2 - 0.01, elevation + deltaElevation))
    }

    /// Pan by screen delta
    func pan(deltaX: Float, deltaY: Float) {
        let right = normalize(cross(Point3D(0, 1, 0), position - target))
        let up = normalize(cross(position - target, right))
        let scale = distance * 0.002
        target += right * deltaX * scale + up * deltaY * scale
    }

    /// Zoom by factor
    func zoom(delta: Float) {
        distance = max(10, min(1000, distance * (1 - delta * 0.1)))
    }
}
