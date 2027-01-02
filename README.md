# NUDOS_DIEGO — Parametric Triangulated Structure Nodes (Rhino 9 / Grasshopper)

Parametric Grasshopper (`.gh`) design system for triangulated spatial-frame timber bars and 3D-printed structural nodes (Bambu Lab Slicer / PLA-PETG), migrated from **Rhino 8** to **Rhino 9** with **100% native Grasshopper components** and verified numerically component-by-component.

---

## Project Milestones

- **Phase 1 (Complete — Verified `29 / 29 MATCH`):** Surgical Rhino 8 → Rhino 9 compatibility upgrade from the clean unified Rhino 8 baseline (`01_v1.85_Base_Unificada_Rhino8.gh`) to **`01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`** (`13.36 s` solve vs. `27.15 s` in Rhino 8, `0` red errors, `0` new warnings, `0` IO messages, `12 / 12` closed Breps in `Brep Join with Tolerance`, all 8 `Perfil Nudo` clusters & final `Mesh Join`s matching to `0.0000 mm`). Full illustrated report: [`02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf`](./02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf).
- **Phase 2 (Complete & Verified v2.2.1 Unified): R2 → R3 Node Redesign (`01_Grasshopper/06_v2.2_Paso2_Diseno_R3_Rhino9.gh`):** Built reproducibly via [`scripts/build_v2_2_r3_rhino9.ps1`](./scripts/build_v2_2_r3_rhino9.ps1) directly on top of Phase 1 (`2,472` objects, `4` green `R3 —` groups, `0` binary audit issues, `0` red errors across R3 Unified / R2 / STL Export modes). Matches [`04_Referencias_Nudos/Nudo_Objetivo_R3/R3-6-PLAb-1_FOTO.jpg`](./04_Referencias_Nudos/Nudo_Objetivo_R3/R3-6-PLAb-1_FOTO.jpg) using unified `Solid Difference` slot pockets so cylindrical bolt sleeves are native faces of the single node Brep (`c96d41 DisjointMeshCount = 1`, zero separate cylinder shells in Bambu Studio, and 100% unobstructed circular bolt bores).
- **Phase 2B (Next — Spec Ready): New R6 Node Redesign (`New desing/`):** Preserves all previous `.gh` versions untouched in `01_Grasshopper/` and adapts the native Grasshopper pipeline to Diego's new R6 lattice (`New desing/R6-6-PLAb-1_RHINO.3dm` & `R6-6-PLAb-1_FOTO.jpg`: continuous concentric hoop ring rib creating `2 × 2` arm pockets, circular inner cavity with flat bolt landings, curved inter-arm arch ribs with inner D-pocket + 2 outer corner triangles, and integral unified bolt sleeves).
- **Phase 3 (Future): Performance Optimization & Optional Naked/Interior Edge Split** after R6 is verified.

---

## Working Across PC & Laptop (Antigravity Context Sync)

Chat histories in Antigravity are stored locally per device, so **all persistent project context lives in this repository**:

| File / Folder | Purpose |
|---|---|
| [`AGENTS.md`](./AGENTS.md) | Permanent project specification, native Grasshopper rules, and Phase 1–3 constraints (auto-loaded by Antigravity) |
| [`CONTEXT.md`](./CONTEXT.md) | Living progress tracker, verified checkpoint state, decisions log, and session handoff notes |
| [`01_Grasshopper/`](./01_Grasshopper/) | Chronological `.gh` definitions from untouched Rhino 8 originals (`01`–`02`) to verified Rhino 9 R2 (`05`) and R3 (`06`) builds (preserved untouched) |
| [`New desing/`](./New%20desing/) | New **R6** node reference photo/3D B-Rep (`R6-6-PLAb-1`) and target folder for the upcoming `v3.0` R6 Grasshopper series |
| [`02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf`](./02_Documentacion/Informe_Migracion_Rhino8_a_Rhino9.pdf) | Complete 4-page Spanish visual migration report (all 5 Rhino 9 breaking changes, cluster architecture, 29/29 numeric diff table) |
| [`02_Documentacion/ENGINEERING_PLAN.md`](./02_Documentacion/ENGINEERING_PLAN.md) | Approved phased engineering plan (Phase 1 compatibility, Phase 2 R2 → R3 redesign, Phase 3 optimization) |
| [`03_Errores_Cronologicos/`](./03_Errores_Cronologicos/) | Chronologically organized debugging screenshots and IO logs (`2026-12-27` and `2026-12-28`) |
| [`04_Referencias_Nudos/`](./04_Referencias_Nudos/) | Real physical reference photos of current `R2` nodes and target `R3` nodes before/after testing |
| [`.agents/skills/rhino8-to-rhino9-gh/`](./.agents/skills/rhino8-to-rhino9-gh/SKILL.md) | Reusable Antigravity skill + C#/PowerShell/Python verification scripts for migrating any `.gh` file from Rhino 8 to Rhino 9 |
| [`.agents/rules/gh-workflow.md`](./.agents/rules/gh-workflow.md) | Auto-loaded native Grasshopper authoring & two-gate verification rules |
| [`.agents/rules/auto-sync-docs.md`](./.agents/rules/auto-sync-docs.md) | Auto-loaded rule keeping `CONTEXT.md` and GitHub synchronized after substantive updates |
| [`scripts/`](./scripts/) | Reproducible Phase 1 `.gh` builder and migration PDF generator scripts |
| [`exports/`](./exports/) | Reserved for Phase 2 watertight Bambu Lab `.stl` / `.3mf` node exports |

---

## Repository Tree

```text
NUDOS_DIEGO/
├── AGENTS.md
├── CONTEXT.md
├── README.md
├── .gitignore
├── .agents/
│   ├── rules/
│   │   ├── auto-sync-docs.md
│   │   └── gh-workflow.md
│   └── skills/
│       └── rhino8-to-rhino9-gh/
│           ├── SKILL.md
│           ├── references/rhino9-breaking-changes.md
│           └── scripts/ (gh_lib.cs, gh_editor.cs, eval_gh_rh8.py, eval_gh_rh9_live.py, diff_rh8_rh9.ps1, verify_gh.ps1)
├── 01_Grasshopper/
│   ├── 01_v1.85_Base_Unificada_Rhino8.gh
│   ├── 02_v1.85_AristasSeparadas_Rhino8.gh
│   ├── 03_v2.0_Borrador_R3_Rhino9_Archivado.gh
│   ├── 04_v2.0_Borrador_R3_Diego_Archivado.gh
│   ├── 05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh
│   ├── 06_v2.2_Paso2_Diseno_R3_Rhino9.gh
│   └── 06_v2.2_Paso2_Diseno_R3_Rhino9_diego.gh
├── New desing/
│   ├── R6-6-PLAb-1_FOTO.jpg
│   └── R6-6-PLAb-1_RHINO.3dm
├── 02_Documentacion/
│   ├── ENGINEERING_PLAN.md
│   ├── Informe_Migracion_Rhino8_a_Rhino9.pdf
│   └── Archivo/Guia_Visual_Script_Nudos_R3_v2.0_Borrador.pdf
├── 03_Errores_Cronologicos/
│   ├── 2026-12-27_Sesion1_Primeros_Intentos/
│   └── 2026-12-28_Sesion2_Depuracion_Rhino9/
├── 04_Referencias_Nudos/
│   ├── Nudo_Actual_R2/
│   └── Nudo_Objetivo_R3/
├── exports/
└── scripts/
```

---

## Setup on Your PC / Laptop

1. Clone and open the repository in Antigravity:
   ```powershell
   git clone https://github.com/danielsobrinocorral-cpu/NUDOS_DIEGO.git
   cd NUDOS_DIEGO
   ```
2. Open **`01_Grasshopper/05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh`** in **Rhino 9 → Grasshopper**.
3. When switching machines, pull the latest commit, open a chat in Antigravity, and say: *"Read `CONTEXT.md` and let's continue."*
