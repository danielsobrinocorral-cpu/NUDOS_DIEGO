---
description: Mandatory native Grasshopper (.gh) editing, Rhino 8 vs Rhino 9 numerical verification, and Bambu Lab watertight STL rules.
---

# Native Grasshopper & Rhino 9 Verification Rules

1. **100% Native Components:** Never embed C# or Python scripting components inside `.gh` files; use native Grasshopper clusters and components only.
2. **Untouched Baselines:** Never overwrite `01_Grasshopper/01_v1.85_Base_Unificada_Rhino8.gh` or `02_v1.85_AristasSeparadas_Rhino8.gh`.
3. **Keep Working Plugins & Avoid `Patch`:** Keep `Millipede`, `LunchBox`, `Pufferfish`, `Flexibility`, and `MeshEdit` intact while they solve cleanly in Rhino 9. Never replace `Millipede` caps with `Patch` (creates open edges in Bambu Lab Slicer).
4. **Compact Local Grouping:** Leave all existing canvas groups untouched; group newly added helpers in compact blue `RH9 —` or green `R3 —` groups and always run `PruneStaleGroupIds()`.
5. **Two-Gate Verification Before Release:**
   - Gate 1: Run `.agents/skills/rhino8-to-rhino9-gh/scripts/verify_gh.ps1` and require `0` duplicate IDs, `0` dangling wires, `0` IO messages (`badAccessZero=0`), `0` locked params on unlocked components, and `0` unaligned active planar sites.
   - Gate 2: Evaluate in live Rhino 9 via `eval_gh_rh9_live.py` (never closing user tabs) and diff against `rh8_baseline.json` via `diff_rh8_rh9.ps1` until active checkpoints match (`0` new errors/warnings).
6. **Upstream `Dispatch` Gating:** Gate expensive 3D booleans (`Solid Union`) and optional R3 modules **upstream** with `Dispatch` so default canvas interaction remains fast.
