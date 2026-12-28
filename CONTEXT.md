# CONTEXT.md — Living Project State (`NUDOS_DIEGO`)

- **Last updated:** 2026-12-28
- **Current phase:** Phase 1 **COMPLETED & VERIFIED (`29 / 29 MATCH`)** · Ready for Phase 2 (`R2 → R3` redesign) on user greenlight
- **Active Grasshopper file:** [`01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`](./01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh)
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
- [ ] **Phase 2 — R2 → R3 Redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh`):** Blocked until user confirms ready to begin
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
| Phase 2 boolean gating | `Stream Filter` after `Solid Union` vs. upstream `Dispatch` before `Solid Union` | **Upstream `Dispatch` gating (default `False`)** | 2026-12-28 — Prevents 10-minute canvas hangs while editing sliders |

---

## Session Handoff Notes

- **Verified Rhino 9 build:** `01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh` matches Rhino 8 on **29 / 29** active checkpoints (`1,322 / 1,386` shared components exact; remaining 64 are unused `Evaluate Surface.Point/Frame` outputs, a scratch 2D diagram at `(0,0,0)`, and an inactive `OffsetMesh` branch).
- **Important reminders for Phase 2 (`build_v2_2_r3_rhino9.ps1`):**
  1. Build directly on top of `01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`.
  2. Gate both `Modo diseño (False=R2, True=R3)` and `Unir sólido final para exportar STL` **upstream** with `Dispatch`.
  3. In R3 arm slots (Group 06), use **1 vector per arm** (not 2-bolt vectors) to avoid 2× tree duplication, and **graft** the `Extrude` Direction in Group 07.
  4. Verify in live Rhino 9 with `eval_gh_rh9_live.py` (`0` errors, fast solve time) and update the illustrated Spanish R3 PDF guide after user confirmation.
