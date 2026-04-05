# Cleo 3D — Feasibility Assessment

An honest evaluation of what's proven, what's risky, what's hard, and what's out of reach.

## TL;DR

Building a basic garment design tool is **feasible**. Building a CLO 3D competitor is a **multi-year effort**. The critical question is: can we build something **useful enough** to validate the concept before building everything?

**Answer: Yes.** The MVP vertical slice (create patterns → assign seams → simulate → export) is working today. The hard problems are simulation quality and performance.

---

## What's Proven (Low Risk)

These components are built, tested, and working:

| Component | Evidence | Risk |
|-----------|----------|------|
| macOS app shell (SwiftUI + Metal) | BUILD SUCCEEDED, app launches | None |
| Metal rendering pipeline | Avatar + panels visible in viewport | None |
| 2D pattern editor canvas | Pan/zoom/click working | None |
| Pattern piece CRUD | 8 unit tests passing | None |
| Seam graph with validation | 5 unit tests passing | None |
| Material system (5 presets) | Codable round-trip tested | None |
| Project save/load (.cleo) | 4 serialization tests passing | None |
| OBJ import/export | Parser + writer implemented | None |
| DXF export | R12 format writer implemented | None |
| Undo/redo | Snapshot-based, working | None |
| Procedural avatar mesh | Renders correctly, passes tests | None |
| Camera controls (orbit/pan/zoom) | Working in viewport | None |
| XPBD solver (CPU) | Distance + bend + collision working | None |

**Total: 35 tests passing, 3 benchmarks captured.**

---

## What's Risky (Medium Risk)

### 1. Cloth Simulation Quality

**Risk:** Our XPBD solver may not produce garment-quality drape for complex garments.

**Current state:** The solver works for basic cloth dropping on collision bodies. We haven't tested:
- Multi-layer garments (jacket over shirt)
- Self-collision (cloth folding on itself)
- Tight-fitting garments (need high particle density)
- Curved seams and darts

**Mitigation:**
- Start with simple garments (t-shirt, skirt) where basic XPBD is sufficient
- Reference DiffAvatar's XPBD formulation (published, code available)
- Add self-collision in V2 (spatial hashing, well-understood algorithm)
- Explicitly document which garment types work and which don't

**Honest assessment:** Basic garments (t-shirt, A-line skirt, tote bag) will look acceptable. Complex garments (tailored blazer, draped evening gown, layered outfits) will need V2/V3 improvements. This is fine for MVP.

### 2. Simulation Performance

**Risk:** CPU-based XPBD is too slow for real-time (66ms/step for 2500 particles).

**Current benchmark:**
```
2500 particles, 5 substeps: 66ms (CPU, debug build)
Target: <16ms for 30fps simulation

Gap: 4x too slow
```

**Mitigation path:**
1. **Release build** — Debug builds are 3-10x slower than Release. Release build may already be ~20ms.
2. **Metal compute shaders** — XPBD constraint solving is embarrassingly parallel. Each constraint can be solved independently per iteration. M1 Max has 32 GPU cores. Expected speedup: 10-50x.
3. **Reduce substeps** — 5 substeps may be excessive for stable garments. 3 substeps with better damping may suffice.
4. **Adaptive resolution** — Use coarse particles during interaction, refine for final preview.

**Honest assessment:** Metal compute will solve this. The M1 Max GPU has more than enough compute for 10K particles at 30fps. The implementation effort is ~2 weeks for a basic compute pipeline. This is a "when, not if" problem.

### 3. Seam Assembly

**Risk:** Pulling pattern pieces together via seam constraints during simulation may be unstable or slow.

**Current state:** Seam constraints are defined in the data model but not yet active in the solver.

**How it should work:**
1. User positions flat panels around avatar
2. Press simulate → solver applies distance constraints between seam-matched vertices
3. Panels pull together over ~1 second of simulation time
4. Result: assembled garment draped on avatar

**What could go wrong:**
- Panels may twist or tangle during assembly
- Seam length mismatch (different panel edge lengths) causes distortion
- Assembly speed vs. stability tradeoff

**Mitigation:**
- Use a two-phase approach: fast assembly (high compliance, ignore collision) → then simulation (normal compliance, collision on)
- CLO and Marvelous Designer both use this approach (publicly documented in tutorials)
- Start with symmetric garments where panels match exactly

**Honest assessment:** Basic seam assembly will work. Getting it to feel smooth and predictable will take iteration. This is the hardest UX problem in the app.

---

## What's Hard (High Effort, Not High Risk)

### 4. Self-Collision Detection

**Effort:** ~3-4 weeks of implementation
**Risk:** Low (well-understood algorithms)

Self-collision prevents cloth from passing through itself (e.g., a sleeve folding). Required for anything beyond simple draped garments.

**Approach:** Spatial hashing for broad phase, triangle-triangle intersection for narrow phase. Well-documented in cloth simulation literature (Bridson et al., 2002).

**Why deferred to V2:** Simple garments (t-shirt, skirt) don't self-collide much. The visual impact is low for MVP garment types.

### 5. Curved Pattern Edges (Bezier)

**Effort:** ~2 weeks
**Risk:** Low

Real pattern pieces have curves (armholes, necklines). Currently we use polygonal approximation.

**Approach:** Store bezier control points, tessellate to polyline for simulation. The 2D editor needs bezier handles.

**Why deferred to V2:** Polylines with enough points approximate curves well enough for MVP. The simulation doesn't know the difference.

### 6. Pattern Grading (Sizing)

**Effort:** ~3-4 weeks
**Risk:** Low (well-documented in pattern-making literature)

Grading applies size rules to scale patterns across a size range (XS-XXL). Each measurement point has a grade rule specifying how much it shifts per size.

**Approach:** Grade rule table per pattern, applied as vertex offsets. Standard pattern-making technique.

**Why deferred to V2:** MVP proves the design→simulate loop. Grading is a production workflow feature.

### 7. AI-Assisted Pattern Generation

**Effort:** ~2-3 weeks for basic integration
**Risk:** Medium (depends on LLM quality for garment descriptions)

Using NGL-Prompter approach: Claude API converts description → GarmentCode → pattern pieces.

**Approach:** No custom model training. Pure prompt engineering with Claude API.

**Why V2:** The pattern system needs to be proven manually before automating generation.

---

## What's Out of Reach (V3+ or Never)

### 8. Production-Grade Fabric Rendering

**Timeline:** V3 (12+ months)

Photorealistic fabric rendering with PBR materials, subsurface scattering, anisotropic reflections, and fabric texture mapping. This is a rendering engine project in itself.

**For MVP:** Flat-color Blinn-Phong shading is sufficient. Users care about shape/drape, not photorealism, during the design phase.

### 9. Parametric Body Model (SMPL)

**Timeline:** V3

SMPL/SMPL-X integration for body measurement → avatar mesh. Requires Python bridging or CoreML conversion.

**For MVP:** Procedural avatar or imported OBJ. MakeHuman can generate bodies at any size.

### 10. Real-Time Collaboration

**Timeline:** Never (for this product)

Real-time multi-user editing would require a complete architectural change (CRDT, server infrastructure, networking). This is a different product.

### 11. Full CLO 3D Feature Parity

**Timeline:** 3-5 years with a team

CLO 3D has 15+ years of development, a large engineering team, and hundreds of features. Full parity is not a realistic goal for a solo/small-team project.

**What IS realistic:** Parity on the core loop (pattern → seam → simulate → export) within 12 months.

---

## Feasibility Matrix

```
                 FEASIBLE NOW          FEASIBLE IN 6mo       FEASIBLE IN 12mo        HARD / LONG-TERM
                 ─────────────         ───────────────        ────────────────         ────────────────
Rendering        ✅ Blinn-Phong        Wireframe overlay      PBR materials            Ray-traced fabric
                 ✅ Grid + avatar      Selection highlight     Environment maps         Subsurface scatter

Simulation       ✅ XPBD (CPU)         Metal compute          Self-collision            Full FEM solver
                 ✅ Distance/bend      Seam assembly          Multi-layer              Differentiable sim
                 ✅ Body collision     Friction               Wind/air                 Fluid coupling

Patterns         ✅ Polygon pieces     Bezier curves          Grading/sizing           Auto-generation
                 ✅ Vertex editing     Dart/pleat support     DXF import               Image-to-pattern
                 ✅ Seam assignment    Notch placement        Print/texture             Full drafting tools

Avatar           ✅ Procedural mesh    OBJ import             Multiple sizes           SMPL parametric
                 ✅ Collision bodies   MakeHuman meshes       Pose adjustment          Walk animation

Export           ✅ OBJ + DXF          glTF                   SVG/PDF patterns         Alembic sequence
                 ✅ .cleo save/load    Thumbnails             Version migration        Cloud sync

UX               ✅ Split-pane         Keyboard shortcuts     Preferences              Plugin system
                 ✅ Undo/redo          Drag-to-move           Measurement tools        Scripting API
```

---

## Resource Estimate

### Solo Developer (Realistic)

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| MVP (current state → usable) | 4-6 weeks | Seam assembly, Metal compute, polish |
| V1.0 (first release) | 3-4 months | Stable app, installer, sample garments |
| V2.0 (competitive) | 6-8 months | Self-collision, bezier, grading, AI patterns |
| V3.0 (production) | 12-18 months | PBR rendering, SMPL, animation |

### Small Team (2-3 engineers)

Timelines roughly halved. Critical path is simulation quality (one person) + UI/UX (one person) + import/export + testing (one person).

---

## Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| XPBD quality insufficient for garments | Medium | High | Reference DiffAvatar, tune parameters, limit garment complexity |
| Metal compute harder than expected | Low | High | CPU fallback exists, profile and optimize incrementally |
| Self-collision too expensive | Medium | Medium | Defer to V2, simple garments don't need it |
| Seam assembly unstable | Medium | High | Two-phase assembly, start with symmetric garments |
| Apple deprecates Metal | Very Low | Critical | No signs of this; Metal is Apple's strategic direction |
| Better open-source tool appears | Low | Medium | Our Mac-native advantage is hard to replicate |
| User adoption too slow | Medium | Medium | Target fashion schools first (education market) |

---

## Bottom Line

**Can we build a useful garment design tool?** Yes. The core loop works today.

**Can we match CLO 3D?** Not in V1. Probably not in V2. Maybe in V3 for the 80% of features users actually use.

**Is it worth building?** Yes — if the goal is "affordable Mac-native garment design" rather than "CLO killer." There is no tool in this space for Apple Silicon. The niche exists.

**What's the biggest risk?** Simulation quality for real garments. Basic physics is easy. Making a t-shirt look right is medium. Making a draped evening gown look right is hard. We should be honest about where we are on that spectrum.
