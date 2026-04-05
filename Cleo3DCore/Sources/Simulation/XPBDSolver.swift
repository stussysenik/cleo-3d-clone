import Foundation
import simd

/// Extended Position-Based Dynamics (XPBD) cloth solver.
///
/// Based on: Macklin, Müller, Chentanez — "XPBD: Position-Based Simulation
/// of Compliant Constrained Dynamics" (2016)
///
/// XPBD improves on standard PBD by introducing compliance (inverse stiffness)
/// as a physical parameter, making constraint behavior independent of iteration
/// count and time step. This gives us physically meaningful material properties.
///
/// The solver loop per substep:
/// 1. Apply external forces (gravity)
/// 2. Predict new positions using semi-implicit Euler
/// 3. Iteratively solve constraints (distance, bend, collision)
/// 4. Update velocities from position changes
/// 5. Apply damping
public struct XPBDSolver: Sendable {

    /// Number of substeps per frame. Higher = more stable, more expensive.
    public var substeps: Int = 10

    /// Gravity in cm/s² (Y-up)
    public var gravity: Point3D = Point3D(0, -980, 0)

    /// Global damping factor (0 = no damping, 1 = fully damped)
    public var damping: Float = 0.01

    public init(substeps: Int = 10, gravity: Point3D = Point3D(0, -980, 0)) {
        self.substeps = substeps
        self.gravity = gravity
    }

    /// Run one simulation frame
    public func step(dt: Float, cloth: inout ClothState, collisionBodies: [CollisionBody]) {
        let subDt = dt / Float(substeps)

        for _ in 0..<substeps {
            // 1. Apply external forces and predict positions
            for i in cloth.particles.indices where cloth.particles[i].inverseMass > 0 {
                cloth.particles[i].velocity += gravity * subDt
                cloth.particles[i].velocity *= (1.0 - damping)
                cloth.particles[i].predicted = cloth.particles[i].position + cloth.particles[i].velocity * subDt
            }

            // 2. Reset constraint multipliers
            for i in cloth.constraints.indices {
                cloth.constraints[i].lambda = 0
            }

            // 3. Solve constraints
            for i in cloth.constraints.indices {
                solveConstraint(index: i, cloth: &cloth, dt: subDt)
            }

            // 4. Solve collision constraints
            for i in cloth.particles.indices where cloth.particles[i].inverseMass > 0 {
                for body in collisionBodies {
                    if let projection = body.projectOut(cloth.particles[i].predicted) {
                        cloth.particles[i].predicted = projection.position + projection.normal * 0.5 // Small offset to prevent tunneling
                    }
                }
            }

            // 5. Update velocities and positions
            for i in cloth.particles.indices where cloth.particles[i].inverseMass > 0 {
                cloth.particles[i].velocity = (cloth.particles[i].predicted - cloth.particles[i].position) / subDt

                // Clamp velocity to prevent instability
                let speed = length(cloth.particles[i].velocity)
                let maxSpeed: Float = 500.0 // cm/s
                if speed > maxSpeed {
                    cloth.particles[i].velocity *= maxSpeed / speed
                }

                cloth.particles[i].position = cloth.particles[i].predicted
            }
        }
    }

    // MARK: - Constraint solving

    private func solveConstraint(index: Int, cloth: inout ClothState, dt: Float) {
        let constraint = cloth.constraints[index]
        let alpha = constraint.compliance / (dt * dt) // XPBD compliance term

        switch constraint.kind {
        case .distance(let restLength):
            solveDistance(
                idx: index,
                i: constraint.particles[0],
                j: constraint.particles[1],
                restLength: restLength,
                alpha: alpha,
                cloth: &cloth
            )

        case .bend(let restAngle):
            solveBend(
                idx: index,
                particles: constraint.particles,
                restAngle: restAngle,
                alpha: alpha,
                cloth: &cloth
            )
        }
    }

    private func solveDistance(
        idx: Int,
        i: Int, j: Int,
        restLength: Float,
        alpha: Float,
        cloth: inout ClothState
    ) {
        let pi = cloth.particles[i]
        let pj = cloth.particles[j]
        let diff = pi.predicted - pj.predicted
        let dist = length(diff)

        guard dist > 1e-7 else { return }

        let w = pi.inverseMass + pj.inverseMass
        guard w > 0 else { return }

        let C = dist - restLength
        let gradC = diff / dist
        let deltaLambda = (-C - alpha * cloth.constraints[idx].lambda) / (w + alpha)
        cloth.constraints[idx].lambda += deltaLambda

        cloth.particles[i].predicted += (pi.inverseMass * deltaLambda) * gradC
        cloth.particles[j].predicted -= (pj.inverseMass * deltaLambda) * gradC
    }

    private func solveBend(
        idx: Int,
        particles: [Int],
        restAngle: Float,
        alpha: Float,
        cloth: inout ClothState
    ) {
        // Bend constraint between 4 particles forming two triangles sharing an edge
        // particles: [p0, p1, p2, p3] where edge is (p0, p1), p2 and p3 are opposite vertices
        guard particles.count == 4 else { return }

        let p0 = cloth.particles[particles[0]].predicted
        let p1 = cloth.particles[particles[1]].predicted
        let p2 = cloth.particles[particles[2]].predicted
        let p3 = cloth.particles[particles[3]].predicted

        // Compute normals of the two triangles
        let n1 = cross(p1 - p0, p2 - p0)
        let n2 = cross(p1 - p0, p3 - p0)

        let n1Len = length(n1)
        let n2Len = length(n2)
        guard n1Len > 1e-7, n2Len > 1e-7 else { return }

        let n1Norm = n1 / n1Len
        let n2Norm = n2 / n2Len

        // Current dihedral angle
        let cosAngle = max(-1, min(1, dot(n1Norm, n2Norm)))
        let currentAngle = acos(cosAngle)

        let C = currentAngle - restAngle
        guard abs(C) > 1e-6 else { return }

        // Simplified gradient — apply correction along normal direction
        let totalMass = particles.reduce(Float(0)) { $0 + cloth.particles[$1].inverseMass }
        guard totalMass > 0 else { return }

        let correction = -C / (totalMass + alpha)

        // Apply small corrections to the non-edge vertices
        cloth.particles[particles[2]].predicted += (cloth.particles[particles[2]].inverseMass * correction) * n1Norm
        cloth.particles[particles[3]].predicted -= (cloth.particles[particles[3]].inverseMass * correction) * n2Norm
    }
}

// MARK: - Cloth State

/// Simulation state for a cloth mesh
public struct ClothState: Sendable {
    public var particles: [Particle]
    public var constraints: [Constraint]

    public init(particles: [Particle] = [], constraints: [Constraint] = []) {
        self.particles = particles
        self.constraints = constraints
    }
}

/// A single simulation particle (corresponds to a mesh vertex)
public struct Particle: Sendable {
    public var position: Point3D
    public var predicted: Point3D
    public var velocity: Point3D
    public var inverseMass: Float  // 0 = pinned (infinite mass)

    public init(position: Point3D, inverseMass: Float) {
        self.position = position
        self.predicted = position
        self.velocity = .zero
        self.inverseMass = inverseMass
    }
}

/// A constraint between particles
public struct Constraint: Sendable {
    public enum Kind: Sendable {
        case distance(restLength: Float)
        case bend(restAngle: Float)
    }

    public var particles: [Int]     // Indices into particle array
    public var kind: Kind
    public var compliance: Float    // XPBD compliance (inverse stiffness)
    public var lambda: Float = 0    // Lagrange multiplier accumulator

    public init(particles: [Int], kind: Kind, compliance: Float) {
        self.particles = particles
        self.kind = kind
        self.compliance = compliance
    }
}

// MARK: - Cloth state initialization from pattern + material

extension ClothState {
    /// Create cloth state from a triangulated pattern piece and material properties.
    ///
    /// Each vertex becomes a particle. Each triangle edge becomes a distance constraint.
    /// Adjacent triangles sharing an edge generate bend constraints.
    public static func fromMesh(
        positions: [Point3D],
        indices: [UInt32],
        material: FabricMaterial,
        pinnedVertices: Set<Int> = []
    ) -> ClothState {
        // Create particles
        let areaPerVertex = estimateAreaPerVertex(positions: positions, indices: indices)
        let particles = positions.enumerated().map { i, pos in
            let mass = material.weightPerArea * areaPerVertex[i] / 10000.0 // g/m² → g/cm²
            let invMass: Float = pinnedVertices.contains(i) ? 0 : (mass > 0 ? 1.0 / mass : 0)
            return Particle(position: pos, inverseMass: invMass)
        }

        // Create distance constraints from edges
        var edgeSet = Set<EdgeIndex>()
        var constraints: [Constraint] = []

        for i in stride(from: 0, to: indices.count, by: 3) {
            let tri = [Int(indices[i]), Int(indices[i+1]), Int(indices[i+2])]
            for e in 0..<3 {
                let edge = EdgeIndex(tri[e], tri[(e+1) % 3]).canonical
                if edgeSet.insert(edge).inserted {
                    let restLength = length(positions[edge.a] - positions[edge.b])
                    let stretchCompliance = 1.0 / (material.stretchWarp * 1000) // Convert to XPBD compliance
                    constraints.append(Constraint(
                        particles: [edge.a, edge.b],
                        kind: .distance(restLength: restLength),
                        compliance: stretchCompliance
                    ))
                }
            }
        }

        // TODO: Add bend constraints from adjacent triangle pairs
        // This requires building an adjacency structure to find shared edges

        return ClothState(particles: particles, constraints: constraints)
    }

    private static func estimateAreaPerVertex(positions: [Point3D], indices: [UInt32]) -> [Float] {
        var areas = [Float](repeating: 0, count: positions.count)
        for i in stride(from: 0, to: indices.count, by: 3) {
            let i0 = Int(indices[i])
            let i1 = Int(indices[i+1])
            let i2 = Int(indices[i+2])
            let triArea = length(cross(positions[i1] - positions[i0], positions[i2] - positions[i0])) * 0.5
            let third = triArea / 3.0
            areas[i0] += third
            areas[i1] += third
            areas[i2] += third
        }
        return areas
    }
}
