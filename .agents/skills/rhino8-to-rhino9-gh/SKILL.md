---
name: rhino8-to-rhino9-gh
description: >-
  Migrate and numerically verify Grasshopper (.gh) definitions from Rhino 8 to
  Rhino 9 using 100% native Grasshopper components. Use when upgrading a .gh
  file to Rhino 9, fixing flipped Is Planar / Planar planes, Join Curves
  branch-order or closed-loop seam scrambling, or running automated Rhino 8 vs.
  Rhino 9 component-by-component geometric diffs.
---

# Grasshopper Rhino 8 → Rhino 9 Migration Skill

A deterministic, verification-first workflow to upgrade any Grasshopper (`.gh`)
definition from **Rhino 8** to **Rhino 9** using **100% native Grasshopper
components** (zero embedded C#/Python scripts), while proving geometric
equivalence component-by-component.

## Golden Rules

1. **Never edit the Rhino 8 original in place.** Always keep the Rhino 8 file as
   an untouched backup and generate a new versioned `.gh` file.
2. **Never blindly remove third-party plugins.** Keep plugins that already load
   and solve cleanly in Rhino 9 (`Millipede`, `LunchBox`, `Pufferfish`,
   `Flexibility`, `MeshEdit`, etc.) unless a specific component fails.
3. **Never alter existing canvas groups.** Add only compact local blue `RH9`
   groups around newly inserted helper nodes and prune stale group GUIDs.
4. **Never assume a fix worked without a Rhino 8 vs. Rhino 9 numeric diff.**
   Compare every shared component's branch counts, item counts, bounding boxes,
   and curve seams/directions against Rhino 8 ground truth.
5. **Never kill or close a running user Rhino session.** Rhino 9 evaluation runs
   in-memory inside the user's open session without touching open tabs.

---

## Step-by-Step Procedure

### Step 1 — Capture Rhino 8 Ground-Truth Fingerprint

Configure `eval_cfg.json` with `gh_path` (the untouched Rhino 8 `.gh` file) and
`out_json` (`rh8_baseline.json`), then evaluate headlessly with Rhino 8:

```powershell
& "C:\Program Files\Rhino 8\System\Rhino.exe" /nosplash /runscript="_-RunPythonScript `"$PWD\.agents\skills\rhino8-to-rhino9-gh\scripts\eval_gh_rh8.py`" _-Exit _No"
```

This records every component's runtime errors, warnings, branch counts, item
counts, bounding boxes, and geometry samples (`Point`, `Line`, `Curve` start/mid/end,
`Plane` origin/X/Z, `Brep` face count/solid flag).

### Step 2 — Audit for the 5 Known Rhino 9 Breaking Changes

Consult [references/rhino9-breaking-changes.md](./references/rhino9-breaking-changes.md)
and scan the `.gh` binary (both main canvas **and** embedded `ClusterDocument`
chunks) for:

1. **Active `Is Planar` / `Planar` components** (and `Plane Origin` fed by
   planar faces): Rhino 9 flips `Z` and rotates `X` arbitrarily.
2. **Reference plane sign**: Check the exact `Z` sign of upstream reference
   planes in `rh8_baseline.json` before choosing `+Z` vs. `-Z`.
3. **Steep-slope / skinny cross-section corner sorting**: Global `-Unit Z` fails
   when `atan2(width/2, height/2) < slope_angle`. Map each member's **exact local
   axis** (`Deconstruct Plane → List Item → Sort List`) into `Vx` instead.
4. **`Join Curves` with `Flatten` (`Mapping=1`) on INPUT**: Rhino 9's
   `Curve.JoinCurves()` returns disjoint loops from a flat list in arbitrary
   order. Move `Flatten` from **INPUT → OUTPUT** so each branch joins in
   deterministic branch order first.
5. **`Join Curves` feeding `Ruled Surface` (closed loops)**: Rhino 9 picks
   non-deterministic start corners/seams on closed 4-segment loops, twisting
   ruled surfaces into bowties. Replace the closed loop input with deterministic
   `End Points → Merge → PolyLine (Closed=True)` (or `Seam + Flip Curve` for
   non-linear loops).

### Step 3 — Patch Losslessly Using Native `GH_IO` Editors

Use [scripts/gh_lib.cs](./scripts/gh_lib.cs) and
[scripts/gh_editor.cs](./scripts/gh_editor.cs) in a reproducible PowerShell
builder script:

- Insert the 100% native `Alinear Plano (RH9)` cluster (`Deconstruct Plane →
  Dot Product → Flip Plane → Align Plane`) via `AddAlignPlaneCluster(...)`.
- For face-sorting sites, center planes first via `Plane Origin(Area.Centroid)`
  and point `Vz` cleanly to the exact node center (never `Closest Point` to
  neighboring bar midpoints).
- Always call `PruneStaleGroupIds()` and update `ObjectCount` before writing.

### Step 4 — Run Strict Binary & Wiring Integrity Audit

Before opening in Rhino 9, run [scripts/verify_gh.ps1](./scripts/verify_gh.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File ".\.agents\skills\rhino8-to-rhino9-gh\scripts\verify_gh.ps1" -TargetFile ".\path\to\migrated_rh9.gh"
```

Require **zero** issues across all checks:
- `dupIds=0`, `danglingWires=0`, `staleGrpRefs=0`, `clusterErrs=0`
- `badAccessZero=0` (prevents `IO generated messages` popups)
- `lockedParamsOnUnlocked=0`, `missingReqInputs=0`, `unalignedActivePlanar=0`

### Step 5 — Evaluate in Rhino 9 & Numerically Diff Against Rhino 8

Update `eval_cfg.json` (`rh9_gh_path` and `rh9_out_json`), then run
[scripts/eval_gh_rh9_live.py](./scripts/eval_gh_rh9_live.py) inside the user's
open Rhino 9 command bar (evaluates silently in memory without closing tabs):

```text
_-RunPythonScript "<absolute-path>\.agents\skills\rhino8-to-rhino9-gh\scripts\eval_gh_rh9_live.py"
```

Then run [scripts/diff_rh8_rh9.ps1](./scripts/diff_rh8_rh9.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File ".\.agents\skills\rhino8-to-rhino9-gh\scripts\diff_rh8_rh9.ps1" -Rh8Json ".\rh8_baseline.json" -Rh9Json ".\rh9_result.json" -Tol 0.005
```

Inspect every `[DIFF]` (including per-item `samples` on closed curves and Brep
counts on `Brep Join` / `Mesh Join`), refine the builder script, and re-run
until **0 new errors**, **0 new warnings**, and **100% of active pipeline
checkpoints report `[MATCH]`**.
