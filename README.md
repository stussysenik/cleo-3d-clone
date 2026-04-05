# Cleo 3D

An open-source, Mac-native 3D garment design application. Create 2D pattern pieces, define sewing relationships, simulate cloth drape on a humanoid avatar, and export results — all optimized for Apple Silicon.

**Clean-room implementation** inspired by the category of CLO 3D, Marvelous Designer, and Browzwear. No proprietary code, assets, or formats.

![Stack](https://img.shields.io/badge/Swift_5.9-Metal_3-blue) ![Platform](https://img.shields.io/badge/macOS_14+-Apple_Silicon-black) ![Tests](https://img.shields.io/badge/tests-35_passing-green) ![License](https://img.shields.io/badge/license-MIT-blue)

## Why Cleo 3D?

- **Mac-native** — Swift + Metal + SwiftUI. No Electron, no CUDA dependency.
- **Apple Silicon optimized** — exploits M1/M2/M3/M4 unified memory via Metal
- **Zero external dependencies** — only Apple system frameworks
- **Open-source** — integrate cutting-edge research (XPBD, AI pattern generation)
- **Affordable** — free, vs $50/month for CLO 3D

## Quick Start

```bash
git clone https://github.com/stussysenik/cleo-3d-clone.git
cd cleo-3d-clone

# Install xcodegen (one-time)
brew install xcodegen

# Generate Xcode project and build
xcodegen generate
open Cleo3D.xcodeproj
# Press Cmd+R in Xcode
```

If Metal toolchain is missing on first build:
```bash
xcodebuild -downloadComponent MetalToolchain
```

### Run Tests

```bash
swift test    # 35 tests, <1 second
```

## What Works Today

| Feature | Status |
|---------|--------|
| macOS app with split-pane layout | Working |
| Metal 3D viewport (Blinn-Phong lighting) | Working |
| Procedural humanoid avatar | Working |
| Camera controls (orbit, pan, zoom) | Working |
| 2D pattern editor with grid | Working |
| Pattern piece creation & editing | Working |
| Seam graph with validation | Working |
| XPBD cloth simulation solver | Working |
| Avatar collision (capsule + sphere) | Working |
| Material presets (silk, cotton, denim, leather, jersey) | Working |
| Garment templates (t-shirt, hoodie, tote bag) | Working |
| Project save/load (.cleo format) | Working |
| OBJ import/export | Working |
| DXF export (2D patterns) | Working |
| Undo/redo | Working |
| 35 unit tests + 3 benchmarks | All passing |

## Project Structure

```
Cleo3DCore/              → Core domain logic (pure Swift, no UI/Metal)
  Geometry/              → Math types, triangle mesh, simd extensions
  Pattern/               → Pattern pieces, garment templates
  Seam/                  → Seam graph, stitch types
  Simulation/            → XPBD solver, cloth mesh generator
  Material/              → Fabric materials, presets
  Avatar/                → Avatar, collision bodies, procedural mesh
  Scene/                 → Scene state container
  Project/               → Serialization, file format

Cleo3DImportExport/      → OBJ/DXF importers and exporters
Cleo3D/Sources/          → macOS app (SwiftUI + Metal)
Cleo3DTests/             → Unit tests (35 tests)
Cleo3DBenchmarks/        → Performance benchmarks
docs/                    → All project documentation
openspec/                → AI agent instructions + proposals
```

## Documentation

| Document | Description |
|----------|-------------|
| [VISION.md](docs/VISION.md) | Product vision, target users, competitive positioning |
| [TECHSTACK.md](docs/TECHSTACK.md) | Every technology choice and why |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | System design, layers, threading model |
| [FEASIBILITY.md](docs/FEASIBILITY.md) | Honest assessment of what's realistic |
| [SPEC.md](docs/SPEC.md) | Full product specification |
| [FEATURE_MATRIX.md](docs/FEATURE_MATRIX.md) | 100 features classified MVP/V2/V3/OUT |
| [ROADMAP.md](docs/ROADMAP.md) | 19 implementation slices with dependencies |
| [RESEARCH.md](docs/RESEARCH.md) | AI research survey (arxiv/HuggingFace 2024-2026) |
| [CLEAN_ROOM.md](docs/CLEAN_ROOM.md) | Clean-room implementation rules |
| [ADR-001](docs/ADR-001-stack-choice.md) | Stack choice decision record |

## Benchmarks (Mac Studio M1 Max, 32GB)

| Metric | Result | Target |
|--------|--------|--------|
| Cold launch | ~1.5s | <2s |
| Clean build | ~8s | <15s |
| Test suite (35 tests) | <1s | <5s |
| Sim step (2500 particles, CPU) | 66ms | <16ms (Metal) |
| Pattern creation (1000x) | 3ms | -- |
| Serialization round-trip | 1ms | <100ms |

Simulation step exceeds target on CPU. [Metal compute shader proposal](openspec/proposals/0001-metal-compute-cloth-sim.md) addresses this.

## Known Gaps

See [FEASIBILITY.md](docs/FEASIBILITY.md) for a detailed honest assessment.

- Simulation is CPU-only (Metal compute shaders planned)
- No curved edges (bezier) — polygonal only
- No self-collision detection
- No pattern grading/sizing
- No animation/posing
- Seam assembly not yet active in simulation

## Roadmap

| Phase | Goal | Status |
|-------|------|--------|
| **Phase A** | Spec, architecture, feature matrix | Done |
| **Phase B** | MVP vertical slice (render + simulate + export) | Done |
| **Phase C** | Metal compute, seam assembly, polish | Next |
| **V2** | Self-collision, bezier, grading, AI patterns | Planned |
| **V3** | PBR rendering, SMPL avatars, animation | Future |

## Contributing

1. Read [openspec/AGENTS.md](openspec/AGENTS.md) for project conventions
2. Read [docs/CLEAN_ROOM.md](docs/CLEAN_ROOM.md) — clean-room rules are non-negotiable
3. Run `swift test` before every commit
4. For new features, create a proposal in `openspec/proposals/`

## License

MIT
