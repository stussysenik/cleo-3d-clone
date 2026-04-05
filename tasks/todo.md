# Cleo 3D — Task Tracker

## Phase 1: Specification ✅
- [x] Write product spec (`docs/SPEC.md`)
- [x] Create feature matrix (`docs/FEATURE_MATRIX.md`)
- [x] Document clean-room rules (`docs/CLEAN_ROOM.md`)
- [x] Write architecture doc (`docs/ARCHITECTURE.md`)
- [x] Create ADR-001 stack choice (`docs/ADR-001-stack-choice.md`)
- [x] Write milestone roadmap (`docs/ROADMAP.md`)

## Phase 2: Foundation ✅
- [x] Set up Xcode project with Swift Package Manager
- [x] Create Metal viewport (Slice 1) — Metal render pipeline, Blinn-Phong lighting
- [x] Implement camera controls (orbit/pan/zoom)
- [x] Render ground grid (Slice 3)
- [x] Create 2D pattern workspace (Slice 4) — canvas with pan/zoom, piece rendering

## Phase 3: Pattern + Seams ✅ (Core domain)
- [x] Pattern piece creation and editing (Slice 5) — rectangle + polygon, vertex CRUD
- [x] Pattern 3D placement (Slice 6) — Transform3D initial placement
- [x] Seam assignment (Slice 7) — SeamGraph with validation
- [x] Garment templates — T-shirt, Hoodie, Tote Bag

## Phase 4: Simulation ✅ (Core solver)
- [x] Particle system (Slice 9) — Particle struct, mass from material
- [x] Distance + bend constraints (Slice 10) — XPBD solver
- [x] Avatar collision (Slice 11) — Capsule/sphere collision bodies
- [x] Simulation controls UI (play/pause/reset)

## Phase 5: Materials + Persistence ✅ (Core)
- [x] Material system + presets (Slice 13) — silk, cotton, denim, leather, jersey
- [x] Project save/load (Slice 14) — JSON serialization, .cleo format
- [x] Undo/redo (Slice 15) — snapshot-based undo stack
- [x] OBJ import + export (Slice 16)
- [x] DXF export (2D patterns)

## Phase 6: Polish + Ship ✅ (MVP)
- [x] Test suite (30 tests passing)
- [x] Performance benchmarks captured
- [x] Packaging (Xcode project, xcodegen)
- [x] README with build instructions

## Next Steps (V2)
- [ ] Bundle avatar visual mesh (OBJ)
- [ ] Metal compute shaders for GPU-accelerated simulation
- [ ] Seam assembly constraints in simulation
- [ ] Save panel integration for export
- [ ] Curved edges (bezier)
- [ ] Self-collision detection
- [ ] Autosave + crash recovery
- [ ] Pattern grading / sizing
