# Cleo 3D

A Mac-first 3D garment design application. Clean-room implementation inspired by the category of CLO 3D, Marvelous Designer, and Browzwear.

## Requirements

- macOS 14.0+ (Sonoma)
- Xcode 15.0+
- Apple Silicon Mac (optimized for M1 Max)
- Metal Toolchain (will prompt to download on first build)

## Quick Start

```bash
# Clone
git clone <repo-url>
cd cleo-3d-clone

# Generate Xcode project (requires xcodegen)
brew install xcodegen  # if not installed
xcodegen generate

# Build and run
open Cleo3D.xcodeproj
# Press Cmd+R in Xcode

# Or build from command line
xcodebuild -project Cleo3D.xcodeproj -scheme Cleo3D -configuration Debug build
```

If the Metal toolchain is missing:
```bash
xcodebuild -downloadComponent MetalToolchain
```

## Run Tests

```bash
# Core domain tests (geometry, patterns, seams, serialization)
swift test

# Full test output
swift test 2>&1 | grep -E "(✔|✘|Test run)"
```

## Project Structure

```
Cleo3D/Sources/          → macOS app (SwiftUI + Metal)
Cleo3DCore/Sources/      → Core domain logic (pure Swift, no UI)
Cleo3DImportExport/      → OBJ/DXF importers and exporters
Cleo3DTests/             → Unit tests
Cleo3DBenchmarks/        → Performance benchmarks
docs/                    → Specs, architecture, ADRs
samples/                 → Sample garment projects
```

## What Works (Current State)

- [x] App shell with split-pane layout (2D editor + 3D viewport + inspector)
- [x] Metal rendering pipeline with Blinn-Phong lighting
- [x] Camera controls (orbit, pan, zoom)
- [x] Ground grid
- [x] Pattern piece creation (rectangle + arbitrary polygon)
- [x] Pattern piece editing (move/add/delete vertices)
- [x] Seam graph (assign, remove, validate sewing relationships)
- [x] Material system with presets (silk, cotton, denim, leather, jersey)
- [x] XPBD cloth simulation solver
- [x] Avatar collision bodies (capsule/sphere approximation)
- [x] Garment templates (t-shirt, hoodie, tote bag)
- [x] Project serialization (save/load .cleo format)
- [x] OBJ import/export
- [x] DXF export (2D patterns)
- [x] Undo/redo
- [x] 30 unit tests passing
- [x] Performance benchmarks

## Known Gaps

- Avatar visual mesh not bundled yet (collision bodies only)
- Simulation is CPU-only (Metal compute shaders planned)
- No curved edges (bezier) — polygonal only
- No self-collision
- No grading/sizing
- No animation/posing
- No autosave/crash recovery
- Export needs save panel UI integration

## Architecture

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for full technical architecture.

**Stack**: Swift 5.9 + Metal + SwiftUI/AppKit hybrid

**Why Swift+Metal**: Metal is the only GPU API on Apple Silicon. Unified memory on M1 Max (32GB shared CPU/GPU) requires Metal's `storageModeShared` buffers. No alternative stack provides native access to this hardware.

## Benchmarks (M1 Max, 32GB)

| Metric | Result |
|--------|--------|
| Build time (clean) | ~8s |
| Test suite (30 tests) | <1s |
| Simulation step (2500 particles, 5 substeps) | 66ms |
| Pattern creation (1000 pieces) | 3ms |
| Serialization round-trip (20 pieces) | 1ms |

Note: Simulation step exceeds 16ms budget on CPU. Metal compute shaders will address this.

## License

[TBD]
