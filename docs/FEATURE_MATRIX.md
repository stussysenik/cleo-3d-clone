# Feature Matrix: Cleo 3D

Competitor-inspired capability map. Features derived from publicly available CLO 3D marketing materials, user forums, and competitor product pages. No proprietary implementation details referenced.

## Classification Key
- **MVP** — Required for Phase B vertical slice
- **V2** — Planned for subsequent release
- **V3** — Future consideration
- **OUT** — Explicitly excluded (wrong product, legal risk, or low value)

---

## 1. Pattern Drafting & Editing

| Feature | Classification | Notes |
|---------|---------------|-------|
| Rectangular pattern piece creation | **MVP** | Core authoring |
| Polygonal pattern piece creation | **MVP** | Arbitrary vertex count |
| Vertex move/add/delete | **MVP** | Basic editing |
| Edge splitting | **MVP** | Subdivide edges |
| Pattern piece duplication | **MVP** | Copy + mirror |
| Mirror pattern piece | **MVP** | Symmetric garments |
| Seam allowance generation | **V2** | Offset outline |
| Curved edges (bezier/spline) | **V2** | Complex shapes |
| Internal lines (darts, pleats) | **V2** | Garment construction |
| Notch/mark placement | **V2** | Alignment markers |
| Grain direction indicator | **MVP** | Affects simulation |
| Pattern piece measurements/dimensions | **V2** | Annotation layer |
| Snap-to-grid / snap-to-point | **MVP** | Precision editing |
| Pattern tracing from image | **V3** | Import scanned patterns |
| Auto pattern generation from 3D shape | **OUT** | Too complex for early phases |

## 2. Sewing / Seam System

| Feature | Classification | Notes |
|---------|---------------|-------|
| Edge-to-edge seam assignment | **MVP** | Core relationship |
| Seam visualization (2D lines) | **MVP** | Show connections |
| Seam visualization (3D stitches) | **V2** | Visual fidelity |
| Seam strength/type parameters | **V2** | Affects sim behavior |
| Auto-match seam by proximity | **V2** | Workflow speedup |
| Seam allowance width | **V2** | Production accuracy |
| Topstitch visualization | **V3** | Decorative stitching |
| Elastic/gathering on seams | **V3** | Advanced construction |

## 3. Cloth Simulation

| Feature | Classification | Notes |
|---------|---------------|-------|
| Position-Based Dynamics (XPBD) solver | **MVP** | Core physics |
| Gravity + basic forces | **MVP** | Fundamental |
| Avatar-cloth collision | **MVP** | Core interaction |
| Self-collision detection | **V2** | Prevents cloth interpenetration |
| Cloth-cloth collision (layers) | **V3** | Multi-layer garments |
| Wind/air resistance | **V2** | Environmental forces |
| Simulation play/pause/reset | **MVP** | User control |
| Simulation speed control | **V2** | Debug/preview |
| Constraint-based assembly (sew before sim) | **MVP** | Panels → garment |
| Solver iteration count control | **MVP** | Quality vs speed tradeoff |
| GPU-accelerated simulation | **MVP** | Metal compute shaders |
| Simulation stability guarantees | **MVP** | No explosions on simple garments |

## 4. Material / Fabric System

| Feature | Classification | Notes |
|---------|---------------|-------|
| Fabric weight (g/m²) | **MVP** | Core property |
| Stretch resistance (warp/weft) | **MVP** | Directional stiffness |
| Bend resistance | **MVP** | Drape character |
| Shear resistance | **MVP** | Diagonal behavior |
| Friction coefficient | **MVP** | Cloth-avatar interaction |
| Material presets (cotton, silk, denim, leather) | **MVP** | Quick start |
| Custom material creation | **MVP** | Power users |
| Material library management | **V2** | Save/organize |
| Fabric texture mapping | **V2** | Visual appearance |
| Transparency/opacity | **V2** | Sheer fabrics |
| Print/pattern texture | **V3** | Surface design |
| Physical material testing data import | **OUT** | Requires hardware |

## 5. Avatar System

| Feature | Classification | Notes |
|---------|---------------|-------|
| Static humanoid avatar | **MVP** | Collision target |
| Avatar mesh loading (OBJ) | **MVP** | Custom bodies |
| Avatar collision body (simplified) | **MVP** | Performance |
| Body measurements display | **V2** | Sizing reference |
| Parametric body adjustment | **V3** | Body shape editing |
| Multiple avatar sizes | **V2** | Grading verification |
| Avatar posing | **V3** | Arm position, stance |
| Walk cycle animation | **OUT** | Phase C+ consideration |
| Multiple avatars in scene | **OUT** | Single garment focus |

## 6. 3D Viewport & Rendering

| Feature | Classification | Notes |
|---------|---------------|-------|
| Orbit/pan/zoom camera | **MVP** | Navigation |
| Object selection (click) | **MVP** | Interaction |
| Wireframe overlay toggle | **MVP** | Pattern edge visibility |
| Solid shading | **MVP** | Basic visualization |
| Flat/smooth shading toggle | **MVP** | Surface quality |
| Ground plane/grid | **MVP** | Spatial reference |
| Directional lighting | **MVP** | Depth perception |
| Ambient occlusion | **V2** | Visual quality |
| PBR materials | **V2** | Realistic fabric look |
| Environment map/HDRI | **V2** | Reflections |
| Turntable animation export | **V3** | Presentation |
| Ray-traced rendering | **OUT** | Not core value |

## 7. 2D Pattern Workspace

| Feature | Classification | Notes |
|---------|---------------|-------|
| 2D canvas with pan/zoom | **MVP** | Navigation |
| Grid display | **MVP** | Reference |
| Pattern piece layout | **MVP** | Arrangement |
| Selection tool | **MVP** | Interaction |
| Transform tools (move, rotate, scale) | **MVP** | Editing |
| Measurement ruler | **V2** | Precision |
| Layer system | **V3** | Organization |

## 8. Import / Export

| Feature | Classification | Notes |
|---------|---------------|-------|
| Save/load native project (.cleo) | **MVP** | Persistence |
| Export 3D mesh to OBJ | **MVP** | Industry standard |
| Export 2D patterns to DXF | **MVP** | CAD/production |
| Export 3D mesh to glTF | **V2** | Web/3D viewers |
| Import OBJ (avatar/reference mesh) | **MVP** | Custom bodies |
| Import DXF (2D patterns) | **V2** | Migrate existing work |
| Export to SVG (2D patterns) | **V2** | Vector graphics |
| Export to PDF (2D patterns) | **V2** | Print-ready |
| Import .zprj (CLO native) | **OUT** | Proprietary format, legal risk |
| FBX import/export | **OUT** | Autodesk proprietary SDK |

## 9. Project & Workflow

| Feature | Classification | Notes |
|---------|---------------|-------|
| Undo/redo | **MVP** | Core editing |
| Project save/load | **MVP** | Persistence |
| Autosave | **V2** | Data safety |
| Crash recovery | **V2** | Robustness |
| Recent files | **V2** | Convenience |
| Keyboard shortcuts | **MVP** | Productivity |
| Preferences panel | **V2** | Customization |

## 10. Grading / Sizing

| Feature | Classification | Notes |
|---------|---------------|-------|
| Size rule tables | **V2** | Production sizing |
| Grade point adjustment | **V3** | Per-point grading |
| Multi-size visualization | **V3** | Size comparison |
| Size chart import/export | **OUT** | Standardization needed |

## 11. Collaboration & Cloud

| Feature | Classification | Notes |
|---------|---------------|-------|
| Cloud storage | **OUT** | Desktop-first |
| Real-time collaboration | **OUT** | Too complex |
| Asset library sharing | **OUT** | Single-user MVP |
| Version history | **V3** | Git-like project history |

---

## Summary Count

| Classification | Count |
|---------------|-------|
| MVP | 48 |
| V2 | 33 |
| V3 | 11 |
| OUT | 8 |
| **Total** | **100** |
