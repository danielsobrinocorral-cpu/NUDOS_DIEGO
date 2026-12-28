# Engineering Plan — Triangulated Nodes (`NUDOS_DIEGO`)

Approved two-stage implementation plan separating **Rhino 9 compatibility** from the **R2 → R3 geometric redesign**, followed by **Phase 3 optimization**.

---

## Phase 1 — Clean Rhino 9 Compatibility (`05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`) — ✅ COMPLETED

- **Baseline:** Clean unified Rhino 8 file (`01_Grasshopper/01_v1.85_Base_Unificada_Rhino8.gh`, `2,259` objects, `0` errors).
- **Fixes Applied (100% native Grasshopper, zero embedded scripts):**
  1. Stabilized all **36 active `Is Planar` / `Planar` sites** (`12` main canvas + `24` inside the 8 `Perfil Nudo Abajo/Arriba` clusters) + outer bolt `Plane Origin [908569]` using the native `Alinear Plano (RH9)` cluster.
  2. Corrected bar normal sign (`-ea5ce1.Z` / `-92d2c4.Z`) so top/bottom offset rings match Rhino 8 Z heights.
  3. Replaced global `-Unit Z` with each bar's exact local down axis (`DePlanoBarra.Z → List Item → Sort List`) on all bar end-face sorting sites to eliminate 1-corner index rotation on skinny `7 × 22 mm` and `7 × 19.8 mm` bars on steep dome nodes.
  4. Moved `Flatten` (`Mapping=1`) from INPUT → OUTPUT on `Join Curves` (`7abd64`, `198a27`, `b80ebb`, `3e39ea`) to prevent node index scrambling in Rhino 9.
  5. Added deterministic closed `PolyLine(Closed=True)` loops (`RH9 — Polilíneas Sin Giro (RuledSrf)`) before `Ruled Surface [f3257b]` to eliminate bowtie twists and restore `Brep Join with Tolerance [cb2f86]` to `12 / 12` closed Breps.
- **Verification:** `29 / 29` key pipeline checkpoints `[MATCH]` Rhino 8 within `0.0000–0.0002` units; `0` red errors; `130` inherited orange warnings (vs. `148` in Rhino 8); `13.36 s` solve time (vs. `27.15 s` in Rhino 8).

---

## Phase 2 — R2 → R3 Node Redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh`) — ✅ BUILT & VERIFIED (Pending Live Rhino 9 Sign-off & R3 PDF Guide)

Built reproducibly via `scripts/build_v2_2_r3_rhino9.ps1` directly on top of `05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh` (`2,321 → 2,461` objects, `4` compact green `R3 —` groups, `0` binary audit issues, `0` red errors across R3 Fast / R2 / STL Export modes):

- **Group 01 (`R3 — 01. Parámetros y Control R2/R3`):**
  - `Modo diseño (False=R2, True=R3)` (Boolean Toggle, default `True`, gates R3 Groups 06 & 07 upstream via `Dispatch`)
  - `Unir sólido final para exportar STL` (Boolean Toggle, default `False`, gates `Solid Union` upstream via `Dispatch` for instant slider editing)
  - `Espesor paredes brazo (mm)` (`2.0 mm`, range `0.8..4.0`)
  - `Espesor nervio central (mm)` (`2.0 mm`, range `0.8..4.0`)
  - `Espesor pared casquillo tornillo (mm)` (`1.6 mm`, range `0.6..4.0`, `D_ext = 6.4 mm`)
- **Group 06 (`R3 — 06. Aligeramiento Brazos`):** Replaces R2 solid arm top face `[54f55f]` with 2 parallel vertical slots + central radial vertical rib + 8 vertical slot walls + 2 flat slot floors at the exact `19.8 mm` pocket floor level (`b20bcf`/`447179` & `07b217`/`35b46a`), keeping the `2.2 mm` bottom plate (`468e27`/`5f1df7`) intact and `cb2f86` at `12 / 12` with `0` extra naked edges.
- **Group 07 (`R3 — 07. Casquillos Cilíndricos Tornillos`):** 2 horizontal coaxial closed solid hollow bolt sleeves per arm (`100 / 100` `IsSolid = True` Breps, `100 / 100` closed `0`-naked-loop Meshes), inset `0.5 mm` inside inner/outer walls to prevent coplanar z-fighting, with grafted `Extrude` Direction and `SimplifyData` tree alignment (`12br/100`).
- **Group 08 (`R3 — 08. Ensamblaje Rápido y Exportación STL`):** Fast `Mesh Join → Weld → Unify` preview path (`False`) + upstream `Dispatch`-gated planar-cap closed check → `Solid Union` + `Combine Data` fallback (`True`, single watertight solid on flat nodes and `12 / 12` welded Millipede+Sleeves on curved 3D domes with `0` red errors). Visible output: `NUDO_R3_FINAL`.
- **Documentation:** Update the Spanish illustrated R3 visual guide PDF after Diego's live Rhino 9 confirmation.

---

## Phase 3 — Optimization & Optional Edge Separation (Future)

- Profile bottlenecks and simplify redundant branches for maximum speed.
- Re-introduce clean naked vs. interior node filtering without breaking data trees once Phases 1 & 2 are verified.
