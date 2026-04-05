# OpenSpec: AI Agent Instructions for Cleo 3D

## Project Context

Cleo 3D is a Mac-native 3D garment design application built with Swift + Metal + SwiftUI. It lets fashion designers create 2D pattern pieces, define sewing relationships, simulate cloth drape on an avatar, and export results.

**Target machine:** Mac Studio M1 Max, 32GB unified memory
**Stack:** Swift 5.9, Metal 3, SwiftUI + AppKit hybrid, zero external dependencies

## Key Files

| Purpose | File |
|---------|------|
| Product vision | `docs/VISION.md` |
| Tech stack decisions | `docs/TECHSTACK.md` |
| Architecture | `docs/ARCHITECTURE.md` |
| Feature matrix | `docs/FEATURE_MATRIX.md` |
| Feasibility | `docs/FEASIBILITY.md` |
| Clean-room rules | `docs/CLEAN_ROOM.md` |
| Research survey | `docs/RESEARCH.md` |
| Roadmap | `docs/ROADMAP.md` |
| Full spec | `docs/SPEC.md` |
| Task tracker | `tasks/todo.md` |
| Lessons learned | `tasks/lessons.md` |

## Architecture Overview

```
Cleo3DCore/          → Pure domain logic (no UI, no Metal, no I/O)
  Geometry/          → MathTypes, TriangleMesh, simd extensions
  Pattern/           → PatternPiece, GarmentTemplates
  Seam/              → SeamGraph, SeamEdge, StitchType
  Simulation/        → XPBDSolver, ClothState, ClothMeshGenerator
  Material/          → FabricMaterial (5 presets)
  Avatar/            → Avatar, CollisionBody, ProceduralAvatar
  Scene/             → Scene (root state container)
  Project/           → ProjectFormat, ProjectSerializer

Cleo3DImportExport/  → Import/export adapters
  OBJImporter, OBJExporter, DXFExporter

Cleo3D/Sources/      → macOS app target
  App/               → Cleo3DApp (@main), AppState
  Metal/             → Renderer, Shaders.metal, ShaderTypes.h
  Views/             → MainWindow, PatternEditor, Viewport3D, Inspector, Toolbar
```

## Conventions

### Code Style
- Value types (structs) for domain models
- `SIMD2<Float>` for 2D points, `SIMD3<Float>` for 3D
- `Point2D`, `Point3D`, `Normal3D` type aliases
- Protocols at subsystem boundaries
- `@MainActor` for all UI state
- No force unwraps in production code

### Testing
- Swift Testing framework (`@Suite`, `@Test`, `#expect`)
- Tests in `Cleo3DTests/Unit/`
- Benchmarks in `Cleo3DBenchmarks/`
- Run with `swift test`

### Building
```bash
swift build                    # Core library only
swift test                     # Run all tests
xcodegen generate              # Regenerate Xcode project
xcodebuild -scheme Cleo3D ...  # Build full app with Metal shaders
```

## Clean-Room Rules

**CRITICAL:** This is a clean-room project. See `docs/CLEAN_ROOM.md` for full rules.

- NEVER reference CLO 3D source code, internal docs, or proprietary formats
- NEVER parse .zprj, .zpac, or other competitor file formats
- NEVER copy UI text, labels, or branding from competitors
- DO reference published academic papers (XPBD, PBD, cloth simulation)
- DO reference publicly available feature descriptions
- DO use open standards (OBJ, DXF, glTF)

## OpenSpec Workflow

### Creating a Proposal

When adding a new capability or making architectural changes:

1. Create a proposal file: `openspec/proposals/NNNN-short-name.md`
2. Include: problem statement, proposed solution, alternatives considered, acceptance criteria
3. Reference specific files and line numbers affected
4. Get approval before implementing

### Proposal Template

```markdown
# Proposal: [Title]

## Status: Draft | Approved | Implemented | Archived

## Problem
[What's wrong or missing]

## Proposed Solution
[What to build and how]

## Alternatives Considered
[What else was evaluated and why rejected]

## Files Affected
[Specific paths and line ranges]

## Acceptance Criteria
- [ ] [Specific, testable condition]
- [ ] [Another condition]

## Risks
[What could go wrong]
```

### Applying a Proposal

1. Implement changes per the approved proposal
2. Run `swift test` — all tests must pass
3. Run `xcodebuild` — app must build
4. Update `tasks/todo.md` with completion
5. Update the proposal status to "Implemented"

## Common Tasks

### Adding a new garment template
1. Add factory method to `Cleo3DCore/Sources/Pattern/GarmentTemplates.swift`
2. Define pattern pieces with vertices, grain direction, initial placement
3. Define seam relationships
4. Add to `allTemplates` array
5. Add menu item in `Cleo3DApp.swift`
6. Test: `swift test` should still pass

### Adding a new material preset
1. Add static property to `FabricMaterial` extension in `FabricMaterial.swift`
2. Add to `allPresets` array
3. Properties: weightPerArea, stretchWarp/Weft, bendStiffness, shearStiffness, friction, damping

### Adding a new export format
1. Create `Cleo3DImportExport/Sources/NewFormatExporter.swift`
2. Implement as a pure function: `static func export(_ data: ...) -> String/Data`
3. Wire save panel in `AppState.swift` `exportNewFormat()` method
4. Add menu item in `Cleo3DApp.swift`
5. Add test in `Cleo3DTests/Unit/`

### Modifying the simulation solver
1. All solver code is in `Cleo3DCore/Sources/Simulation/`
2. `XPBDSolver` is the main solver — stateless, takes `ClothState` inout
3. `ClothState` holds particles and constraints
4. `ClothMeshGenerator` converts 2D patterns to simulation meshes
5. After changes, run benchmarks: `swift test --filter BenchmarkTests`
6. Document any parameter changes in commit message
