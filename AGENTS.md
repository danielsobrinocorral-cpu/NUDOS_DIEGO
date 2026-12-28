# AGENTS.md — NUDOS_DIEGO (Estructura Triangulada Paramétrica · Rhino 9 / Grasshopper)

> **Auto-loaded project context for Antigravity (PC & Laptop).**
> Always read [`CONTEXT.md`](./CONTEXT.md) and [`02_Documentacion/ENGINEERING_PLAN.md`](./02_Documentacion/ENGINEERING_PLAN.md) at the start of every session to pick up exact project state across devices.

---

## 1. Project Goal & Operating Directive

This repository develops a **parametric Grasshopper (`.gh`) system** for a triangulated spatial structure (wooden bars + 3D-printed PLA/PETG structural nodes fabricated on a **Bambu Lab** slicer/printer):

- **Phase 1 (Complete & Numerically Verified — `29 / 29 MATCH`):** Clean migration from Rhino 8 (`01_v1.85_Base_Unificada_Rhino8.gh`) to **Rhino 9** (`05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`) using **100% native Grasshopper components**.
- **Phase 2 (Next — Pending User Greenlight):** R2 → R3 node redesign (`06_v2.2_Paso2_Diseno_R3_Rhino9.gh`) matching [`04_Referencias_Nudos/Nudo_Objetivo_R3/R3-6-PLAb-1_FOTO.jpg`](./04_Referencias_Nudos/Nudo_Objetivo_R3/R3-6-PLAb-1_FOTO.jpg):
  - 2 parallel vertical through-slots per arm,
  - central radial vertical rib,
  - 2 horizontal coaxial cylindrical bolt-hole sleeves,
  - 3 millimeter sliders (`Espesor paredes brazo (mm)`, `Espesor nervio central (mm)`, `Espesor pared casquillo tornillo (mm)`),
  - `Modo diseño (False=R2, True=R3)` upstream `Dispatch` toggle,
  - `Unir sólido final para exportar STL` upstream `Dispatch` toggle (default `False` for instant canvas editing; `True` for watertight Bambu Lab `.stl` export).
- **Phase 3 (Future):** Performance optimization + optional clean naked/interior edge node separation after Phase 2 is verified.

---

## 2. Hard Engineering & Grasshopper Rules

1. **100% Native Grasshopper Components Only:** Never embed C# or Python script components inside `.gh` files so Diego can read, debug, and modify everything visually.
2. **Never Edit Untouched Rhino 8 Baselines:** Keep `01_v1.85_Base_Unificada_Rhino8.gh` and `02_v1.85_AristasSeparadas_Rhino8.gh` byte-for-byte untouched.
3. **Preserve Working Third-Party Plugins:** `Millipede`, `LunchBox`, `Pufferfish`, `Flexibility`, and `MeshEdit` work cleanly on Diego's Rhino 9. Never use `Patch` (produces open edges that fail Bambu Lab Slicer).
4. **Non-Destructive Canvas Grouping:** Never alter existing original groups. Add only compact local blue `RH9 —` or green `R3 —` groups around newly added components, and prune stale group GUIDs.
5. **Mandatory Numerical Verification:** Never declare a `.gh` build ready without running both the strict binary audit (`verify_gh.ps1`) and the Rhino 8 vs. Rhino 9 component-by-component diff (`diff_rh8_rh9.ps1`).
6. **Upstream `Dispatch` Gating for Heavy Booleans:** Never run `Solid Union` unconditionally on canvas open (never use `Stream Filter` *after* a heavy boolean — always gate *before* the boolean with `Dispatch`).
7. **Live Rhino Safety:** Never close or kill an open Rhino window. Evaluate Rhino 9 definitions silently in memory using `eval_gh_rh9_live.py`.

---

## 3. Reusable Skills & Rules in This Repository

- [`.agents/skills/rhino8-to-rhino9-gh/SKILL.md`](./.agents/skills/rhino8-to-rhino9-gh/SKILL.md) — End-to-end Grasshopper Rhino 8 → Rhino 9 migration and numeric verification skill.
- [`.agents/rules/gh-workflow.md`](./.agents/rules/gh-workflow.md) — Auto-loaded native Grasshopper authoring and verification rules.
- [`.agents/rules/auto-sync-docs.md`](./.agents/rules/auto-sync-docs.md) — Auto-loaded rule to keep `CONTEXT.md` and repository documentation synchronized.
