# CONTEXT.md — Living Project State (`NUDOS_DIEGO`)

- **Last updated:** 2026-12-28
- **Current phase:** Phase 2 **BUILT & VERIFIED (`0` errors across R3 Fast / R2 / STL Export)** · Ready for live Rhino 9 confirmation by Diego & Spanish R3 PDF guide update
- **Active Grasshopper file:** [`01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh`](./01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh)
- **Verified Phase 1 baseline:** [`01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`](./01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh)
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
  - [ ] Live Rhino 9 check by Diego (`eval_gh_rh9_live.py`) & illustrated Spanish R3 PDF guide update after user confirmation
- [ ] **Phase 3 — Performance Optimization & Optional Naked/Interior Node Filter:** Deferred after Phase 2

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

---

## Session Handoff Notes

- **Phase 2 Rhino 9 build:** `01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh` (`2,461` objects, `0` binary audit issues, `0` red errors across R3 Fast / R2 / STL Export modes, `100 / 100` closed solid bolt sleeves, `12 / 12` joined node Breps in `cb2f86`, visually verified via shaded top/iso/cross-section renders).
- **Next steps:**
  1. Open `01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh` in **Rhino 9** and optionally run `eval_gh_rh9_live.py` (pre-configured in `.agents/skills/rhino8-to-rhino9-gh/scripts/eval_cfg.json`) to record live Rhino 9 solve time & confirm visual match.
  2. Tune default slider values (`2.0 / 2.0 / 1.6 mm`) if desired, then generate the updated illustrated Spanish R3 visual guide PDF (`02_Documentacion/Guia_Visual_Nudos_R3_Rhino9.pdf`).
  3. Proceed to Phase 3 (performance profiling + optional naked/interior edge separation) once Diego signs off on Phase 2.
