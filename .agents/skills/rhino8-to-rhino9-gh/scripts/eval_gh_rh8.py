# -*- coding: utf-8 -*-
# Headless Grasshopper Evaluator for Rhino 8 & Rhino 9 (IronPython & CPython 3 compatible)
# Reads GH_EVAL_IN (path to .gh) and GH_EVAL_OUT (path to .json) from env vars or scratch/eval_cfg.json
import os
import sys
import json
import time
import traceback
import clr
import Rhino
import Rhino.Geometry as rg

SCRATCH = os.path.dirname(os.path.abspath(__file__))
CFG_PATH = os.path.join(SCRATCH, "eval_cfg.json")

def log(msg):
    try:
        with open(os.path.join(SCRATCH, "eval_gh.log"), "a") as f:
            f.write("[%s] %s\n" % (time.strftime("%H:%M:%S"), msg))
    except Exception:
        pass

def fmt_pt(pt):
    return [round(float(pt.X), 4), round(float(pt.Y), 4), round(float(pt.Z), 4)]

def fmt_vec(v):
    return [round(float(v.X), 4), round(float(v.Y), 4), round(float(v.Z), 4)]

def safe_str(val):
    try:
        s = val if isinstance(val, type(u"")) else (val.decode("utf-8", "replace") if isinstance(val, bytes) else type(u"")(val))
        return s.encode("ascii", "replace").decode("ascii")
    except Exception:
        try:
            return repr(val)
        except Exception:
            return "?"

def summarize_param(param):
    info = {
        "name": safe_str(param.Name),
        "nick": safe_str(param.NickName),
        "branches": 0,
        "count": 0,
        "paths": [],
        "bbox": None,
        "samples": [],
        "types": {}
    }
    try:
        vd = param.VolatileData
        if vd is None:
            return info
        info["branches"] = int(vd.PathCount)
        info["count"] = int(vd.DataCount)
        paths_out = []
        bb = rg.BoundingBox.Empty
        samples = []
        types = {}
        for bi in range(vd.PathCount):
            p = vd.get_Path(bi)
            br = vd.get_Branch(bi)
            if bi < 12:
                paths_out.append([safe_str(p), int(br.Count)])
            for ii in range(br.Count):
                goo = br[ii]
                if goo is None:
                    types["Null"] = types.get("Null", 0) + 1
                    continue
                val = getattr(goo, "Value", None)
                tname = type(val).__name__ if val is not None else type(goo).__name__
                types[tname] = types.get(tname, 0) + 1
                if isinstance(val, rg.Point3d):
                    bb.Union(val)
                    if len(samples) < 16:
                        samples.append({"t": "Pt", "p": fmt_pt(val)})
                elif isinstance(val, rg.Vector3d):
                    if len(samples) < 16:
                        samples.append({"t": "Vec", "v": fmt_vec(val)})
                elif isinstance(val, rg.Plane):
                    bb.Union(val.Origin)
                    if len(samples) < 16:
                        samples.append({"t": "Pl", "o": fmt_pt(val.Origin), "x": fmt_vec(val.XAxis), "z": fmt_vec(val.ZAxis)})
                elif isinstance(val, rg.Line):
                    bb.Union(val.From)
                    bb.Union(val.To)
                    if len(samples) < 16:
                        samples.append({"t": "Ln", "a": fmt_pt(val.From), "b": fmt_pt(val.To), "L": round(float(val.Length), 4)})
                elif isinstance(val, rg.Curve):
                    cbb = val.GetBoundingBox(True)
                    if cbb.IsValid:
                        bb.Union(cbb)
                    if len(samples) < 16:
                        mid = val.PointAtNormalizedLength(0.5)
                        samples.append({
                            "t": "Crv",
                            "a": fmt_pt(val.PointAtStart),
                            "m": fmt_pt(mid),
                            "b": fmt_pt(val.PointAtEnd),
                            "L": round(float(val.GetLength()), 4),
                            "cls": bool(val.IsClosed)
                        })
                elif isinstance(val, rg.Brep):
                    bbb = val.GetBoundingBox(True)
                    if bbb.IsValid:
                        bb.Union(bbb)
                    if len(samples) < 8:
                        samples.append({"t": "Brep", "f": int(val.Faces.Count), "s": bool(val.IsSolid)})
                elif isinstance(val, rg.Mesh):
                    mbb = val.GetBoundingBox(True)
                    if mbb.IsValid:
                        bb.Union(mbb)
                    if len(samples) < 8:
                        samples.append({"t": "Mesh", "v": int(val.Vertices.Count), "f": int(val.Faces.Count), "cls": bool(val.IsClosed)})
                elif isinstance(val, (int, float, bool)):
                    if len(samples) < 12:
                        samples.append({"t": tname, "v": round(float(val), 5) if isinstance(val, float) else val})
        info["paths"] = paths_out
        info["types"] = types
        info["samples"] = samples
        if bb.IsValid:
            info["bbox"] = [
                round(float(bb.Min.X), 4), round(float(bb.Min.Y), 4), round(float(bb.Min.Z), 4),
                round(float(bb.Max.X), 4), round(float(bb.Max.Y), 4), round(float(bb.Max.Z), 4)
            ]
    except Exception as ex:
        info["err"] = str(ex)
    return info

def run():
    t0 = time.time()
    log("Starting eval_gh.py on Rhino %s" % str(Rhino.RhinoApp.ExeVersion))
    with open(CFG_PATH, "r") as f:
        cfg = json.load(f)
    gh_path = cfg["gh_path"]
    out_path = cfg["out_path"]
    log("gh_path=%s out_path=%s" % (gh_path, out_path))

    # Load Grasshopper plugin silently
    gh = Rhino.RhinoApp.GetPlugInObject("Grasshopper")
    if gh is None:
        Rhino.RhinoApp.RunScript("_-Grasshopper _Banner _Disable _Window _Hide _Enter", False)
        gh = Rhino.RhinoApp.GetPlugInObject("Grasshopper")
    if gh is None:
        raise RuntimeError("Could not load Grasshopper plugin")
    try:
        gh.DisableBanner()
        gh.HideEditor()
    except Exception:
        pass

    clr.AddReference("Grasshopper")
    import Grasshopper
    import Grasshopper.Kernel as ghk

    io = ghk.GH_DocumentIO()
    ok = io.Open(gh_path)
    if not ok or io.Document is None:
        raise RuntimeError("GH_DocumentIO.Open failed for %s" % gh_path)
    doc = io.Document
    doc.Enabled = True
    t_solve0 = time.time()
    doc.NewSolution(True, ghk.GH_SolutionMode.Silent)
    t_solve = round(time.time() - t_solve0, 3)
    log("Solved in %.3fs, objs=%d" % (t_solve, doc.ObjectCount))

    result = {
        "rhino_version": str(Rhino.RhinoApp.Version),
        "gh_path": gh_path,
        "solve_seconds": t_solve,
        "object_count": int(doc.ObjectCount),
        "errors": [],
        "warnings": [],
        "objects": {}
    }

    for obj in doc.Objects:
        try:
            if not isinstance(obj, (ghk.IGH_Component, ghk.IGH_Param)):
                continue
            if getattr(obj, "Locked", False):
                continue
            gid = safe_str(obj.InstanceGuid)
            g6 = gid[:6]
            nm = safe_str(obj.Name)
            nk = safe_str(obj.NickName)
            errs = list(obj.RuntimeMessages(ghk.GH_RuntimeMessageLevel.Error))
            warns = list(obj.RuntimeMessages(ghk.GH_RuntimeMessageLevel.Warning))
            if errs:
                result["errors"].append({"id": g6, "guid": gid, "name": nm, "nick": nk, "msgs": [safe_str(m) for m in errs]})
            if warns:
                result["warnings"].append({"id": g6, "guid": gid, "name": nm, "nick": nk, "msgs": [safe_str(m) for m in warns]})

            outs = []
            if isinstance(obj, ghk.IGH_Component):
                for op in obj.Params.Output:
                    outs.append(summarize_param(op))
            elif isinstance(obj, ghk.IGH_Param):
                outs.append(summarize_param(obj))

            result["objects"][gid] = {
                "id": g6,
                "name": nm,
                "nick": nk,
                "errs": [safe_str(m) for m in errs],
                "warns": [safe_str(m) for m in warns],
                "outs": outs
            }
        except Exception as ex:
            log("Obj error: %s" % safe_str(ex))

    with open(out_path, "w") as f:
        json.dump(result, f, ensure_ascii=True)
    log("Wrote %s (errors=%d, warnings=%d, total=%.2fs)" % (out_path, len(result["errors"]), len(result["warnings"]), time.time() - t0))

try:
    run()
except Exception as e:
    log("FATAL: %s\n%s" % (str(e), traceback.format_exc()))
finally:
    Rhino.RhinoApp.RunScript("_-Exit _No", False)
