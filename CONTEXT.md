# CONTEXT.md — Living Project State (`NUDOS_DIEGO`)

- **Last updated:** 2027-01-02
- **Current phase:** Phase 2 (**R3 v2.2.1**) **COMPLETE & VERIFIED (`0` errors)** · **Next: Phase 2B — New R6 Node Design (`New desing/`)** — Full geometric reverse-engineering of `R6-6-PLAb-1_RHINO.3dm` complete; ready to build `01_v3.0_Diseno_R6_Rhino9.gh` in a fresh conversation after Diego's 2 quick confirmations
- **Preserved R2/R3 Grasshopper files (`01_Grasshopper/` — keep untouched):**
  - Phase 1 baseline: [`01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`](./01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh)
  - Phase 2 R3 verified: [`01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh`](./01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh) (`v2.2.1` unified single-body pockets)
  - Diego's R3 test copy: [`01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9_diego.gh`](./01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9_diego.gh) (tested `Espesor pared casquillo tornillo = 1.2 mm`)
- **New R6 Reference Folder (`New desing/` — target folder for all new R6 `.gh` versions):**
  - Reference photo: [`New desing/R6-6-PLAb-1_FOTO.jpg`](./New%20desing/R6-6-PLAb-1_FOTO.jpg)
  - Reference 3D B-Rep: [`New desing/R6-6-PLAb-1_RHINO.3dm`](./New%20desing/R6-6-PLAb-1_RHINO.3dm)
- **Migration Report PDF:** [`02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf`](./02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf)

---

## Progress Checklist

- [x] **Baseline selection:** Switched to clean unified Rhino 8 baseline (`01_v1.85_Base_Unificada_Rhino8.gh`, `2,259` objects, `0` errors)
- [x] **Automated RH8 vs. RH9 harness:** Captured permanent Rhino 8 ground truth (`27.15 s`, `0` errors, `148` warnings) and live in-session Rhino 9 evaluator (`13.36 s`, `0` errors, `130` warnings)
- [x] **Phase 1 — Rhino 9 Compatibility (`05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`):**
  - [x] Fixed all **36 active `Is Planar` / `Planar` sites** (`12` main canvas + `24` inside 8 embedded `Perfil Nudo Abajo/Arriba` clusters) + outer bolt `Plane Origin [908569]` via 100% native `Alinear Plano (RH9)`
  - [x] Fixed bar normal sign (`-ea5ce1.Z` / `-92d2c4.Z`) preventing vertical ring collapse
  - [x] Fixed steep-slope 1-corner rotation on skinny `7×22 mm` (`a3b69a`) & `7×19.8 mm` (`aac0c7`) bars using exact per-bar local down axis (`DePlanoBarra.Z → List Item → Sort List`)
  - [x] Fixed Rhino 9 `Join Curves` node-order scrambling by moving `Flatten` from INPUT → OUTPUT (`7abd64`, `198a27`, `b80ebb`, `3e39ea`)
  - [x] Fixed Rhino 9 `Join Curves` random closed-loop seam twist on `ad5fc1`/`d5cb54 → Ruled Surface [f3257b]` via deterministic `PolyLine(Closed=True)`, restoring `Brep Join with Tolerance [cb2f86]` from `12/21` back to **`12 / 12` closed Breps**
  - [x] Strict binary integrity audit (`0` duplicate IDs, `0` dangling wires, `0` IO messages, `681` stale group refs pruned)
  - [x] Full numeric verification: **29 / 29 key pipeline checkpoints `[MATCH]` to `0.0000 mm`** + manual visual check by Diego
- [x] **Workspace & Repo Organization:** Clean subfolders (`01_Grasshopper`, `02_Documentacion`, `03_Errores_Cronologicos`, `04_Referencias_Nudos`), 4-page Spanish migration PDF, reusable `rhino8-to-rhino9-gh` skill, and GitHub `NUDOS_DIEGO` setup
- [x] **Phase 2 — R2 → R3 Redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh` v2.2.1 Unified via `scripts/build_v2_2_r3_rhino9.ps1`):**
  - [x] **Group 01 (`R3 — 01. Parámetros y Control R2/R3`):** 3 mm sliders (`Espesor paredes brazo = 2.0 mm`, `Espesor nervio central = 2.0 mm`, `Espesor pared casquillo tornillo = 1.6 mm`) + `Modo diseño (False=R2, True=R3)` (`True`) + `Unir sólido final para exportar STL` (`False`)
  - [x] **Group 07 (`R3 — 07. Casquillos Cilíndricos Tornillos (Volumen Sólido)`):** 2 closed solid outer-sleeve cylinders per arm (`R_ext = r_int + Espesor_casquillo`, `50br/100`, `100 / 100` `IsSolid = True`, oversized `±1 mm` axially to eliminate coplanar boolean artifacts)
  - [x] **Group 06 (`R3 — 06. Aligeramiento Brazos + Casquillos Integrados`):** Builds each arm's 2 closed solid slot-void prisms (`50/50` `IsSolid = True`), subtracts the 2 solid outer-sleeve cylinders via native `Solid Difference` (`50/50` `IsSolid = True`, `f0 = 10` faces), culls only the top cap face via `Surface Closest Point → Smaller Than(0.001, d) → Cull Pattern → Path Mapper({A;B;C}->{A;B})`, and joins into ONE seamless 19-face Brep per arm (`Brep_Brazo_R3 = 50br/50`, `nakedBrep = 200` = `4/arm`) → `cb2f86 = 12br/12` (`nakedBrep = 208`, identical to R2, `0` extra naked edges!). **Solves both disjoint sleeve meshes in Bambu Studio (`c96d41` `DisjointMeshCount = 1`) and inner-rib bore obstructions!**
  - [x] **Group 08 (`R3 — 08. Ensamblaje Único y Exportación STL`):** Single unified mesh (`b2657d → Weld → Unify`, zero separate bolt-cylinder shells) + upstream `Dispatch`-gated planar-cap closed check for flat-node `0`-naked-edge export (`NUDO_R3_FINAL = 12br/12`)
  - [x] **Verification:** Strict binary audit `objs=2472, dupIds=0, danglingWires=0, staleGrpRefs=0, badAccessZero=0, lockedParamsOnUnlocked=0, missingReqInputs=0, unalignedActivePlanar=0`; 3-mode evaluation (`0` red errors across R3 Unified `17.85 s`, R2 Regression `10.84 s`, and R3 STL Export `14.66 s`) + shaded Top/Iso/Slot-Detail/Bolt-Bore visual inspection confirming unified seamless sleeves and unobstructed circular bores
  - [x] **Confirmed by Diego** (`06_v2.2_Paso2_Diseno_R3_Rhino9_diego.gh` saved; STL export toggle explained & verified)
- [ ] **Phase 2B — New R6 Node Design (`New desing/01_v3.0_Diseno_R6_Rhino9.gh` — NEXT):**
  - [x] Full visual + Rhino 8 B-Rep reverse-engineering of [`New desing/R6-6-PLAb-1_RHINO.3dm`](./New%20desing/R6-6-PLAb-1_RHINO.3dm) & [`New desing/R6-6-PLAb-1_FOTO.jpg`](./New%20desing/R6-6-PLAb-1_FOTO.jpg)
  - [x] Confirmed 100% feasible using native Grasshopper components + proven `v2.2.1` unified `Solid Difference` pocket architecture
  - [ ] Confirm 2 preferences with Diego & build `New desing/01_v3.0_Diseno_R6_Rhino9.gh` (leaving all `01_Grasshopper/` files untouched)
  - [ ] Verify R6 via strict binary audit (`verify_gh.ps1`) + headless/live Rhino evaluation + shaded 3D inspection (flat + curved 3D dome nodes)
- [ ] **Phase 3 — Performance Optimization & Optional Naked/Interior Node Filter:** Deferred after R6 is verified

---

## R6 Target Geometry Spec (Extracted from `New desing/R6-6-PLAb-1_RHINO.3dm`)

- **Watertight B-Rep:** `393` faces (`273` planar + `120` cylindrical, `0` NURBS/freeform), `0` naked edges, `is_solid = True`, volume `~27.0 cm³`.
- **Identical Outer Envelope & Scale to `05_v2.1` / `06_v2.2`:**
  - `1.0 model unit = 100 mm`; bounding box `57.74 × 58.01 × 22.01 mm` (`Alto = 22.0 mm`).
  - `1` top rim face at `Z = 0.0 mm`, **`43` pocket/cavity floor faces at `Z = -19.8 mm`** (`1` center + `24` arm pockets + `6` inter-arm D-pockets + `12` outer corner triangular pockets), `1` bottom face at `Z = -22.0 mm` → **`2.2 mm` solid baseplate** (exact match to existing Millipede/planar bottom).
  - Arm outer end faces at `u = 29.0 mm`, width `13.6 mm`, outer end wall `2.0 mm` (`u = 27.0–29.0 mm`).
  - Dual horizontal coaxial bolt bores: `Ø 3.2 mm` (`r = 1.60 mm`) at `Z = -4.54 mm` and `-14.24 mm`, integral outer sleeves `Ø 5.2 mm` (`r = 2.60 mm` → `1.0 mm` wall thickness).
- **4 Structural Changes from R3 → R6:**
  1. **Continuous Concentric Hoop Ring Rib:** Centered on node origin (`R_in = 20.44 mm`, `R_out = 21.94 mm`, **`1.5 mm` thick**). Cuts continuously across all arms (splitting R3's 2 long arm slots into a **`2 × 2` grid = 4 pockets/arm**) and across all inter-arm valleys (splitting each valley into inner D-pocket + outer corner triangles).
  2. **Inner Circular Cavity with Flat Bolt Landings:** `6` flat inner bolt-seating faces at `u = 14.5 mm` (`1.8 mm` wall to inner arm pockets at `u = 16.3 mm`) joined between arms by circular arcs (`R = 14.92 mm` centered at node origin).
  3. **Inter-Arm Curved Arch Rib (Replacing R2/R3 Straight Radial Cavity Rib):** Circular arch rib centered on each inter-arm bisector at `r = 21.96 mm` (`R_in = 5.04 mm`, `R_out = 7.04 mm`, **`2.0 mm` thick**), forming `1` inner D-shaped pocket + `2` outer curved-triangular pockets bounded by the outer concave scallop inner wall (`R = 9.84 mm` centered at `r = 31.28 mm`).
  4. **Arm Longitudinal Walls & Radial Rib:** Central radial rib `2.0 mm` (`v = -1.0..+1.0 mm`), arm longitudinal webs `~2.0 mm`, seamlessly unified with the bolt sleeves via `Solid Difference` carving (`DisjointMeshCount = 1`).
- **3D Dome Adaptation Strategy (3 / 4 / 5 / 6 Arms, Non-Uniform Angles):**
  - Drive hoop ring radius as a normalized ratio along each arm span + `Espesor anillo concéntrico (mm)` slider (default `1.5 mm`).
  - Size inter-arm arch ribs adaptively from each adjacent arm pair's actual angular gap + `Espesor arco entre brazos (mm)` slider (default `2.0 mm`), with a minimum pocket-area filter so acute border angles stay solid instead of creating fragile `< 0.8 mm` walls in Bambu Studio.

---

## Technical Decisions Log

| Decision | Options | Chosen | Date / Notes |
|---|---|---|---|
| Clean baseline | Broken naked/interior split (`02_v1.85_AristasSeparadas_Rhino8.gh`) vs. unified Rhino 8 baseline (`01_v1.85_Base_Unificada_Rhino8.gh`) | **Unified Rhino 8 baseline (`01_v1.85_Base_Unificada_Rhino8.gh`)** | 2026-12-28 — Zero broken list trees; keep both originals untouched |
| Third-party plugins | Strip all plugins vs. keep working plugins (`Millipede`, `LunchBox`, `Pufferfish`, `Flexibility`, `MeshEdit`) | **Keep all working plugins; never use `Patch`** | 2026-12-28 — `Millipede` caps close cleanly for Bambu Lab Slicer |
| Plane stabilization in Rhino 9 | C#/Python script vs. 100% native `Alinear Plano (RH9)` cluster | **100% native `Alinear Plano (RH9)` cluster** | 2026-12-28 — Fully visual & editable; zero script nodes |
| Bar end-face `Vx` axis on sloped dome | Global `-Unit Z` vs. exact per-bar local down axis (`DePlanoBarra.Z → List Item → Sort List`) | **Exact per-bar local down axis** | 2026-12-28 — Eliminates 1-corner index shift on skinny `7×22` & `7×19.8 mm` bars (`17.6° < 25°` slope) |
| Closed-loop seam twist (`f3257b`) | Keep `Join Curves [ad5fc1/d5cb54]` vs. deterministic `End Points → Merge → PolyLine(Closed=True)` | **Deterministic closed `PolyLine`** | 2026-12-28 — Restores `Brep Join Tol [cb2f86]` to `12 / 12` closed Breps |
| Phase 2 R3 arm slot topology | Cut through bottom `Millipede` plate vs. swap `54f55f` top face with 2 vertical slots terminating cleanly at the `19.8 mm` pocket floor (`07b217`/`35b46a`) | **Swap `54f55f` with 19.8 mm pocketed arm cavities** | 2026-12-28 — Matches `R3-6-PLAb-1_FOTO.jpg`'s 2.2 mm bottom baseplate, preserves `Millipede` caps (`468e27`/`5f1df7`), keeps `cb2f86` at `12/12` with `0` extra naked edges |
| Phase 2 bolt sleeves & bore clearance (v2.2.1 fix) | Separate overlapping hollow cylinder meshes (caused disjoint pieces in Bambu Studio & inner-rib walls slicing through bolt bore) vs. subtracting solid outer-sleeve cylinders from closed slot-void prisms (`Solid Difference`) | **Unified `Solid Difference` slot pockets (`c96d41 DisjointMeshCount = 1`)** | 2026-12-28 — Zero separate sleeve meshes, 100% unobstructed cylindrical bolt bores, `cb2f86 = 12/12` (`nakedBrep = 208` matching R2), faster solve (`17.85 s` RH8) |
| Phase 2 STL export on curved domes | Raw `Cap Holes → Solid Union` (fails/red-errors on non-planar Millipede bottom) vs. `Boundary Surfaces → Brep Join.Closed → Solid Union` + `Combine Data` fallback | **Closed-check `Solid Union` + `Combine Data` fallback** | 2026-12-28 — `0` red errors on both flat and curved 3D dome models; watertight single solid on flat nodes and `12/12` welded Millipede+Sleeves on curved domes |
| Phase 2B R6 file organization | Overwrite `06_v2.2` in `01_Grasshopper/` vs. preserve all previous `.gh` versions untouched in `01_Grasshopper/` and start R6 series in `New desing/` | **Preserve `01_Grasshopper/` untouched; start R6 `.gh` series in `New desing/`** | 2027-01-02 — Requested explicitly by Diego (`New desing/01_v3.0_Diseno_R6_Rhino9.gh`) |

---

## Session Handoff Notes

- **Completed in previous session (2026-12-28 → 2027-01-02):**
  - Phase 2 R3 (`01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh` v2.2.1 Unified, `2,472` objects, `0` errors) built, fixed for single-mesh Bambu Studio export & unobstructed bolt bores, verified, and confirmed by Diego.
  - Full geometric reverse-engineering of Diego's new R6 design (`New desing/R6-6-PLAb-1_RHINO.3dm` & `R6-6-PLAb-1_FOTO.jpg`) completed and documented above.
- **Immediate next steps (Start here in the new conversation):**
  1. Ask Diego to confirm the **2 open preferences** before building `New desing/01_v3.0_Diseno_R6_Rhino9.gh`:
     - **Canvas cleanliness:** Dedicated R6-only definition (no legacy R2/R3 toggle since `05_v2.1` & `06_v2.2` remain in `01_Grasshopper/`), OR keep a mode toggle inside the R6 file?
     - **Default bolt-sleeve wall thickness:** `1.0 mm` (exact match to `R6-6-PLAb-1_RHINO.3dm`) OR `1.2 mm` (tested in `06_v2.2_Paso2_Diseno_R3_Rhino9_diego.gh`)?
  2. Build reproducible PowerShell/C# builder (`scripts/build_v3_0_r6_rhino9.ps1`) → `New desing/01_v3.0_Diseno_R6_Rhino9.gh` (100% native GH components, starting from verified `05_v2.1` + `v2.2.1` unified `Solid Difference` pocket pattern).
  3. Run Gate 1 (`verify_gh.ps1`) + Gate 2 (headless Rhino 8 / live Rhino 9 evaluation + shaded renders across flat 6-arm and curved 3/4/5/6-arm dome nodes, verifying `DisjointMeshCount = 1`, `0` red errors, unobstructed bolt bores, and clean printable wall thicknesses).
