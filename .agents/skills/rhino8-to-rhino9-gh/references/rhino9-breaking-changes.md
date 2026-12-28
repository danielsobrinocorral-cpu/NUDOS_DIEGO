# Rhino 8 → Rhino 9 Grasshopper Breaking Changes & Binary Editing Reference

Documented from real component-by-component numeric diffs between **Rhino 8.38**
and **Rhino 9.2**.

---

## 1. Five Core Geometric Breaking Changes in Rhino 9

| # | Component / Pattern | Rhino 9 Failure Mode | Root Cause | 100% Native Fix |
|---|---|---|---|---|
| 1 | `Is Planar` / `Planar` (+ `Plane Origin` from planar face) | Extrusions flip direction; rectangular corner indices `0–1–2–3` rotate or mirror on ~50% of faces | Rhino 9's plane-fitting solver no longer matches Rhino 8's `Z` sign or `X` basis | Insert native `Alinear Plano (RH9)` cluster (`Deconstruct Plane → Dot Product → Flip Plane → Align Plane`) + `Plane Origin(Area.Centroid)` |
| 2 | Reference Plane Sign Assumption | Vertical offset rings collapse onto each other | Upstream `Perp Frames` / construction planes may have `Z` pointing downward (`-0.95`) while `Is Planar` in RH8 pointed upward (`+0.95`) | Measure exact RH8 `Z` vector in `rh8_baseline.json`; add `Negative` when `Z_planar = -Z_ref` |
| 3 | Global `-Unit Z` as `Vx` on Narrow Sloped Sections | 1-corner index shift on steepest nodes (picks tall side instead of narrow side) | When `atan2(width/2, height/2) < slope_angle` (e.g., `17.6° < 25°`), global `-Z` crosses past the corner bisector | Use exact member-local axis (`Deconstruct Plane.Z → List Item(Flatten, Index) → Sort List(Keys)`) with `Simplify=True` |
| 4 | `Join Curves` with `Flatten` on INPUT | Disjoint node outlines return in scrambled order; downstream lines connect wrong nodes across the structure | Rhino 9's `Curve.JoinCurves()` does not preserve input cluster order when given a flat list of disconnected loops | Remove `Mapping=1` (`Flatten`) from INPUT and set `Mapping=1` on OUTPUT so each branch joins independently in `[0..N-1]` order |
| 5 | `Join Curves` feeding `Ruled Surface` (closed loops) | ~30–40% of ruled surfaces twist into bowties, breaking downstream `Brep \| Curve` (`BCX`) and leaving `Brep Join` open | Rhino 9 chooses non-deterministic start corners/seams when joining 4-segment closed loops | Build deterministic closed `PolyLine(Closed=True)` via `End Points → Merge(Int.E, Int.S, Ext.S, Ext.E)` (or `Seam` + `Flip Curve` for curved loops) |

---

## 2. Binary `.gh` (`GH_IO`) Pitfalls to Avoid

1. **Never write `Access = 0` on inputs/outputs that omit `Access` in GH_IO** —
   Rhino 9 raises `IO generated messages` popups on load. Always clone existing
   unlocked components from the same document via `GhDocEditor.CloneTemplate`.
2. **Never clone a `Locked` component as a template** — its child `param_input` /
   `param_output` chunks carry `Locked = True`, silently disabling execution on
   unlocked clones (`CloneTemplate` prefers unlocked templates and strips
   `Locked` from all child params).
3. **Preserve template `PersistentData` defaults** (e.g., `Unit X` Factor = 1,
   `Vector 2Pt` Unitize = False, `List Item` Wrap = True, `PolyLine` Closed =
   False/True). Only clear `PersistentData` when wiring a source into that input.
4. **Update `ObjectCount` and sequential chunk indices** (`0..N-1`) on
   `DefinitionObjects` before saving, and call `PruneStaleGroupIds()` so no
   `Group` chunk references non-existent GUIDs.
5. **Embedded clusters (`ClusterDocument`)** are zlib-deflated `GH_IO` archives
   stored as `byte[]` (`TypeCode=20`). Read via `GhIO.ReadDeflatedBytes`, patch
   with a child `GhDocEditor(cDoc, mainDefObjs)`, and write back with
   `GhIO.WriteDeflatedBytes`.
6. **Multi-input variable components (`Merge`, `Entwine`)** store parameters
   under `ParameterData/InputParam` rather than `param_input`; clone an instance
   with the exact required input count (e.g. 4 inputs `D1..D4`).

---

## 3. Common Harmless Diffs (False Positives)

When diffing all components between Rhino 8 and Rhino 9, verify whether any
remaining `[DIFF]` is actually harmless:

- **`Evaluate Surface` fed a 3D world point as `uv`**: On planar surfaces,
  `Point` and `Frame` differ if Rhino 9 reparameterizes `U/V`, while `Normal`
  (constant across the plane) remains 100% identical.
- **`List Item(0)` on `Deconstruct Brep.Faces` in scratch/preview diagrams**:
  Face ordering inside a Brep can differ in Rhino 9; confirm whether it feeds
  production geometry.
- **Unconnected or empty legacy branches**: Check `errors=0` and `new_warnings=0`
  rather than chasing warnings inherited from the Rhino 8 original.
