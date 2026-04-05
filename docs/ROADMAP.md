# Cleo 3D — Milestone Roadmap

## Phase B: MVP Vertical Slice

### Milestone 1: Foundation (Slices 1-3)
**Goal**: Render something on screen with Metal.

#### Slice 1: App Shell + Metal Viewport
- **Output**: macOS app window with an empty Metal viewport that clears to dark gray
- **Acceptance**: App launches, MTKView renders, camera orbit/pan/zoom works
- **Dependencies**: None (starting point)
- **Workstream**: Rendering
- **Files**: App.swift, MainWindow.swift, MetalRenderer.swift, Shaders.metal, Camera.swift

#### Slice 2: Avatar Rendering
- **Output**: Static humanoid avatar mesh rendered in viewport with lighting
- **Acceptance**: OBJ avatar loads, renders with flat shading + directional light, camera orbits around it
- **Dependencies**: Slice 1
- **Workstream**: Rendering + Avatar
- **Files**: OBJImporter.swift, TriangleMesh.swift, Avatar.swift, Shaders.metal (lighting)

#### Slice 3: Ground Grid + Coordinate System
- **Output**: Grid plane, axis indicator, depth-sorted rendering
- **Acceptance**: Grid renders below avatar, axes visible, no z-fighting
- **Dependencies**: Slice 1
- **Workstream**: Rendering

### Milestone 2: Pattern System (Slices 4-6)
**Goal**: Create and edit 2D pattern pieces.

#### Slice 4: 2D Pattern Workspace
- **Output**: Split-pane with 2D canvas on left, 3D viewport on right
- **Acceptance**: Can pan/zoom 2D canvas, grid visible, independent from 3D viewport
- **Dependencies**: Slice 1
- **Workstream**: UI + Pattern
- **Files**: PatternEditor.swift, PatternCanvas.swift, MainWindow.swift (split pane)

#### Slice 5: Pattern Piece Creation + Editing
- **Output**: Create rectangular pieces, move vertices, add/delete points
- **Acceptance**: Click to create piece, drag vertices, pieces display with fill + outline
- **Dependencies**: Slice 4
- **Workstream**: Pattern
- **Files**: PatternPiece.swift, PatternEditorTools.swift, EditAction.swift

#### Slice 6: Pattern Piece 3D Placement
- **Output**: Pattern pieces appear as flat panels in 3D viewport around avatar
- **Acceptance**: Each 2D piece has a corresponding 3D flat mesh, positioned via initial placement transform
- **Dependencies**: Slice 2, Slice 5
- **Workstream**: Pattern + Rendering
- **Files**: PatternMeshGenerator.swift, SceneGraph.swift

### Milestone 3: Seam System (Slices 7-8)
**Goal**: Connect pattern pieces with sewing relationships.

#### Slice 7: Seam Assignment
- **Output**: Select two edges across pieces, create a seam relationship
- **Acceptance**: Click edge on piece A, click edge on piece B, seam created, visualized as colored line in 2D
- **Dependencies**: Slice 5
- **Workstream**: Seam
- **Files**: SeamGraph.swift, SeamEdge.swift, SeamTool.swift

#### Slice 8: Seam Visualization in 3D
- **Output**: Seam connections visible as lines in 3D viewport
- **Acceptance**: Lines connect corresponding edges in 3D space, color-coded by seam
- **Dependencies**: Slice 6, Slice 7
- **Workstream**: Seam + Rendering

### Milestone 4: Cloth Simulation (Slices 9-12)
**Goal**: Garment drapes on avatar.

#### Slice 9: Particle System Setup
- **Output**: Pattern piece meshes converted to particle systems with mass
- **Acceptance**: Each vertex becomes a particle, triangle mesh preserved, mass from material weight
- **Dependencies**: Slice 6
- **Workstream**: Simulation
- **Files**: XPBDSolver.swift, Particle.swift, Constraint.swift

#### Slice 10: Distance + Bend Constraints
- **Output**: Cloth maintains shape under gravity
- **Acceptance**: Dropping a single panel — it falls but doesn't stretch infinitely, edges maintain length
- **Dependencies**: Slice 9
- **Workstream**: Simulation

#### Slice 11: Avatar Collision
- **Output**: Cloth collides with avatar body
- **Acceptance**: Panel dropped on avatar wraps around instead of falling through
- **Dependencies**: Slice 2 (collision bodies), Slice 10
- **Workstream**: Simulation + Avatar
- **Files**: CollisionBody.swift, CollisionDetection.swift

#### Slice 12: Seam Constraints (Assembly)
- **Output**: Sewed panels pull together during simulation
- **Acceptance**: Two panels with a seam constraint are pulled together as simulation runs, forming a garment shape
- **Dependencies**: Slice 7, Slice 10
- **Workstream**: Simulation + Seam

### Milestone 5: Material System (Slice 13)
**Goal**: Fabric properties affect drape.

#### Slice 13: Material Properties + Presets
- **Output**: Inspector panel for material editing, presets selectable
- **Acceptance**: Switching cotton → silk visibly changes drape stiffness, weight affects gravity pull
- **Dependencies**: Slice 10
- **Workstream**: Material + UI
- **Files**: FabricMaterial.swift, MaterialEditor.swift, MaterialPresets.swift

### Milestone 6: Persistence + Export (Slices 14-16)
**Goal**: Save work, export results.

#### Slice 14: Project Save/Load
- **Output**: Save scene to .cleo file, reopen it
- **Acceptance**: Save → close → reopen produces identical scene state, round-trip test passes
- **Dependencies**: Slice 7 (full scene state exists)
- **Workstream**: Persistence
- **Files**: ProjectDocument.swift, CodableConformances.swift, ProjectFormat.swift

#### Slice 15: Undo/Redo
- **Output**: Cmd+Z / Cmd+Shift+Z for pattern edits and seam changes
- **Acceptance**: Create piece → undo → piece gone → redo → piece back
- **Dependencies**: Slice 5, Slice 7
- **Workstream**: State Management
- **Files**: UndoManager integration, EditAction.swift

#### Slice 16: OBJ + DXF Export
- **Output**: Export 3D garment to OBJ, 2D patterns to DXF
- **Acceptance**: Exported OBJ opens in Blender, exported DXF opens in AutoCAD/LibreCAD
- **Dependencies**: Slice 12 (simulated garment exists)
- **Workstream**: Import/Export
- **Files**: OBJExporter.swift, DXFExporter.swift

### Milestone 7: Polish + Validation (Slices 17-19)
**Goal**: Stable, benchmarked, installable.

#### Slice 17: Simulation Controls + UI Polish
- **Output**: Play/pause/reset buttons, simulation speed, viewport toolbar
- **Acceptance**: User can control simulation lifecycle, tools are discoverable
- **Dependencies**: Slice 12
- **Workstream**: UI

#### Slice 18: Test Suite + Benchmarks
- **Output**: Unit tests, integration tests, performance benchmarks
- **Acceptance**: All tests pass, benchmarks captured on M1 Max, perf targets met
- **Dependencies**: All slices
- **Workstream**: QA

#### Slice 19: Packaging + Documentation
- **Output**: Installable .app, README with build instructions, sample project
- **Acceptance**: Another engineer can clone repo, build, run, open sample project
- **Dependencies**: All slices
- **Workstream**: DevOps

---

## Critical Path

```
Slice 1 (App Shell)
  → Slice 2 (Avatar) → Slice 6 (3D Panels) → Slice 11 (Collision)
  → Slice 4 (2D Editor) → Slice 5 (Pattern Edit) → Slice 7 (Seams)
                                                       → Slice 12 (Seam Constraints)
  → Slice 9 (Particles) → Slice 10 (Constraints) → Slice 12 (Assembly)
                                                       → Slice 13 (Materials)
                                                       → Slice 14 (Save/Load)
                                                       → Slice 16 (Export)
```

**Critical path**: 1 → 2 → 6 → 9 → 10 → 11 → 12 → 14 → 16 → 18 → 19

Slices 3, 4, 5, 7, 13, 15, 17 can be parallelized off the critical path.

---

## First Two Weeks (Concrete Work)

### Week 1: Render + Pattern Foundation
| Day | Slice | Deliverable |
|-----|-------|-------------|
| 1 | 1 | App shell, Metal viewport, camera controls |
| 2 | 2 | OBJ importer, avatar rendering |
| 2 | 3 | Ground grid (parallel with Slice 2) |
| 3 | 4 | 2D pattern workspace, split pane |
| 4 | 5 | Pattern piece creation and vertex editing |
| 5 | 6 | Pattern pieces as 3D flat panels |

### Week 2: Seams + Simulation
| Day | Slice | Deliverable |
|-----|-------|-------------|
| 6 | 7 | Seam assignment tool |
| 7 | 8 | Seam visualization in 3D |
| 7 | 9 | Particle system from pattern mesh |
| 8 | 10 | Distance + bend constraints |
| 9 | 11 | Avatar collision detection |
| 10 | 12 | Seam assembly constraints |

### Week 3-4: Materials, Persistence, Polish
Slices 13-19 complete the MVP.
