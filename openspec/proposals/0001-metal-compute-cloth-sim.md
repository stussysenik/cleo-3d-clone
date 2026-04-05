# Proposal 0001: Metal Compute Shaders for Cloth Simulation

## Status: Draft

## Problem

The CPU-based XPBD solver runs at 66ms per step for 2500 particles (debug build). This is 4x slower than the 16ms target needed for 30fps simulation. As garment complexity increases (more particles, self-collision), CPU performance will degrade further.

## Proposed Solution

Port the XPBD solver's hot loop to Metal compute shaders:

1. **Particle integration kernel** — Apply forces, predict positions (embarrassingly parallel)
2. **Distance constraint kernel** — Jacobi iteration over distance constraints
3. **Collision kernel** — Test particles against collision bodies
4. **Velocity update kernel** — Compute new velocities from position changes

Shared `MTLBuffer` (storageModeShared) holds particle data — zero-copy between simulation compute and rendering.

## Alternatives Considered

- **Zig kernel via C ABI** — Faster than Swift but still CPU-bound. Doesn't exploit GPU parallelism.
- **Accelerate/vDSP** — SIMD vectorization on CPU. 2-4x speedup, not 10-50x.
- **Reduce substeps** — Trades stability for speed. Not a real fix.

## Files Affected

- `Cleo3D/Sources/Metal/ClothCompute.metal` (new)
- `Cleo3D/Sources/Metal/Renderer.swift` (add compute pipeline)
- `Cleo3DCore/Sources/Simulation/XPBDSolver.swift` (keep as CPU fallback)

## Acceptance Criteria

- [ ] Simulation step < 16ms for 5000 particles on M1 Max
- [ ] Visual output matches CPU solver (same garment shape)
- [ ] CPU fallback still works when Metal unavailable
- [ ] Benchmark captured comparing CPU vs GPU

## Risks

- Jacobi iteration for constraint solving is less stable than Gauss-Seidel (CPU default). May need more iterations.
- Atomic operations for shared vertex updates add complexity.
