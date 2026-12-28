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

## Phase 2 — R2 → R3 Node Redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh`) — ⏳ NEXT

Starting strictly from the verified Phase 1 file, add ONE clean, 100% native, upstream `Dispatch`-gated R3 module matching `04_Referencias_Nudos/Nudo_Objetivo_R3/R3-6-PLAb-1_FOTO.jpg`:

- **Group 01 (Control Panel):**
  - `Modo diseño (False=R2, True=R3)` (Boolean Toggle, gates R3 module upstream via `Dispatch`)
  - `Unir sólido final para exportar STL` (Boolean Toggle, default `False`, gates `Solid Union` upstream via `Dispatch` for instant slider editing)
  - `Espesor paredes brazo (mm)`
  - `Espesor nervio central (mm)`
  - `Espesor pared casquillo tornillo (mm)`
- **Group 06 (R3 Arm Slots & Central Rib):** 2 parallel vertical through-slots per arm + central radial vertical rib (strictly 1 direction vector per arm to prevent tree duplication).
- **Group 07 (R3 Coaxial Bolt Sleeves):** 2 horizontal coaxial cylindrical sleeves per arm (`Extrude` Direction properly grafted).
- **Group 08 (Watertight Bambu Lab STL Output):** Fast Mesh preview path (`False`) + watertight `Brep Join → Solid Union → Mesh Brep` (`0 naked edges`) export path (`True`).
- **Documentation:** Update the Spanish illustrated R3 visual guide PDF after Phase 2 verification.

---

## Phase 3 — Optimization & Optional Edge Separation (Future)

- Profile bottlenecks and simplify redundant branches for maximum speed.
- Re-introduce clean naked vs. interior node filtering without breaking data trees once Phases 1 & 2 are verified.
