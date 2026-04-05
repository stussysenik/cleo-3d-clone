# ADR-001: Technology Stack Choice

## Status
Accepted

## Date
2026-04-05

## Context

We are building Cleo 3D, a native macOS 3D garment design application targeting Apple Silicon (Mac Studio M1 Max, 32GB unified memory). The application requires:

- Real-time 3D rendering with custom shaders
- GPU-accelerated cloth simulation (compute shaders)
- Native macOS UI with split-pane editor layout
- Access to unified memory for zero-copy GPU/CPU data sharing
- Sub-16ms frame times for smooth viewport interaction

Languages considered:
1. **Swift + Metal** — Apple's native stack
2. **Zig** — Systems language with C ABI, good performance
3. **Go** — Systems language with GC, good concurrency
4. **Elixir** — BEAM VM, functional, great for distributed systems
5. **Rust** — Systems language, strong safety guarantees
6. **C++** — Traditional choice for 3D applications

## Decision

**Swift + Metal + SwiftUI/AppKit** for the full application.

## Rationale

### Why Swift + Metal wins decisively

1. **Metal is the only GPU API on Apple Silicon.** There is no Vulkan, no DirectX, no OpenCL on modern macOS. Metal compute shaders are the only way to run physics on the M1 Max GPU. Any other language must FFI into Metal through Objective-C/Swift bridges anyway.

2. **Unified memory requires Metal APIs.** The M1 Max's key advantage — 32GB shared between CPU and GPU — is only exploitable through Metal's `MTLBuffer` with `storageModeShared`. No other language has native access to this.

3. **SwiftUI + AppKit is the native UI framework.** Building a professional macOS application (menu bar, toolbar, sidebar, keyboard shortcuts, Dark Mode, accessibility) requires AppKit. SwiftUI provides declarative UI for panels and inspectors. No other language has first-class access.

4. **simd types and Accelerate.** Swift's `SIMD2<Float>`, `SIMD3<Float>`, `simd_float4x4` compile to ARM NEON instructions directly. The Accelerate framework provides hardware-optimized linear algebra. These are free performance.

5. **Xcode integration.** Metal shader debugging, GPU profiler, memory graph debugger, Instruments — the entire Apple developer toolchain is designed for Swift + Metal.

### Why each alternative was rejected

| Language | Rejection Reason |
|----------|-----------------|
| **Zig** | No Metal bindings. Would need to FFI through C → ObjC → Metal for every GPU call. No macOS UI framework. Build complexity exceeds benefit for MVP. Could revisit for simulation kernel only. |
| **Go** | GC pauses (1-10ms) eat into 16ms frame budget. No Metal bindings. `cgo` overhead for C interop. No macOS UI framework. Wrong tool for real-time graphics. |
| **Elixir** | BEAM VM has no path to GPU access, no Metal, no native UI. Excellent for distributed systems, wrong for desktop 3D. |
| **Rust** | Viable via `metal-rs` crate, but macOS UI story is weak (no SwiftUI, limited AppKit through FFI). Build times slower than Swift. Smaller macOS ecosystem. |
| **C++** | Viable via Objective-C++, but loses SwiftUI, loses modern memory safety, gains nothing over Swift on Apple Silicon. Legacy choice, not the right one for a new project in 2026. |

### Zig as future simulation kernel

If profiling shows the XPBD solver is bottlenecked in Swift, we may extract the hot loop to Zig:
- Zig compiles to C ABI, links cleanly with Swift
- No runtime, no GC, predictable performance
- SIMD intrinsics available
- Decision deferred until we have profiling data

## Consequences

### Positive
- Full access to Apple Silicon hardware capabilities
- Native macOS look and feel
- Best-in-class GPU debugging tools
- Single-language codebase (reduced complexity)
- Unified memory exploitation for zero-copy simulation data

### Negative
- macOS-only (no Windows/Linux in MVP)
- Requires Xcode for development
- Swift ecosystem smaller than C++ for 3D graphics
- Limited existing 3D framework choices in Swift (must build from primitives)

### Risks
- If we later need Windows support, significant rewrite required
- Swift 3D ecosystem gaps may slow development vs. C++ with established libraries
- Mitigation: Clean domain layer isolation allows future extraction of core logic
