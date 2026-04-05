# Research: AI-Powered Garment Design (2024-2026)

## High-Impact Papers & Models for Cleo 3D

### Pattern Generation (V2 Feature: "Describe → Generate")

| Paper | Venue | What It Does | Code |
|-------|-------|-------------|------|
| **ChatGarment** | CVPR 2025 | LLM generates sewing patterns from text/image/sketch | [github](https://github.com/biansy000/ChatGarment) |
| **GarmentDiffusion** | IJCAI 2025 | Diffusion transformer, 100x faster, vectorized patterns | [github](https://github.com/Shenfu-Research/GarmentDiffusion) |
| **GarmageNet** | SIGGRAPH Asia 2025 | Text/sketch/pointcloud → pattern + auto-sewing | [github](https://github.com/Style3D/garmagenet-impl) |
| **NGL-Prompter** | Feb 2026 | Zero-shot pattern from photo using VLMs (no training) | TBD |
| **DressWild** | Feb 2026 | Feed-forward pattern from casual photos | TBD |
| **Dress-1-to-3** | ACM TOG 2025 | Single image → separated sim-ready garments | [project](https://dress-1-to-3.github.io/) |

### Simulation Enhancement

| Paper | What It Does | Code |
|-------|-------------|------|
| **DiffAvatar** (Meta) | Differentiable XPBD — co-optimize pattern + material | [github](https://github.com/facebookresearch/DiffAvatar) |
| **GAPS** | Self-supervised neural draping, collision-aware | [github](https://github.com/Simonhfls/GAPS) |
| **PGC** | Mesh + Gaussian Splat hybrid for photorealistic cloth | [project](https://phys-gaussian-cloth.github.io/) |
| **SpringTime** | Learn per-spring stiffness from video | TBD |
| **Bayesian Diff. Physics** | Estimate fabric properties from Cusick drape test | TBD |

### Datasets

| Dataset | Size | What |
|---------|------|------|
| **GarmageSet** (HF) | 14,801 garments | Sewing patterns + annotations | [huggingface](https://huggingface.co/datasets/Style3D/GarmageSet) |
| **GarmentCodeData** | 115,000 patterns | XPBD-simulated, 6 categories | [github](https://github.com/maria-korosteleva/Garment-Pattern-Generator) |
| **DeepFashion3D** | 2,078 models | Real garment point clouds + meshes |

### Avatar Meshes (Permissive License)

| Source | License | Notes |
|--------|---------|-------|
| **MakeHuman** | **CC0** for exported meshes | Best option — zero attribution required |
| **SMPL-Body** | CC-BY 4.0 | Industry standard, compatible with all research papers |

## Integration Roadmap

### V2: AI-Assisted Pattern Generation
1. Integrate **NGL-Prompter** approach — use Claude API to convert photo/description → GarmentCode JSON → editable pattern
2. No custom model training needed — pure VLM prompt engineering
3. Falls back to manual editing if generation is unsatisfactory

### V2: Improved Simulation
1. Reference **DiffAvatar**'s XPBD formulation for Metal compute shader implementation
2. Use **GAPS** for fast neural draping preview (CoreML inference)

### V3: Fabric Digitization
1. Implement **Bayesian Diff. Physics** pipeline — photo of drape test → material parameters
2. User photographs fabric sample → auto-populate material properties

### Data: Training & Testing
1. Download **GarmageSet** from HuggingFace for test garments
2. Use **MakeHuman** to generate CC0 avatar meshes at various body sizes
