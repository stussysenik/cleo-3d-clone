# Cleo 3D — Technical Architecture

## System Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     macOS Application                        │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │  2D Pattern   │  │  3D Viewport │  │    Inspector     │  │
│  │  Editor       │  │  (MTKView)   │  │    Panels        │  │
│  │  (SwiftUI)    │  │              │  │    (SwiftUI)     │  │
│  └──────┬───────┘  └──────┬───────┘  └────────┬─────────┘  │
│         │                  │                    │            │
│  ┌──────┴──────────────────┴────────────────────┴─────────┐ │
│  │                    Scene Graph                          │ │
│  │  (SceneNode tree with transforms, meshes, materials)    │ │
│  └──────────────────────┬──────────────────────────────────┘ │
│                         │                                    │
│  ┌──────────┬───────────┼───────────┬──────────────────────┐ │
│  │          │           │           │                      │ │
│  ▼          ▼           ▼           ▼                      │ │
│ Pattern   Seam      Simulation   Material    Avatar        │ │
│ System    Graph     Engine       System      System        │ │
│           │           │                        │           │ │
│           │     ┌─────┴─────┐                  │           │ │
│           │     │   XPBD    │                  │           │ │
│           │     │   Solver  │                  │           │ │
│           │     │  (Metal   │                  │           │ │
│           │     │  Compute) │                  │           │ │
│           │     └───────────┘                  │           │ │
│  ┌────────┴────────────────────────────────────┴─────────┐ │
│  │              Persistence Layer                         │ │
│  │  (Project save/load, undo/redo, import/export)        │ │
│  └───────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
         │                    │
    ┌────┴────┐         ┌────┴────┐
    │  Metal  │         │  File   │
    │  GPU    │         │  System │
    └─────────┘         └─────────┘
```

## Layer Architecture

### Layer 1: Presentation (SwiftUI + AppKit + Metal)

**Responsibility**: User interaction, rendering, input handling.

| Component | Technology | Notes |
|-----------|-----------|-------|
| Main Window | SwiftUI `WindowGroup` | Split-pane layout |
| 2D Pattern Editor | SwiftUI Canvas / custom view | Vector drawing, pan/zoom |
| 3D Viewport | `MTKView` via `NSViewRepresentable` | Metal render loop |
| Inspector Panels | SwiftUI `Form` / `List` | Material props, transform, seam info |
| Toolbar | SwiftUI `.toolbar` | Tool selection |
| Menu Bar | SwiftUI `CommandGroup` | Standard macOS menus |

**Key decisions:**
- The 3D viewport is an `MTKView` wrapped in `NSViewRepresentable` — this gives us full Metal control while embedding in SwiftUI layout
- The 2D editor uses SwiftUI Canvas for vector drawing (pattern outlines, seam lines)
- Inspector panels are pure SwiftUI — declarative, fast to iterate

### Layer 2: State Management

**Responsibility**: Application state, undo/redo, selection, tool modes.

```swift
@Observable
final class ProjectDocument: ObservableObject {
    var scene: Scene                    // Full scene graph
    var selection: SelectionState       // What's selected
    var activeTool: Tool                // Current tool mode
    var simulationState: SimulationState
    private var undoManager: UndoManager

    func apply(_ action: EditAction) {
        // Record undo, apply to scene, notify views
    }
}
```

**Pattern:**
- Single `ProjectDocument` owns all state
- `EditAction` enum describes every mutation
- `UndoManager` integration for native macOS undo/redo
- `@Observable` drives SwiftUI updates

### Layer 3: Domain Model (Cleo3DCore)

**Responsibility**: Pure domain logic. No UI, no rendering, no I/O.

#### 3.1 Geometry Types

```swift
/// 2D point in pattern space (centimeters)
typealias Point2D = SIMD2<Float>

/// 3D point in world space (centimeters)
typealias Point3D = SIMD3<Float>

/// Triangle mesh for 3D representation
struct TriangleMesh: Codable {
    var positions: [Point3D]
    var normals: [Point3D]
    var uvs: [Point2D]
    var indices: [UInt32]       // Triangle list
}

/// Half-edge mesh for topology operations
struct HalfEdgeMesh {
    var vertices: [Vertex]
    var halfEdges: [HalfEdge]
    var faces: [Face]
}
```

#### 3.2 Pattern System

```swift
struct PatternPiece: Identifiable, Codable {
    let id: UUID
    var name: String
    var outline: [Point2D]              // Ordered boundary vertices
    var grainDirection: Point2D          // Unit vector
    var position2D: Point2D             // Position in 2D workspace
    var rotation2D: Float               // Radians
    var initialPlacement3D: Transform3D // Where to place around avatar
}
```

#### 3.3 Seam Graph

```swift
struct SeamEdge: Codable {
    let pieceA: UUID        // First pattern piece
    let edgeA: EdgeIndex    // Edge on piece A
    let pieceB: UUID        // Second pattern piece
    let edgeB: EdgeIndex    // Edge on piece B
    var stitchType: StitchType
}

struct SeamGraph: Codable {
    var seams: [SeamEdge]

    func connectedPieces(from piece: UUID) -> [UUID]
    func validate() -> [SeamError]  // Check topology consistency
}
```

#### 3.4 Material System

```swift
struct FabricMaterial: Codable, Identifiable {
    let id: UUID
    var name: String

    // Physical properties
    var weightPerArea: Float    // g/m², e.g., 150 for cotton
    var stretchWarp: Float      // 0-1, resistance to stretch along grain
    var stretchWeft: Float      // 0-1, resistance to stretch across grain
    var bendStiffness: Float    // Resistance to bending
    var shearStiffness: Float   // Resistance to diagonal deformation
    var friction: Float         // Cloth-body friction coefficient

    // Presets
    static let cotton = FabricMaterial(...)
    static let silk = FabricMaterial(...)
    static let denim = FabricMaterial(...)
    static let leather = FabricMaterial(...)
}
```

#### 3.5 Simulation Engine

```swift
/// XPBD (Extended Position-Based Dynamics) cloth solver
/// Reference: Macklin et al., "XPBD: Position-Based Simulation of Compliant
///            Constrained Dynamics" (2016)
struct XPBDSolver: ClothSolver {
    var substeps: Int = 10
    var gravity: Point3D = Point3D(0, -980, 0)  // cm/s²

    struct Particle {
        var position: Point3D
        var previousPosition: Point3D
        var velocity: Point3D
        var inverseMass: Float          // 0 = pinned
    }

    struct Constraint {
        enum Kind {
            case distance(restLength: Float)
            case bend(restAngle: Float)
            case collision(body: CollisionBody)
        }
        var particleIndices: [Int]
        var kind: Kind
        var compliance: Float           // Inverse stiffness (from material)
    }

    mutating func step(dt: Float, scene: inout SimulationScene) {
        let subDt = dt / Float(substeps)
        for _ in 0..<substeps {
            // 1. Apply external forces (gravity)
            // 2. Predict positions
            // 3. Solve constraints (distance, bend, collision)
            // 4. Update velocities
            // 5. Apply friction
        }
    }
}
```

#### 3.6 Avatar System

```swift
struct Avatar: Codable {
    var mesh: TriangleMesh              // Visual mesh (high-res)
    var collisionBodies: [CollisionBody] // Simplified collision shapes
    var transform: Transform3D
}

enum CollisionBody: Codable {
    case sphere(center: Point3D, radius: Float)
    case capsule(pointA: Point3D, pointB: Point3D, radius: Float)
    case mesh(SimplifiedMesh)           // Low-poly collision mesh
}
```

### Layer 4: Rendering (Metal)

**Responsibility**: GPU rendering pipeline, compute shaders.

#### Render Pipeline

```
Per Frame:
  1. Update cloth simulation (Metal compute)
  2. Update vertex buffers
  3. Render pass:
     a. Ground grid (line primitives)
     b. Avatar mesh (solid, lit)
     c. Garment mesh (solid, lit, with wireframe overlay)
     d. Seam visualization (line primitives)
     e. Selection highlights
     f. UI overlay (gizmos, axes)
```

#### Metal Buffer Strategy (Unified Memory)

```swift
// Triple-buffered for CPU writes + GPU reads without stalls
let particleBuffers: [MTLBuffer]  // 3 buffers, rotated per frame
// storageModeShared = CPU and GPU share same physical memory on M1 Max
// No copy needed — this is the unified memory advantage
let buffer = device.makeBuffer(
    length: particleCount * MemoryLayout<Particle>.stride,
    options: .storageModeShared
)
```

### Layer 5: Persistence

**Responsibility**: Project file format, undo/redo, import/export.

#### Project Format (.cleo)

```
project.cleo (ZIP archive)
├── manifest.json          // Version, metadata
├── scene.json             // Scene graph, transforms
├── patterns/              // Pattern pieces
│   ├── front_bodice.json
│   └── back_bodice.json
├── seams.json             // Seam graph
├── materials.json         // Material definitions
├── avatar/
│   ├── mesh.bin           // Binary vertex data
│   └── collision.json     // Collision body definitions
└── thumbnail.png          // Preview image
```

**Versioning**: `manifest.json` includes format version. Migrations handle older versions.

---

## Performance Budget

| Resource | Budget | Justification |
|----------|--------|---------------|
| Startup RAM | <200MB | App shell + default avatar |
| Working RAM (simple garment) | <1GB | Mesh data + simulation buffers |
| Working RAM (complex garment) | <2GB | Still well within 32GB |
| GPU memory (simulation buffers) | <500MB | Shared with unified memory |
| Frame time (idle viewport) | <16ms (60fps) | Smooth interaction |
| Frame time (simulation active) | <33ms (30fps) | Acceptable during sim |
| Simulation step (5k particles) | <5ms | Real-time at 30fps with headroom |
| Simulation step (50k particles) | <16ms | May need GPU compute |
| Cold launch | <2s | Native binary, minimal init |
| Project save (simple) | <500ms | Background thread |
| Project open (simple) | <1s | Streaming where possible |

---

## Threading Model

```
Main Thread (UI)
├── SwiftUI view updates
├── Input handling
├── Selection state
└── Undo/redo management

Render Thread (Metal)
├── MTKView delegate callbacks
├── Command buffer encoding
├── Frame presentation
└── Per-frame buffer rotation

Simulation Thread (dedicated)
├── XPBD solver stepping
├── Collision detection
├── Constraint solving
└── Position writeback to shared buffer

IO Thread (async)
├── Project save/load
├── Import/export
└── Avatar mesh loading
```

**Synchronization:**
- Simulation writes to particle buffer N, render reads from buffer N-1 (triple buffering)
- Scene graph mutations happen on main thread, copied to render thread atomically
- No locks on hot path — use atomic swaps and ring buffers

---

## Key Technical Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| XPBD solver insufficient quality | Medium | High | Start with simple garments, tune incrementally, have FEM fallback path |
| Self-collision too expensive | High | Medium | Defer to V2, simple garments don't self-collide much |
| Metal compute shader complexity | Medium | Medium | Start with CPU solver, move to GPU when proven |
| SwiftUI performance for 2D editor | Low | Medium | Fall back to AppKit NSView if needed |
| Project format migration breaks | Low | High | Strong versioning + round-trip tests from day 1 |

---

## Implementation Status (as of 2026-04-05)

### What Was Built

| Component | Planned | Actual | Delta |
|-----------|---------|--------|-------|
| Metal render pipeline | Blinn-Phong, multi-pass | Blinn-Phong, single pass with grid | Wireframe overlay deferred |
| 3D viewport | MTKView + orbital camera | ViewportMetalView subclass + OrbitalCamera | Mouse handling via NSView subclass (better than planned) |
| 2D pattern editor | SwiftUI Canvas | SwiftUI Canvas with grid, piece rendering, seam lines | On target |
| Inspector | SwiftUI Form | SwiftUI with piece/material/seam sections | On target |
| Scene graph | Full node hierarchy | Flat Scene struct with arrays | Simpler than planned — sufficient for MVP |
| XPBD solver | GPU compute | CPU only (66ms/2500 particles) | Metal compute deferred, CPU works for validation |
| Cloth mesh gen | Grid-based with polygon clipping | ClothMeshGenerator with point-in-polygon | On target |
| Avatar | OBJ import | ProceduralAvatar (sphere+capsule mesh gen) | Better for zero-dependency first launch |
| Materials | 5 presets | 5 presets (silk, cotton, denim, leather, jersey) | On target |
| Garment templates | None planned initially | T-shirt, hoodie, tote bag | Added per user request |
| Serialization | ZIP archive | Flat JSON | Simpler, sufficient for MVP data sizes |
| Triple buffering | Planned for render | Not yet implemented | Single-buffer works at current complexity |

### Key Architectural Decisions Made During Build

1. **Scene is a struct, not a class** — Value semantics make undo/redo trivial (snapshot the whole scene). Copy-on-write handles performance.

2. **`Cleo3DCore.Scene` not `Scene`** — SwiftUI has its own `Scene` protocol. Full qualification required in app target.

3. **Custom `ViewportMetalView` subclass** — Mouse handling via `NSViewRepresentable` coordinator didn't work (override methods aren't called on NSObject). Custom MTKView subclass is the correct pattern.

4. **`simd_quatf` needs manual Codable** — Apple's simd quaternion type doesn't conform to Codable. Added manual encode/decode via component floats.

5. **Fan triangulation for rendering, grid for simulation** — Viewport renders pattern pieces with simple fan triangulation (fast, sufficient for flat panels). Simulation uses ClothMeshGenerator's dense grid (many particles needed for physics).

6. **`matrix_identity_float4x4` not `Matrix4x4(1)`** — The `simd_float4x4` initializer from scalar is ambiguous. Use the explicit identity constant.

### Lines of Code

```
Swift source:     ~4,000 lines
Metal shaders:       ~80 lines
Tests:              ~350 lines
Documentation:    ~2,000 lines
Total:            ~6,500 lines
```
