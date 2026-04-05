import Foundation
import simd

/// Pre-built garment templates based on pattern-making principles.
///
/// Pattern dimensions follow standard flat pattern drafting methods informed
/// by Bunka-style pattern construction. Measurements in centimeters for a
/// standard medium size (chest ~96cm, waist ~80cm).
///
/// References:
/// - Bunka Fashion College pattern drafting methods
/// - Standard body measurement charts (JIS L 4005 / ISO 8559)
public enum GarmentTemplates {

    // MARK: - T-Shirt

    /// Creates a basic t-shirt pattern set (4 pieces: front, back, 2 sleeves)
    /// Based on standard block pattern with dropped shoulder.
    public static func tShirt(
        chestCircumference: Float = 96,
        shirtLength: Float = 70,
        sleeveLength: Float = 22,
        name: String = "T-Shirt"
    ) -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)]) {
        let quarterChest = chestCircumference / 4
        let shoulderWidth = quarterChest + 4
        let neckWidth: Float = 8
        let neckDepthFront: Float = 8
        let neckDepthBack: Float = 3
        let armholeDepth: Float = 22

        // Front bodice — shaped neckline, armhole curve approximated with polygon
        let frontBody = PatternPiece(
            name: "\(name) Front",
            vertices: [
                // Start at center front bottom, go clockwise
                Point2D(0, 0),                                          // CF bottom
                Point2D(quarterChest + 2, 0),                           // Side bottom
                Point2D(quarterChest + 2, shirtLength - armholeDepth),  // Side at armhole
                Point2D(shoulderWidth, shirtLength - 3),                // Shoulder point
                Point2D(neckWidth, shirtLength),                        // Neck shoulder
                Point2D(neckWidth / 2, shirtLength - neckDepthFront / 3), // Neck curve
                Point2D(0, shirtLength - neckDepthFront),               // CF neckline
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(-30, 0),
            initialPlacement: Transform3D(
                position: Point3D(0, 30, 10), // Front of avatar
                rotation: simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
            ),
            materialId: nil
        )

        // Back bodice — shallower neckline
        let backBody = PatternPiece(
            name: "\(name) Back",
            vertices: [
                Point2D(0, 0),
                Point2D(quarterChest + 2, 0),
                Point2D(quarterChest + 2, shirtLength - armholeDepth),
                Point2D(shoulderWidth, shirtLength - 3),
                Point2D(neckWidth, shirtLength),
                Point2D(neckWidth / 2, shirtLength - neckDepthBack / 3),
                Point2D(0, shirtLength - neckDepthBack),
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(30, 0),
            initialPlacement: Transform3D(
                position: Point3D(0, 30, -10), // Back of avatar
                rotation: simd_quatf(angle: .pi, axis: SIMD3<Float>(0, 1, 0))
            ),
            materialId: nil
        )

        // Sleeve — cap shape
        let sleeveWidth = armholeDepth + 4
        let capHeight: Float = 12
        let sleeve = PatternPiece(
            name: "\(name) Sleeve",
            vertices: [
                Point2D(0, 0),                                   // Bottom front
                Point2D(sleeveWidth, 0),                         // Bottom back
                Point2D(sleeveWidth, sleeveLength - capHeight),  // Back armhole
                Point2D(sleeveWidth * 0.75, sleeveLength - 2),   // Cap back
                Point2D(sleeveWidth / 2, sleeveLength),          // Cap top
                Point2D(sleeveWidth * 0.25, sleeveLength - 2),   // Cap front
                Point2D(0, sleeveLength - capHeight),            // Front armhole
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(-30, -40),
            initialPlacement: Transform3D(
                position: Point3D(-22, 110, 0),
                rotation: simd_quatf(angle: -.pi / 6, axis: SIMD3<Float>(0, 0, 1))
            ),
            materialId: nil
        )

        // Second sleeve (mirrored)
        var sleeve2 = sleeve
        sleeve2.name = "\(name) Sleeve (R)"
        sleeve2.position2D = Point2D(30, -40)
        sleeve2.initialPlacement = Transform3D(
            position: Point3D(22, 110, 0),
            rotation: simd_quatf(angle: .pi / 6, axis: SIMD3<Float>(0, 0, 1))
        )

        let pieces = [frontBody, backBody, sleeve, sleeve2]

        // Seam relationships:
        // Front side → Back side (both sides)
        // Front shoulder → Back shoulder
        // Front armhole → Sleeve front
        // Back armhole → Sleeve back
        let seams: [(Int, Int, Int, Int)] = [
            (0, 1, 1, 1),  // Front right side seam → Back right side seam
            (0, 4, 1, 4),  // Front shoulder → Back shoulder
            (0, 2, 2, 6),  // Front armhole → Left sleeve front
            (1, 2, 2, 2),  // Back armhole → Left sleeve back
            (0, 2, 3, 6),  // Front armhole → Right sleeve front
            (1, 2, 3, 2),  // Back armhole → Right sleeve back
        ]

        return (pieces, seams)
    }

    // MARK: - Hoodie

    /// Creates a hoodie pattern set (6+ pieces: front, back, 2 sleeves, hood side x2)
    public static func hoodie(
        chestCircumference: Float = 100,
        hoodieLength: Float = 68,
        sleeveLength: Float = 58,
        name: String = "Hoodie"
    ) -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)]) {
        let quarterChest = chestCircumference / 4
        let shoulderWidth = quarterChest + 5
        let neckWidth: Float = 8
        let armholeDepth: Float = 24

        // Front bodice (each half — hoodie has center front opening)
        let frontLeft = PatternPiece(
            name: "\(name) Front Left",
            vertices: [
                Point2D(0, 0),                                          // CF bottom
                Point2D(quarterChest + 3, 0),                           // Side bottom
                Point2D(quarterChest + 3, hoodieLength - armholeDepth), // Armhole
                Point2D(shoulderWidth, hoodieLength - 3),               // Shoulder
                Point2D(neckWidth, hoodieLength),                       // Neck
                Point2D(0, hoodieLength),                               // CF top (zipper)
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(-35, 0),
            initialPlacement: Transform3D(
                position: Point3D(-12, 25, 12)
            ),
            materialId: nil
        )

        // Back bodice
        let back = PatternPiece(
            name: "\(name) Back",
            vertices: [
                Point2D(0, 0),                                          // CB bottom
                Point2D(quarterChest * 2 + 6, 0),                       // Full width bottom
                Point2D(quarterChest * 2 + 6, hoodieLength - armholeDepth),
                Point2D(quarterChest + shoulderWidth, hoodieLength - 3),
                Point2D(quarterChest + neckWidth, hoodieLength),
                Point2D(neckWidth, hoodieLength),                       // CB neckline
                Point2D(0, hoodieLength - 3),                           // CB shoulder
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(35, 0),
            initialPlacement: Transform3D(
                position: Point3D(0, 25, -12),
                rotation: simd_quatf(angle: .pi, axis: SIMD3<Float>(0, 1, 0))
            ),
            materialId: nil
        )

        // Sleeves (raglan style)
        let capHeight: Float = 14
        let sleeve = PatternPiece(
            name: "\(name) Sleeve",
            vertices: [
                Point2D(0, 0),                        // Cuff front
                Point2D(armholeDepth + 6, 0),          // Cuff back
                Point2D(armholeDepth + 8, sleeveLength - capHeight),
                Point2D(armholeDepth + 4, sleeveLength),  // Cap top
                Point2D(2, sleeveLength - capHeight),
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(-35, -50),
            initialPlacement: Transform3D(
                position: Point3D(-24, 100, 0),
                rotation: simd_quatf(angle: -.pi / 5, axis: SIMD3<Float>(0, 0, 1))
            ),
            materialId: nil
        )

        var sleeve2 = sleeve
        sleeve2.name = "\(name) Sleeve (R)"
        sleeve2.position2D = Point2D(35, -50)
        sleeve2.initialPlacement.position = Point3D(24, 100, 0)
        sleeve2.initialPlacement.rotation = simd_quatf(angle: .pi / 5, axis: SIMD3<Float>(0, 0, 1))

        // Hood side panel
        let hoodHeight: Float = 30
        let hoodDepth: Float = 25
        let hoodPanel = PatternPiece(
            name: "\(name) Hood",
            vertices: [
                Point2D(0, 0),                           // Bottom front
                Point2D(hoodDepth, 0),                   // Bottom back
                Point2D(hoodDepth, hoodHeight * 0.7),    // Back top
                Point2D(hoodDepth * 0.6, hoodHeight),    // Crown
                Point2D(0, hoodHeight * 0.8),            // Front top
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(0, 75),
            initialPlacement: Transform3D(
                position: Point3D(0, 155, -5)
            ),
            materialId: nil
        )

        var hoodPanel2 = hoodPanel
        hoodPanel2.name = "\(name) Hood (R)"
        hoodPanel2.position2D = Point2D(30, 75)

        let pieces = [frontLeft, back, sleeve, sleeve2, hoodPanel, hoodPanel2]
        let seams: [(Int, Int, Int, Int)] = [
            (0, 1, 1, 1),  // Front side → Back side
            (0, 3, 1, 4),  // Front shoulder → Back shoulder
            (0, 2, 2, 4),  // Front armhole → Sleeve
            (4, 2, 5, 2),  // Hood panels together at crown
        ]

        return (pieces, seams)
    }

    // MARK: - Tote Bag

    /// Creates a simple tote bag pattern (3 pieces: body, 2 straps)
    public static func toteBag(
        width: Float = 40,
        height: Float = 35,
        gussetDepth: Float = 10,
        strapLength: Float = 60,
        name: String = "Tote Bag"
    ) -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)]) {

        // Main body (folds at bottom, so total height = 2 * height + gusset)
        let body = PatternPiece(
            name: "\(name) Body",
            vertices: [
                Point2D(0, 0),
                Point2D(width, 0),
                Point2D(width, height * 2 + gussetDepth),
                Point2D(0, height * 2 + gussetDepth),
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(-25, 0),
            initialPlacement: Transform3D(
                position: Point3D(0, 40, 0)
            ),
            materialId: nil
        )

        // Side gusset
        let gusset = PatternPiece(
            name: "\(name) Gusset",
            vertices: [
                Point2D(0, 0),
                Point2D(gussetDepth, 0),
                Point2D(gussetDepth, height * 2 + gussetDepth),
                Point2D(0, height * 2 + gussetDepth),
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(20, 0),
            initialPlacement: Transform3D(
                position: Point3D(-20, 40, 5)
            ),
            materialId: nil
        )

        // Strap
        let strap = PatternPiece(
            name: "\(name) Strap",
            vertices: [
                Point2D(0, 0),
                Point2D(4, 0),  // 4cm wide strap
                Point2D(4, strapLength),
                Point2D(0, strapLength),
            ],
            grainDirection: Point2D(0, 1),
            position2D: Point2D(35, 0),
            initialPlacement: Transform3D(
                position: Point3D(-10, 75, 10)
            ),
            materialId: nil
        )

        var strap2 = strap
        strap2.name = "\(name) Strap (R)"
        strap2.position2D = Point2D(42, 0)

        let pieces = [body, gusset, strap, strap2]
        let seams: [(Int, Int, Int, Int)] = [
            (0, 0, 1, 2),  // Body bottom → Gusset
            (0, 1, 1, 1),  // Body side → Gusset side
        ]

        return (pieces, seams)
    }

    /// All available templates
    public static let allTemplates: [(name: String, factory: () -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)]))] = [
        ("T-Shirt", { tShirt() }),
        ("Hoodie", { hoodie() }),
        ("Tote Bag", { toteBag() }),
    ]

    /// Create a complete scene from a template
    public static func createScene(
        from template: () -> (pieces: [PatternPiece], seams: [(pieceAIndex: Int, edgeA: Int, pieceBIndex: Int, edgeB: Int)]),
        material: FabricMaterial = .cotton
    ) -> Scene {
        let (pieces, seamDefs) = template()
        var scene = Scene()

        // Add pieces with material
        for var piece in pieces {
            piece.materialId = material.id
            scene.addPiece(piece)
        }

        // Add seams
        for seam in seamDefs {
            _ = scene.seamGraph.addSeam(
                pieceA: scene.patternPieces[seam.pieceAIndex].id,
                edgeA: seam.edgeA,
                pieceB: scene.patternPieces[seam.pieceBIndex].id,
                edgeB: seam.edgeB
            )
        }

        // Set up default avatar with visual mesh and collision bodies
        scene.avatar = Avatar(
            visualMesh: ProceduralAvatar.generate(),
            collisionBodies: Avatar.defaultCollisionBodies()
        )

        return scene
    }
}
