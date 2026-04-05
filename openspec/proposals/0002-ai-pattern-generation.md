# Proposal 0002: AI-Assisted Pattern Generation via LLM

## Status: Draft

## Problem

Creating garment patterns from scratch requires pattern-making expertise. Most users want to start from a description or reference image, not a blank canvas.

## Proposed Solution

Integrate LLM-based pattern generation using the NGL-Prompter approach:

1. User provides: text description ("slim-fit crew-neck t-shirt, size M") or photo
2. App calls Claude API with NGL (Natural Garment Language) prompting
3. Claude returns structured JSON with garment parameters
4. App converts parameters to Cleo 3D pattern pieces + seam graph
5. User edits the generated pattern

**No custom model training required.** Pure prompt engineering.

## Key Research References

- NGL-Prompter (arxiv 2602.20700) — zero-shot, training-free
- ChatGarment (CVPR 2025) — VLM fine-tuned for garment generation
- GarmentDiffusion (IJCAI 2025) — diffusion-based, vectorized output

## Alternatives Considered

- **Fine-tune a custom model** — Too expensive, needs training data pipeline
- **Template library only** — Limited to pre-built garments, no creativity
- **Diffusion model** — Better quality but requires GPU inference, model hosting

## Files Affected

- `Cleo3DCore/Sources/Pattern/AIPatternGenerator.swift` (new)
- `Cleo3D/Sources/Views/PatternEditor/GeneratePatternSheet.swift` (new)
- `Cleo3D/Sources/App/AppState.swift` (add generation action)

## Acceptance Criteria

- [ ] User can type "t-shirt" and get a valid pattern
- [ ] Generated patterns have correct seam relationships
- [ ] Generated patterns simulate without crashing
- [ ] API key configuration in preferences
- [ ] Graceful fallback when API unavailable

## Risks

- LLM hallucination: invalid pattern geometry, impossible seam assignments
- API latency: 2-5 seconds per generation
- Cost: ~$0.01-0.05 per generation call
