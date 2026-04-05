# Cleo 3D — Technology Stack

## Stack Summary

| Layer | Technology | Why |
|-------|-----------|-----|
| Language | **Swift 5.9+** | Native Apple Silicon, simd types, Metal interop, Accelerate |
| UI Framework | **SwiftUI + AppKit** hybrid | Native macOS look, NSViewRepresentable for Metal |
| GPU API | **Metal 3** | Only GPU API on Apple Silicon, unified memory access |
| Shader Language | **Metal Shading Language (MSL)** | Required for Metal pipelines |
| Physics | **Custom XPBD solver** | Clean-room, tunable, Metal compute ready |
| Math | **simd + Accelerate** | Hardware NEON instructions, vectorized ops |
| Serialization | **Codable + JSON** | Built-in, debuggable, versionable |
| Build System | **Xcode + Swift Package Manager** | Native toolchain, zero third-party build deps |
| Testing | **Swift Testing + XCTest** | Built-in, no extra dependencies |
| Project Generator | **XcodeGen** | Reproducible .xcodeproj from YAML |

## Zero External Dependencies

Cleo 3D has **no third-party Swift packages**. Every dependency is an Apple system framework:

- `SwiftUI` — declarative UI
- `AppKit` — native macOS controls, NSSavePanel, NSTrackingArea
- `MetalKit` — MTKView, Metal device management
- `Metal` — GPU rendering and compute
- `simd` — vector/matrix math (SIMD2, SIMD3, simd_float4x4, simd_quatf)
- `Accelerate` — BLAS, vDSP, hardware-optimized linear algebra
- `Foundation` — Codable, UUID, Date, FileManager
- `UniformTypeIdentifiers` — file type declarations for save/open panels

**Why zero deps?** Every dependency is a maintenance burden, a potential supply chain risk, and a build-time cost. For a domain-specific application like a garment simulator, the system frameworks provide everything we need. We don't need a networking layer, a database, or a UI component library.

## Layer-by-Layer Justification

### Swift 5.9+

**Why Swift, not C++/Rust/Zig:**

| Factor | Swift | C++ | Rust | Zig |
|--------|-------|-----|------|-----|
| Metal API access | Native | ObjC++ bridge | metal-rs crate | FFI through C→ObjC |
| SwiftUI/AppKit | Native | No | No | No |
| simd types | Native (SIMD3<Float>) | Accelerate C API | glam crate | Manual intrinsics |
| Accelerate framework | Native | C API | C FFI | C FFI |
| Xcode GPU debugger | Full support | Partial | No | No |
| Memory safety | ARC + value types | Manual | Ownership system | Manual |
| Build time | Fast | Slow | Very slow | Fast |
| macOS ecosystem | First-class | Legacy | Third-class | None |

Swift wins on every axis that matters for a native macOS GPU application. The only scenario where another language wins is raw compute throughput in a tight loop — and that's what Metal compute shaders handle.

**Zig as future escape hatch:** If profiling shows the CPU-side XPBD solver is a bottleneck, we can extract the hot loop to Zig (compiles to C ABI, links with Swift). Decision deferred until profiling data exists. Current benchmark: 66ms for 2500 particles on CPU — Metal compute will address this before Zig becomes relevant.

### Metal 3

**Why Metal, not OpenGL/Vulkan/WebGPU:**

Metal is the **only** GPU API on modern macOS. Apple deprecated OpenGL in 2018 and removed it from Apple Silicon native builds. Vulkan does not exist on macOS (MoltenVK is a translation layer with overhead). WebGPU via wgpu-rs is an abstraction that loses unified memory access.

**Unified Memory — the hardware advantage:**

On M1 Max with 32GB unified memory:
```
Traditional GPU (discrete):
  CPU Memory ──copy──→ GPU Memory ──copy──→ CPU Memory
  (latency: ~1ms per transfer, wastes bandwidth)

Apple Silicon (unified):
  CPU ──shared pointer──→ Same Physical Memory ←──shared pointer── GPU
  (latency: 0, zero copy)
```

Metal's `storageModeShared` buffers let the CPU write simulation results and the GPU read them for rendering **without any data transfer**. This is our performance story — the M1 Max's 400 GB/s memory bandwidth is available to both compute and rendering simultaneously.

**What we use Metal for:**
1. **Rendering** — vertex/fragment shaders for 3D viewport (Blinn-Phong lighting, wireframe overlay, grid)
2. **Compute** (planned) — XPBD constraint solving, normal recomputation, collision detection
3. **Unified buffers** — simulation particle data shared between CPU solver and GPU renderer

### SwiftUI + AppKit Hybrid

**Why hybrid, not pure SwiftUI or pure AppKit:**

- **SwiftUI** for: inspector panels, toolbar, simulation controls, menus, preferences — anything declarative and layout-driven
- **AppKit** for: Metal viewport (MTKView via NSViewRepresentable), save/open panels (NSSavePanel), mouse event handling (custom NSView subclass for precise drag/scroll control)

Pure SwiftUI can't do custom Metal views with proper mouse handling. Pure AppKit is verbose for panels and lists. The hybrid gives us the best of both.

### XPBD Cloth Solver

**Why custom, not a library:**

| Option | Verdict | Reason |
|--------|---------|--------|
| Bullet btSoftBody | Rejected | Game-quality, not garment-quality. GC-unfriendly. |
| elasty (C++) | Considered | MIT, macOS CI, but requires C++ bridging layer |
| PhysX cloth | Rejected | Removed in PhysX 5. NVIDIA-only. |
| NvCloth | Rejected | CUDA-dependent, Windows-centric |
| Custom XPBD | **Chosen** | Full control, Metal compute ready, no bridging |

**Why XPBD specifically:**
- Published academic algorithm (Macklin et al., 2016) — clean-room safe
- Compliance parameter makes stiffness independent of iteration count
- Maps naturally to GPU parallel constraint solving
- Used by DiffAvatar (Meta Research) — validated at production scale
- Simpler than FEM for garment simulation quality targets

**Current solver status:**
- CPU implementation working (35 tests passing)
- Distance + bend constraints implemented
- Avatar collision (sphere + capsule) working
- Velocity clamping for stability
- Benchmark: 66ms / step for 2500 particles at 5 substeps
- **Metal compute migration planned** — target: <16ms for same workload

### Project File Format (.cleo)

**Format:** JSON inside a flat file (not ZIP for MVP simplicity)

```json
{
  "manifest": {
    "formatVersion": "1.0.0",
    "appVersion": "0.1.0",
    "name": "My T-Shirt"
  },
  "scene": {
    "patternPieces": [...],
    "seamGraph": { "seams": [...] },
    "materials": [...],
    "avatar": { "collisionBodies": [...] }
  }
}
```

**Why JSON, not binary:**
- Human-readable for debugging
- `Codable` synthesis — zero serialization code
- Git-friendly diffs
- Version migration is straightforward string manipulation
- Performance is fine for garment-scale data (1ms round-trip for 20 pieces)

**Why not .zprj (CLO format):**
- Proprietary, undocumented — clean-room violation
- We define our own format with our own versioning

### Import/Export Formats

| Format | Direction | Why |
|--------|-----------|-----|
| **OBJ** | Import + Export | Universal 3D mesh. Blender, Maya, every tool reads it. |
| **DXF** (R12) | Export | Industry standard for pattern cutters. AutoCAD, Gerber, Lectra compatibility. |
| **glTF** | Export (V2) | Modern web/3D viewer standard. |
| **SVG** | Export (V2) | Vector patterns for print/web. |

**Why not FBX:** Autodesk proprietary SDK required. Not worth the dependency for MVP.

## Performance Budget

| Metric | Target | Current | Status |
|--------|--------|---------|--------|
| Cold launch | <2s | ~1.5s | Meets target |
| Build (clean) | <15s | ~8s | Meets target |
| Test suite | <5s | <1s | Meets target |
| Viewport FPS (idle) | 60fps | 60fps | Meets target |
| Viewport FPS (simulating) | 30fps | TBD (CPU solver) | Needs Metal compute |
| Sim step (2500 particles) | <16ms | 66ms (CPU) | Needs Metal compute |
| Serialization (20 pieces) | <100ms | 1ms | Exceeds target |
| RAM (idle) | <200MB | ~150MB | Meets target |
| RAM (simulating) | <2GB | TBD | Needs measurement |

## Build & Run

```bash
# Prerequisites
brew install xcodegen       # Project file generator
# Xcode 15+ with Metal Toolchain (auto-downloaded on first build)

# Generate Xcode project
xcodegen generate

# Build (command line)
xcodebuild -project Cleo3D.xcodeproj -scheme Cleo3D -configuration Debug build

# Build + Run (Xcode)
open Cleo3D.xcodeproj       # Then Cmd+R

# Core library tests (no Xcode needed)
swift test

# Metal Toolchain (if missing)
xcodebuild -downloadComponent MetalToolchain
```
