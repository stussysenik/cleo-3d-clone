# Cleo 3D — Product Vision

## One-Liner

An open-source, Mac-native 3D garment design application that lets fashion designers go from flat pattern to draped garment in minutes — without a $50/month subscription or NVIDIA GPU.

## The Problem

3D garment design is locked behind two gates:

1. **Cost** — CLO 3D costs $50/month ($600/year). Marvelous Designer is $60/month. For independent designers, students, and small studios, this is a real barrier.

2. **Hardware lock-in** — CLO 3D's GPU acceleration requires NVIDIA CUDA. The growing population of designers on Apple Silicon Macs (MacBook Pro, Mac Studio, iMac) gets second-class performance. There is no cloth simulation tool that treats Apple Silicon as a first-class target.

## The Opportunity

- Apple Silicon Macs have **unified memory** (up to 192GB on M4 Ultra) — a hardware advantage for real-time simulation that no tool exploits today
- **Metal compute shaders** can run cloth physics on the GPU without CUDA
- The ML research community has published open XPBD formulations, differentiable simulators, and AI pattern generators — all the building blocks exist
- Fashion schools increasingly use Macs, but have to dual-boot or use VMs for garment simulation

## Target Users

### Primary: Independent Fashion Designers
- Solo practitioners or small studios (1-5 people)
- Already use Mac for Adobe suite, Figma, Procreate
- Want to prototype garments digitally before cutting fabric
- Price-sensitive — CLO 3D subscription is hard to justify for occasional use
- Technical comfort: can use Photoshop/Illustrator, not necessarily CAD experts

### Secondary: Fashion Students
- Learning pattern making and garment construction
- Schools may not provide CLO licenses for all students
- Need educational tool they can install on personal Mac
- Value: learning tool, not production tool (yet)

### Tertiary: Technical Designers & Pattern Makers
- Need precise pattern drafting and grading
- Export DXF for cutting machines
- Currently use CLO 3D, Optitex, or Browzwear
- Would switch if Cleo 3D reaches feature parity on the features they actually use

## What Success Looks Like

### 6-Month Goal (MVP)
A designer can:
1. Open the app and see a humanoid avatar
2. Create or load pattern pieces for a basic garment (t-shirt, skirt, dress)
3. Assign seam relationships between pieces
4. Press "Simulate" and watch the garment drape on the avatar
5. Adjust fabric properties and see the difference
6. Save the project and export OBJ/DXF
7. The whole experience feels native macOS — fast, responsive, familiar

### 12-Month Goal (V2)
Everything above, plus:
- AI-assisted pattern generation ("describe a garment, get a pattern")
- Curved pattern edges (bezier)
- Multiple garment layers with self-collision
- Pattern grading (size range)
- Realistic fabric rendering (PBR materials, textures)
- Import patterns from DXF
- Performance: 60fps viewport, real-time simulation at 30fps

### 24-Month Goal (V3)
- Parametric avatar with body measurement input
- Animation and walk cycle
- Fabric property estimation from photos
- Community pattern library
- Collaboration features

## Competitive Positioning

```
                    ┌─────────────────────────────────────────┐
                    │              HIGH FIDELITY               │
                    │                                          │
         CLO 3D ●  │                                          │
                    │        Browzwear ●                       │
                    │                                          │
                    │              Optitex ●                   │
   EXPENSIVE ──────┼───────────────────────────── AFFORDABLE  │
                    │                                          │
                    │                    Cleo 3D ●  ← TARGET  │
                    │                       (V2)               │
         Style3D ● │                                          │
                    │        Marvelous Designer ●              │
                    │              LOW FIDELITY                │
                    └─────────────────────────────────────────┘
```

**Cleo 3D's wedge**: affordable + Mac-native + open-source. Not trying to beat CLO on simulation fidelity on day one. Trying to be the **good enough** tool that runs great on the hardware designers already own.

## Non-Goals

- **Not a CLO clone** — inspired by the category, but our own design
- **Not cross-platform in V1** — Mac-first, intentionally. Do one platform well.
- **Not a rendering tool** — we're for design and prototyping, not marketing renders
- **Not real-time collaboration** — single-user desktop app
- **Not a marketplace** — we make the tool, not the content platform

## Principles

1. **Ship the vertical slice first.** A designer who can make one t-shirt is more valuable than a framework that can theoretically make anything.

2. **Mac-native or nothing.** If it doesn't feel like a native macOS app, it's not good enough. SwiftUI, Metal, system fonts, standard shortcuts.

3. **Simulation honesty.** If our cloth sim can't handle a specific garment type, say so. Don't hide limitations behind "coming soon."

4. **Open-source advantage.** The research community publishes amazing cloth simulation and pattern generation work. We can integrate it. CLO can't (proprietary lock-in).

5. **Performance is a feature.** If the app takes 5 seconds to launch or drops below 30fps, that's a bug, not a nice-to-have.

## Name

**Cleo 3D** — short, memorable, distinct from CLO. Evokes Cleopatra (fashion icon) and "cleo" (Greek: fame/glory). The "3D" anchors it in the garment simulation space.
