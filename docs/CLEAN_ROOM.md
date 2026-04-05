# Clean-Room Implementation Rules

## Purpose

Cleo 3D is a clean-room implementation of a 3D garment design tool. It is inspired by the category of software that includes CLO 3D, Marvelous Designer, Browzwear, and Optitex. It is NOT a copy, port, or derivative work of any of these products.

## What "Clean-Room" Means

Clean-room development means building software based on publicly available functional descriptions without access to or reference to the source code, internal documentation, or proprietary implementation details of existing products.

## Allowed References

### YES — We may reference:
- **Publicly available feature descriptions** from marketing pages, help documentation, YouTube tutorials, and user forums
- **Published academic papers** on cloth simulation, pattern design, and garment engineering
- **Open-source implementations** of physics solvers, geometry algorithms, and rendering techniques (with license compliance)
- **Industry standards** (DXF file format spec, OBJ file format spec, glTF spec)
- **General UI/UX patterns** common across all 3D editing software (orbit camera, property panels, tool palettes)
- **Fashion industry terminology** (seam, dart, grain, selvage, etc.)
- **Competitor screenshots** for understanding what features exist (not for copying visual design)

### NO — We must never:
- **Read, decompile, or reverse-engineer** CLO 3D, Marvelous Designer, or any competitor's source code or binaries
- **Copy UI text, labels, or tooltip strings** verbatim from any competitor
- **Replicate trade dress** — specific visual layout, icon design, color scheme, or branding of any competitor
- **Parse or write proprietary file formats** (.zprj, .zpac, .avt, or any undocumented competitor format)
- **Use proprietary assets** — avatars, fabric textures, sample files, or any content from competitor installations
- **Hire or consult** someone to describe CLO's internal architecture or code
- **Reference leaked or NDA-protected** documentation

## Implementation Guidelines

### Feature Development
When implementing a feature:
1. Describe the feature in terms of **user behavior** (what the user wants to do), not competitor implementation
2. Research **academic/open-source** approaches to the underlying problem
3. Design the implementation from first principles
4. If the feature is patented, document the patent and implement an alternative approach

### UI Design
- Design our own visual language, layout, and iconography
- Common patterns (split-pane editors, property panels, tool palettes) are industry-standard and not owned by any company
- Use macOS-native UI conventions (menu bar, toolbar, sidebar) which are Apple's design language
- Keyboard shortcuts should follow macOS conventions, not clone competitor shortcuts where they differ

### File Formats
- Our native project format (.cleo) is our own design
- Import/export uses documented open standards only (OBJ, DXF, glTF, SVG)
- We will NOT attempt to read or write any competitor's proprietary format
- If a user requests compatibility with a proprietary format, we will document it as "out of scope" with explanation

### Terminology
- Fashion/garment terminology (seam, panel, dart, grain, selvage, avatar, drape) is industry-standard vocabulary, not owned by any company
- Tool names should be descriptive and may differ from competitors (e.g., "Pattern Piece" instead of a trademarked term if one exists)
- Avoid copying exact phrasing from competitor help text or UI

### Physics Simulation
- Cloth simulation is a well-published academic field (Müller et al., Macklin et al., Bridson et al.)
- XPBD, PBD, mass-spring, and FEM approaches are all published and available
- Our solver implementation will be based on published papers and open-source references
- Specific solver tricks or optimizations from competitor products must not be referenced

## Legal Risk Register

| Risk | Severity | Mitigation |
|------|----------|------------|
| Accidental UI similarity | Low | Design review against competitors, use macOS-native patterns |
| File format compatibility requests | Medium | Document as out-of-scope, support open standards only |
| Patent overlap on simulation techniques | Medium | Use well-published approaches (XPBD), check patent status |
| Name confusion with "CLO" | Low | Our name is "Cleo 3D" — distinct branding |
| Asset contamination | High | Never install competitor software in dev environment, no competitor assets in repo |
| Contributor contamination | Medium | All contributors must not have accessed competitor source code |

## Evidence Trail

For every feature implementation:
1. Document the **public reference** that inspired the feature (paper, tutorial, standard)
2. Document the **implementation approach** we chose and why
3. If the approach differs from what a competitor appears to do, note that explicitly
4. Keep this documentation in ADRs (`docs/ADR-*.md`)

## Quarterly Review

Every 3 months, review:
- New features against this policy
- Any new patents in the cloth simulation / garment CAD space
- Contributor declarations
- Asset provenance
