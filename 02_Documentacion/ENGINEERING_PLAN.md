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

## Phase 2 — R2 → R3 Node Redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh` v2.2.1 Unified) — ✅ BUILT & VERIFIED (Pending Live Rhino 9 Sign-off & R3 PDF Guide)

Built reproducibly via `scripts/build_v2_2_r3_rhino9.ps1` directly on top of `05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh` (`2,321 → 2,472` objects, `4` compact green `R3 —` groups, `0` binary audit issues, `0` red errors across R3 Unified / R2 / STL Export modes):

- **Group 01 (`R3 — 01. Parámetros y Control R2/R3`):**
  - `Modo diseño (False=R2, True=R3)` (Boolean Toggle, default `True`, gates R3 Groups 06 & 07 upstream via `Dispatch`)
  - `Unir sólido final para exportar STL` (Boolean Toggle, default `False`, gates planar-cap STL closing upstream via `Dispatch`)
  - `Espesor paredes brazo (mm)` (`2.0 mm`, range `0.8..4.0`)
  - `Espesor nervio central (mm)` (`2.0 mm`, range `0.8..4.0`)
  - `Espesor pared casquillo tornillo (mm)` (`1.6 mm`, range `0.6..3.0`, `D_ext = 6.4 mm`)
- **Group 07 (`R3 — 07. Casquillos Cilíndricos Tornillos (Volumen Sólido)`):** 2 closed solid outer-sleeve cylinders per arm (`50br/100`, `100 / 100` `IsSolid = True`, oversized `±1 mm` axially) used directly as cutting volumes so the cylindrical sleeve walls become native faces of the node Brep.
- **Group 06 (`R3 — 06. Aligeramiento Brazos + Casquillos Integrados`):** Builds 2 closed solid slot-void prisms per arm (`50/50` `IsSolid = True`), subtracts the 2 solid outer-sleeve cylinders via native `Solid Difference` (trimming the central rib cleanly around both sleeves so **zero** inner walls obstruct the bolt bores), culls only the top cap face (`Surface Closest Point → Smaller Than(0.001, d) → Cull Pattern → Path Mapper {A;B;C}->{A;B}`), and joins into ONE seamless 19-face Brep per arm (`Brep_Brazo_R3 = 50br/50`, `naked = 4/arm`) → `cb2f86 = 12br/12` (`nakedBrep = 208`, identical to R2) and `c96d41 DisjointMeshCount = 1` (**zero separate bolt cylinder meshes in Bambu Studio**).
- **Group 08 (`R3 — 08. Ensamblaje Único y Exportación STL`):** Single unified node mesh (`b2657d → Weld → Unify`) + upstream `Dispatch`-gated planar-cap closing for `0`-naked-edge flat-node STL export. Visible output: `NUDO_R3_FINAL`.

---

## Phase 2B — New R6 Node Redesign (`New desing/01_v3.0_Diseno_R6_Rhino9.gh`) — 🔜 NEXT

Preserves all R2 & R3 `.gh` files untouched in `01_Grasshopper/` and starts the new R6 Grasshopper generation inside `New desing/` matching `New desing/R6-6-PLAb-1_RHINO.3dm` & `R6-6-PLAb-1_FOTO.jpg` (100% native GH components):

- **Preserved Envelope:** Same `22.0 mm` height, `19.8 mm` pocket floor (`2.2 mm` bottom baseplate), `13.6 mm` flat arm end faces (`u = 29.0 mm`), and `Ø 3.2 mm` coaxial dual bolt holes.
- **4 Parametric R6 Features:**
  1. **Continuous Concentric Hoop Ring Rib** (`1.5 mm` default, `R = 20.44–21.94 mm` on 6-arm ref; proportional ratio along arm span on 3D dome nodes) dividing each arm into a `2 × 2` pocket grid and splitting inter-arm valleys into inner/outer zones.
  2. **Inner Circular Cavity with Flat Bolt Landings** (`R = 14.92 mm` circular arc transitions between the flat inner washer/nut seating faces at `u = 14.5 mm`).
  3. **Inter-Arm Curved Arch Rib** (`2.0 mm` default, `R = 5.04–7.04 mm` centered on bisector at `r = 21.96 mm` on 6-arm ref; adaptive to angular gap on 3–6 arm nodes with minimum pocket-area filter), creating `1` inner D-pocket + `2` outer corner triangular pockets per inter-arm zone.
  4. **Unified Integral Bolt Sleeves** (`1.0 mm` or `1.2 mm` wall) via `v2.2.1` `Solid Difference` pocket carving (`DisjointMeshCount = 1`, zero disjoint Bambu Studio meshes, zero bore obstructions).

---

## Phase 3 — Optimization & Optional Edge Separation (Future)

- Profile bottlenecks and simplify redundant branches for maximum speed.
- Re-introduce clean naked vs. interior node filtering without breaking data trees once Phases 1 & 2 are verified.
