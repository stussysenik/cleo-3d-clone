import Testing
import simd
@testable import Cleo3DCore

@Suite("Geometry Math")
struct GeometryTests {

    @Test("Polygon area — unit square")
    func squareArea() {
        let vertices: [Point2D] = [
            Point2D(0, 0), Point2D(1, 0),
            Point2D(1, 1), Point2D(0, 1)
        ]
        let area = GeometryMath.polygonArea(vertices)
        #expect(abs(area - 1.0) < 1e-5)
    }

    @Test("Polygon area — triangle")
    func triangleArea() {
        let vertices: [Point2D] = [
            Point2D(0, 0), Point2D(4, 0), Point2D(0, 3)
        ]
        let area = GeometryMath.polygonArea(vertices)
        #expect(abs(area - 6.0) < 1e-5)
    }

    @Test("Polygon area — degenerate (line)")
    func degenerateArea() {
        let vertices: [Point2D] = [Point2D(0, 0), Point2D(1, 0)]
        #expect(GeometryMath.polygonArea(vertices) == 0)
    }

    @Test("Point in polygon — inside")
    func pointInside() {
        let square: [Point2D] = [
            Point2D(0, 0), Point2D(10, 0),
            Point2D(10, 10), Point2D(0, 10)
        ]
        #expect(GeometryMath.pointInPolygon(Point2D(5, 5), polygon: square))
    }

    @Test("Point in polygon — outside")
    func pointOutside() {
        let square: [Point2D] = [
            Point2D(0, 0), Point2D(10, 0),
            Point2D(10, 10), Point2D(0, 10)
        ]
        #expect(!GeometryMath.pointInPolygon(Point2D(15, 5), polygon: square))
    }

    @Test("Point to segment distance")
    func pointToSegment() {
        let dist = GeometryMath.pointToSegmentDistance(
            Point2D(5, 5),
            segA: Point2D(0, 0),
            segB: Point2D(10, 0)
        )
        #expect(abs(dist - 5.0) < 1e-5)
    }

    @Test("Triangle normal")
    func triangleNormal() {
        let n = GeometryMath.triangleNormal(
            Point3D(0, 0, 0),
            Point3D(1, 0, 0),
            Point3D(0, 1, 0)
        )
        #expect(abs(n.z - 1.0) < 1e-5)
    }

    @Test("Edge index canonical form")
    func edgeCanonical() {
        let e1 = EdgeIndex(5, 3)
        let e2 = EdgeIndex(3, 5)
        #expect(e1.canonical == e2.canonical)
    }

    @Test("Transform3D identity matrix")
    func identityTransform() {
        let t = Transform3D.identity
        let m = t.matrix
        #expect(abs(m.columns.0.x - 1.0) < 1e-5)
        #expect(abs(m.columns.1.y - 1.0) < 1e-5)
        #expect(abs(m.columns.2.z - 1.0) < 1e-5)
        #expect(abs(m.columns.3.w - 1.0) < 1e-5)
    }

    @Test("Perspective projection matrix")
    func perspectiveProjection() {
        let p = simd_float4x4.perspective(fovY: .pi / 4, aspect: 16.0/9.0, near: 0.1, far: 100)
        // Should produce non-zero values
        #expect(p.columns.0.x != 0)
        #expect(p.columns.1.y != 0)
        #expect(p.columns.2.z != 0)
    }
}
