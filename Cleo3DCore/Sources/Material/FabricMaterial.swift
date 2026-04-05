import Foundation

/// Physical properties of a fabric material.
///
/// These properties control how the cloth behaves during simulation:
/// - Weight determines gravity's effect
/// - Stretch resistance controls how much the fabric can elongate
/// - Bend stiffness controls drape quality (stiff = structured, low = flowing)
/// - Shear resistance controls diagonal deformation
/// - Friction affects cloth-body interaction
///
/// Property ranges are based on real-world textile testing data.
/// Reference: Kawabata Evaluation System (KES) for fabric mechanics.
public struct FabricMaterial: Identifiable, Codable, Sendable {
    public let id: UUID
    public var name: String

    /// Mass per unit area in g/m². Typical range: 50 (silk) to 500 (heavy denim)
    public var weightPerArea: Float

    /// Stretch resistance along grain (warp). 0 = fully elastic, 1 = rigid
    public var stretchWarp: Float

    /// Stretch resistance across grain (weft). 0 = fully elastic, 1 = rigid
    public var stretchWeft: Float

    /// Bending stiffness. 0 = perfectly flexible (silk), 1 = rigid (cardboard)
    public var bendStiffness: Float

    /// Shear resistance. 0 = no shear resistance, 1 = rigid diagonal
    public var shearStiffness: Float

    /// Friction coefficient against collision bodies. Typical: 0.2-0.8
    public var friction: Float

    /// Damping factor for simulation stability. Higher = more energy dissipation
    public var damping: Float

    public init(
        id: UUID = UUID(),
        name: String,
        weightPerArea: Float,
        stretchWarp: Float,
        stretchWeft: Float,
        bendStiffness: Float,
        shearStiffness: Float,
        friction: Float,
        damping: Float = 0.01
    ) {
        self.id = id
        self.name = name
        self.weightPerArea = weightPerArea
        self.stretchWarp = stretchWarp
        self.stretchWeft = stretchWeft
        self.bendStiffness = bendStiffness
        self.shearStiffness = shearStiffness
        self.friction = friction
        self.damping = damping
    }
}

// MARK: - Presets

extension FabricMaterial {
    /// Lightweight, flowing fabric. Low stiffness, low weight.
    public static let silk = FabricMaterial(
        name: "Silk",
        weightPerArea: 60,
        stretchWarp: 0.9,
        stretchWeft: 0.85,
        bendStiffness: 0.05,
        shearStiffness: 0.1,
        friction: 0.3,
        damping: 0.005
    )

    /// Medium weight, moderate drape. The baseline fabric.
    public static let cotton = FabricMaterial(
        name: "Cotton",
        weightPerArea: 150,
        stretchWarp: 0.95,
        stretchWeft: 0.9,
        bendStiffness: 0.2,
        shearStiffness: 0.3,
        friction: 0.5,
        damping: 0.01
    )

    /// Heavy, stiff fabric. High weight, high bend resistance.
    public static let denim = FabricMaterial(
        name: "Denim",
        weightPerArea: 350,
        stretchWarp: 0.98,
        stretchWeft: 0.95,
        bendStiffness: 0.6,
        shearStiffness: 0.5,
        friction: 0.6,
        damping: 0.02
    )

    /// Very stiff, heavy, minimal drape.
    public static let leather = FabricMaterial(
        name: "Leather",
        weightPerArea: 450,
        stretchWarp: 0.99,
        stretchWeft: 0.99,
        bendStiffness: 0.8,
        shearStiffness: 0.7,
        friction: 0.7,
        damping: 0.03
    )

    /// Lightweight knit with stretch.
    public static let jersey = FabricMaterial(
        name: "Jersey",
        weightPerArea: 180,
        stretchWarp: 0.7,
        stretchWeft: 0.5,
        bendStiffness: 0.1,
        shearStiffness: 0.15,
        friction: 0.4,
        damping: 0.01
    )

    /// All built-in presets
    public static let allPresets: [FabricMaterial] = [
        .silk, .cotton, .denim, .leather, .jersey
    ]
}
