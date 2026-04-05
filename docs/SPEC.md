# Spec: Cleo 3D — Open-Source Garment Design Application

## Objective

Build a Mac-first 3D garment design application that reproduces the core user value of CLO 3D: letting fashion designers and technical pattern makers create 2D garment patterns, define sewing relationships, simulate cloth drape on a humanoid avatar, and iterate on material properties — all in a responsive, native macOS application optimized for Apple Silicon.

### Target User
Fashion designers, technical pattern makers, and garment engineers who need to:
- Draft 2D pattern pieces with precision
- Visualize how flat patterns become 3D garments
- Iterate on fit and drape without physical prototypes
- Export patterns and 3D models for production workflows

### Target Machine
- Mac Studio with Apple M1 Max
- 32 GB unified memory
- macOS 14+ (Sonoma or later)

### Success Looks Like
A designer can open Cleo 3D, create pattern pieces for a simple garment (e.g., a t-shirt), assign seams between panels, place them around an avatar, run cloth simulation, adjust fabric stiffness/weight, see the garment drape realistically, save their work, and export to OBJ/DXF.

---

## Tech Stack

| Subsystem | Choice | Version | Justification |
|-----------|--------|---------|---------------|
| Language | Swift | 5.9+ | Native Apple Silicon, Metal interop, simd types, Accelerate framework |
| UI Shell | SwiftUI + AppKit hybrid | macOS 14+ | Native macOS look, NSViewRepresentable for Metal views |
| Rendering | Metal | 3.1+ | Only native GPU API on Apple Silicon, unified memory access |
| Shader Language | Metal Shading Language (MSL) | - | Required for Metal pipeline |
| Geometry Math | simd (Swift) + Accelerate | - | Hardware-accelerated vector/matrix ops on ARM |
| Cloth Simulation | Custom XPBD solver | - | Position-Based Dynamics, Metal compute shaders for GPU acceleration |
| Serialization | Codable + custom binary format | - | Versioned project files, human-readable JSON for debug |
| Build System | Swift Package Manager + Xcode | - | Native toolchain, no third-party build system |
| Testing | XCTest + Swift Testing | - | Built-in, no extra deps |
| Asset Pipeline | Custom importers/exporters | - | OBJ, DXF, glTF adapters isolated from core domain |

### Why Not Zig/Go/Elixir?
See `docs/ADR-001-stack-choice.md`. Short version: Metal, SwiftUI, and Accelerate are Swift-native APIs. Any other language adds FFI overhead and loses access to the Apple Silicon optimization story. Zig may be evaluated later for the simulation kernel if profiling shows Swift is insufficient.

---

## Commands

```bash
# Build (release, Apple Silicon native)
xcodebuild -scheme Cleo3D -configuration Release -arch arm64

# Build (debug)
xcodebuild -scheme Cleo3D -configuration Debug

# Run tests
xcodebuild test -scheme Cleo3D -destination 'platform=macOS'

# Run benchmarks
swift test --filter BenchmarkTests

# Open in Xcode
open Cleo3D.xcodeproj

# Clean build
xcodebuild clean -scheme Cleo3D
```

---

## Project Structure

```
Cleo3D/
├── Cleo3DApp/                  → macOS app target
│   ├── App.swift               → @main entry point
│   ├── Views/                  → SwiftUI views
│   │   ├── MainWindow.swift    → Split-pane layout
│   │   ├── PatternEditor/      → 2D pattern workspace
│   │   ├── Viewport3D/         → Metal 3D viewport
│   │   ├── Inspector/          → Property panels
│   │   └── Toolbar/            → Tool selection
│   ├── Metal/                  → Shaders and render pipeline
│   │   ├── Shaders.metal       → Vertex/fragment shaders
│   │   ├── ClothCompute.metal  → Cloth sim compute shaders
│   │   └── Renderer.swift      → Metal render loop
│   └── Resources/              → Assets, default materials, avatars
├── Cleo3DCore/                 → Core domain logic (Swift package)
│   ├── Geometry/               → Mesh, polygon, edge, vertex types
│   ├── Pattern/                → 2D pattern pieces, curves, notches
│   ├── Seam/                   → Seam graph, stitch definitions
│   ├── Simulation/             → Cloth solver (XPBD), constraints
│   ├── Material/               → Fabric properties, presets
│   ├── Avatar/                 → Humanoid model, collision bodies
│   ├── Scene/                  → Scene graph, transforms
│   └── Project/                → Serialization, undo/redo, file format
├── Cleo3DImportExport/         → Import/export adapters (Swift package)
│   ├── OBJExporter.swift
│   ├── DXFExporter.swift
│   ├── OBJImporter.swift
│   └── glTFExporter.swift
├── Cleo3DTests/                → Unit and integration tests
├── Cleo3DBenchmarks/           → Performance benchmarks
├── docs/                       → Specs, ADRs, architecture docs
├── tasks/                      → Task tracking
└── samples/                    → Sample projects, test garments
```

---

## Code Style

### Swift conventions
```swift
// MARK: - Domain types use value semantics where practical
struct PatternPiece: Identifiable, Codable {
    let id: UUID
    var name: String
    var vertices: [SIMD2<Float>]   // 2D outline points
    var edges: [EdgeIndex]
    var grainDirection: SIMD2<Float>

    /// Returns the area in square centimeters
    func area() -> Float {
        // Shoelace formula
        var sum: Float = 0
        for i in vertices.indices {
            let j = (i + 1) % vertices.count
            sum += vertices[i].x * vertices[j].y
            sum -= vertices[j].x * vertices[i].y
        }
        return abs(sum) / 2.0
    }
}

// MARK: - Protocols define subsystem boundaries
protocol ClothSolver {
    func step(dt: Float, scene: inout SimulationScene)
    func reset(scene: inout SimulationScene)
}

// MARK: - Enums for exhaustive state handling
enum SimulationState {
    case idle
    case running(stepCount: Int)
    case paused(stepCount: Int)
    case error(String)
}
```

### Key conventions
- Value types (structs) for domain models, reference types (classes) for long-lived services
- `SIMD2<Float>` for 2D points, `SIMD3<Float>` for 3D, `simd_float4x4` for transforms
- Protocols at subsystem boundaries (solver, renderer, importer/exporter)
- `// MARK:` for file organization, doc comments for public API only
- No force unwraps in production code
- `@MainActor` for all UI state
- `Sendable` conformance for cross-isolation types

---

## Testing Strategy

| Level | Framework | Location | Purpose |
|-------|-----------|----------|---------|
| Unit | Swift Testing | `Cleo3DTests/Unit/` | Geometry math, seam graph logic, serialization round-trips |
| Integration | XCTest | `Cleo3DTests/Integration/` | Scene load → simulate → save → reload cycles |
| Snapshot | Custom | `Cleo3DTests/Snapshot/` | Viewport render comparison (Metal capture) |
| Benchmark | XCTest + custom | `Cleo3DBenchmarks/` | Frame time, sim step time, memory, load time |
| Stress | XCTest | `Cleo3DTests/Stress/` | High-complexity garments, memory pressure |

### Coverage expectations
- Geometry math: >90% line coverage
- Seam graph: >90%
- Serialization: 100% round-trip coverage
- Simulation: behavioral tests (stability, conservation)
- UI: manual testing + snapshot tests for critical states

### Performance benchmarks (target machine: M1 Max 32GB)
| Metric | Target | Failure Threshold |
|--------|--------|-------------------|
| Cold launch | <2s | >5s |
| Scene open (simple garment) | <1s | >3s |
| Viewport FPS (idle) | 60fps | <30fps |
| Viewport FPS (simulation running) | 30fps | <15fps |
| Simulation step (simple garment) | <16ms | >33ms |
| Steady-state RAM | <2GB | >4GB |
| Export OBJ (simple garment) | <1s | >5s |

---

## Boundaries

### Always do
- Run `xcodebuild test` before commits
- Use value types for domain models
- Validate all imported mesh data (degenerate triangles, NaN, etc.)
- Keep simulation and rendering on separate threads
- Version the project file format
- Log assumptions in ADRs
- Profile before optimizing

### Ask first
- Adding any third-party dependency
- Changing the project file format
- Modifying the avatar collision mesh
- Changing simulation solver parameters
- Adding new import/export formats

### Never do
- Copy code, assets, UI text, or branding from CLO 3D or any competitor
- Reverse-engineer proprietary file formats
- Use force-unwrap (`!`) in production code
- Block the main thread with simulation or I/O
- Commit test assets larger than 10MB without approval
- Ship without benchmark evidence

---

## Success Criteria

### MVP (Phase B) — Must all pass
- [ ] User can create rectangular and polygonal 2D pattern pieces
- [ ] User can edit pattern piece vertices (move, add, delete)
- [ ] User can define seam relationships between pattern piece edges
- [ ] Panels can be positioned around a static humanoid avatar
- [ ] Cloth simulation runs and garment drapes on avatar with stable collision
- [ ] Material presets (cotton, silk, denim) visibly affect drape behavior
- [ ] User can orbit, pan, zoom the 3D viewport
- [ ] User can select objects in both 2D and 3D views
- [ ] Save/load project round-trips without data loss
- [ ] Undo/redo works for pattern edits and seam assignments
- [ ] Export to OBJ produces valid mesh
- [ ] Export to DXF produces valid pattern outlines
- [ ] App launches in <2s on Mac Studio M1 Max
- [ ] Viewport holds 60fps with idle scene, 30fps during simulation
- [ ] No crash during a 30-minute continuous demo workflow
- [ ] Another engineer can build and run from written instructions alone

### V2 (Post-MVP) — Tracked but not blocking
- [ ] Curved pattern edges (bezier)
- [ ] Pattern grading / sizing
- [ ] Avatar posing and body measurement adjustment
- [ ] Animation playback
- [ ] Advanced materials (stretch, knit simulation)
- [ ] Rendering presets (realistic fabric visualization)
- [ ] glTF export
- [ ] Autosave and crash recovery
- [ ] Multiple garment layers

---

## Open Questions

1. **Cloth solver choice**: Custom XPBD vs. integrating an existing PBD library? (Research agent investigating)
2. **Avatar format**: What mesh format for the base avatar? OBJ import or bundled binary?
3. **Zig kernel**: Should we extract the simulation hot loop to Zig for potential perf gains, or keep pure Swift for MVP simplicity?
4. **DXF version**: Which DXF version to target? (AutoCAD 2018+ R14?)
5. **Grain direction**: How precisely must grain direction affect simulation in MVP?

---

## Assumptions

```
ASSUMPTIONS I'M MAKING:
1. Target is macOS 14+ (Sonoma) — dropping older OS support
2. Swift 5.9+ with Swift Package Manager (not CocoaPods/Carthage)
3. Metal 3.1 baseline (M1 Max supports Metal 3)
4. Single-user desktop app (no collaboration/cloud in MVP)
5. Static avatar in MVP (no posing/animation)
6. Simple polygon pattern pieces in MVP (no bezier curves)
7. XPBD cloth solver is sufficient quality for garment simulation
8. Project file format is custom (not trying to read .zprj CLO files)
9. OBJ + DXF export covers practical fashion workflows for MVP
10. The bundled avatar is a generic humanoid (not parametric body)
→ Correct me now or I'll proceed with these.
```
