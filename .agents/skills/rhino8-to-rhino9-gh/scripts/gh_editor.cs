using System;
using System.IO;
using System.Collections.Generic;
using System.Text;

public class GhDocEditor {
    public GhChunk Root;
    public GhChunk DefObjects;
    public Dictionary<string, GhChunk> TemplatesByName = new Dictionary<string, GhChunk>();
    public Dictionary<string, GhChunk> TemplatesByGuid = new Dictionary<string, GhChunk>();
    public Dictionary<Guid, GhChunk> ObjectsById = new Dictionary<Guid, GhChunk>();
    public Dictionary<Guid, GhChunk> ParamsById = new Dictionary<Guid, GhChunk>();
    public Dictionary<Guid, Guid> ParamToOwner = new Dictionary<Guid, Guid>();

    public GhDocEditor(GhChunk root, GhChunk templateSourceDefObjs = null) {
        Root = root;
        var def = root.GetChunk("Definition");
        DefObjects = (def != null) ? def.GetChunk("DefinitionObjects") : root.GetChunk("DefinitionObjects");
        IndexTemplates(templateSourceDefObjs ?? DefObjects);
        Reindex();
    }

    private void IndexTemplates(GhChunk srcObjs) {
        // Pass 1: ALWAYS prefer UNLOCKED components as templates so child params & defaults are active/clean!
        foreach (var o in srcObjs.Chunks) {
            var c = o.GetChunk("Container");
            bool isLocked = (c != null && c.GetItem("Locked") != null && (bool)c.GetItem("Locked").Value);
            if (isLocked) continue;
            string nm = o.GetItem("Name") != null ? o.GetItem("Name").Value.ToString() : "";
            string gd = GhIO.GetGuid(o.GetItem("GUID")).ToString();
            if (!string.IsNullOrEmpty(nm) && !TemplatesByName.ContainsKey(nm)) TemplatesByName[nm] = o;
            if (!TemplatesByGuid.ContainsKey(gd)) TemplatesByGuid[gd] = o;
        }
        // Pass 2: Fall back to locked objects only for component types that have no unlocked instance
        foreach (var o in srcObjs.Chunks) {
            string nm = o.GetItem("Name") != null ? o.GetItem("Name").Value.ToString() : "";
            string gd = GhIO.GetGuid(o.GetItem("GUID")).ToString();
            if (!string.IsNullOrEmpty(nm) && !TemplatesByName.ContainsKey(nm)) TemplatesByName[nm] = o;
            if (!TemplatesByGuid.ContainsKey(gd)) TemplatesByGuid[gd] = o;
        }
    }

    public void Reindex() {
        ObjectsById.Clear();
        ParamsById.Clear();
        ParamToOwner.Clear();
        foreach (var o in DefObjects.Chunks) {
            var c = o.GetChunk("Container");
            if (c == null) continue;
            Guid iid = GhIO.GetGuid(c.GetItem("InstanceGuid"));
            if (iid == Guid.Empty) continue;
            ObjectsById[iid] = o;
            ParamsById[iid] = c;
            ParamToOwner[iid] = iid;
            foreach (var p in GetAllParams(c)) {
                Guid pg = GhIO.GetGuid(p.GetItem("InstanceGuid"));
                if (pg != Guid.Empty) {
                    ParamsById[pg] = p;
                    ParamToOwner[pg] = iid;
                }
            }
        }
    }

    public static List<GhChunk> GetAllParams(GhChunk container) {
        var list = new List<GhChunk>();
        foreach (var sub in container.Chunks) {
            if (sub.Name == "param_input" || sub.Name == "param_output") list.Add(sub);
            else if (sub.Name == "ParameterData") {
                foreach (var ps in sub.Chunks) {
                    if (ps.Name == "InputParam" || ps.Name == "OutputParam" || ps.Name == "param_input" || ps.Name == "param_output")
                        list.Add(ps);
                }
            }
        }
        return list;
    }

    public static List<GhChunk> GetInputs(GhChunk container) {
        var list = new List<GhChunk>();
        foreach (var sub in container.Chunks) {
            if (sub.Name == "param_input") list.Add(sub);
            else if (sub.Name == "ParameterData") {
                foreach (var ps in sub.Chunks) if (ps.Name == "InputParam" || ps.Name == "param_input") list.Add(ps);
            }
        }
        return list;
    }

    public static List<GhChunk> GetOutputs(GhChunk container) {
        var list = new List<GhChunk>();
        foreach (var sub in container.Chunks) {
            if (sub.Name == "param_output") list.Add(sub);
            else if (sub.Name == "ParameterData") {
                foreach (var ps in sub.Chunks) if (ps.Name == "OutputParam" || ps.Name == "param_output") list.Add(ps);
            }
        }
        return list;
    }

    public Guid FindIdByPrefix(string prefix) {
        foreach (var kv in ObjectsById) {
            if (kv.Key.ToString().StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return kv.Key;
        }
        return Guid.Empty;
    }

    public GhChunk CloneTemplate(string nameOrGuid, float x, float y, string nickName = null, bool hidden = true) {
        GhChunk tmpl = null;
        if (TemplatesByGuid.ContainsKey(nameOrGuid)) tmpl = TemplatesByGuid[nameOrGuid];
        else if (TemplatesByName.ContainsKey(nameOrGuid)) tmpl = TemplatesByName[nameOrGuid];
        else throw new Exception("Template not found: " + nameOrGuid);

        var clone = tmpl.Clone();
        clone.Index = DefObjects.Chunks.Count;
        var c = clone.GetChunk("Container");
        Guid newId = Guid.NewGuid();
        c.SetItem("InstanceGuid", 9, GhIO.GuidBytes(newId));
        if (nickName != null) c.SetItem("NickName", 10, nickName);
        if (hidden) c.SetItem("Hidden", 1, true);
        else c.RemoveItems("Hidden");
        c.RemoveItems("Locked");

        // Clear standalone sources and persistent data on cloned nodes unless kept intentionally
        c.RemoveItems("Source");
        if (c.GetItem("SourceCount") != null) c.SetItem("SourceCount", 3, 0);

        // Assign fresh GUIDs to all input/output params, UNLOCK every param, and clear their sources
        // IMPORTANT: Preserve template PersistentData defaults (e.g., Unit X Factor=1, Vector 2Pt Unitize=False, List Item Wrap=True, Weld Mesh Angle=pi)!
        // PersistentData is only cleared on inputs that actually get wired via AddWire().
        foreach (var p in GetAllParams(c)) {
            p.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            p.RemoveItems("Locked");
            p.RemoveItems("Source");
            p.SetItem("SourceCount", 3, 0);
            p.RemoveItems("Mapping");
            p.RemoveItems("ReverseData");
            p.RemoveItems("SimplifyData");
            p.RemoveItems("UseDegrees");
        }

        SetPosition(clone, x, y);
        DefObjects.Chunks.Add(clone);
        DefObjects.SetItem("ObjectCount", 3, DefObjects.Chunks.Count);
        Reindex();
        return clone;
    }

    public static void SetPosition(GhChunk obj, float x, float y) {
        var c = obj.GetChunk("Container");
        var at = c.GetChunk("Attributes");
        if (at == null) {
            at = new GhChunk { Name = "Attributes", Index = -1 };
            c.Chunks.Add(at);
        }
        float w = 80f, h = 40f;
        var bItem = at.GetItem("Bounds");
        if (bItem != null && bItem.Value is float[] && ((float[])bItem.Value).Length == 4) {
            var old = (float[])bItem.Value;
            w = old[2]; h = old[3];
        }
        at.SetItem("Pivot", 31, new float[] { x, y });
        at.SetItem("Bounds", 35, new float[] { x - w/2f, y - h/2f, w, h });
    }

    public static float[] GetPosition(GhChunk obj) {
        var c = obj.GetChunk("Container");
        var at = c != null ? c.GetChunk("Attributes") : null;
        if (at != null) {
            if (at.GetItem("Pivot") != null && at.GetItem("Pivot").Value is float[]) {
                var pv = (float[])at.GetItem("Pivot").Value;
                if (pv.Length >= 2 && (pv[0] != 0f || pv[1] != 0f)) return pv;
            }
            if (at.GetItem("Bounds") != null && at.GetItem("Bounds").Value is float[]) {
                var bd = (float[])at.GetItem("Bounds").Value;
                if (bd.Length >= 4) return new float[] { bd[0] + bd[2] / 2f, bd[1] + bd[3] / 2f };
            }
        }
        return new float[] { 0f, 0f };
    }

    public static Guid GetObjId(GhChunk obj) {
        return GhIO.GetGuid(obj.GetChunk("Container").GetItem("InstanceGuid"));
    }

    public static Guid GetInputId(GhChunk obj, int index) {
        var ins = GetInputs(obj.GetChunk("Container"));
        if (index < 0 || index >= ins.Count) throw new Exception("Input index out of range on " + obj.GetItem("Name").Value);
        return GhIO.GetGuid(ins[index].GetItem("InstanceGuid"));
    }

    public static Guid GetOutputId(GhChunk obj, int index) {
        var outs = GetOutputs(obj.GetChunk("Container"));
        if (index < 0 || index >= outs.Count) throw new Exception("Output index out of range on " + obj.GetItem("Name").Value);
        return GhIO.GetGuid(outs[index].GetItem("InstanceGuid"));
    }

    public void AddWire(Guid sourceParamId, Guid targetInputId) {
        if (!ParamsById.ContainsKey(targetInputId)) throw new Exception("Target param not found: " + targetInputId);
        var tgt = ParamsById[targetInputId];
        // Clear any template PersistentData on wired inputs so live wire drives the value cleanly
        tgt.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
        var existing = tgt.GetItems("Source");
        foreach (var ex in existing) {
            if (GhIO.GetGuid(ex) == sourceParamId) return; // already wired
        }
        int nextIdx = existing.Count;
        tgt.Items.Add(new GhItem { Name = "Source", Index = nextIdx, TypeCode = 9, Value = GhIO.GuidBytes(sourceParamId) });
        tgt.SetItem("SourceCount", 3, nextIdx + 1);
    }

    public void ClearWires(Guid targetInputId) {
        var tgt = ParamsById[targetInputId];
        tgt.RemoveItems("Source");
        tgt.SetItem("SourceCount", 3, 0);
    }

    public void SetParamMapping(Guid paramId, int mapping) {
        if (!ParamsById.ContainsKey(paramId)) throw new Exception("Param not found: " + paramId);
        ParamsById[paramId].SetItem("Mapping", 3, mapping); // 1=Flatten, 2=Graft
    }

    public int PruneStaleGroupIds() {
        int removed = 0;
        foreach (var o in DefObjects.Chunks) {
            if (o.GetItem("Name") == null || o.GetItem("Name").Value.ToString() != "Group") continue;
            var c = o.GetChunk("Container");
            if (c == null) continue;
            var kept = new List<Guid>();
            foreach (var it in c.GetItems("ID")) {
                Guid g = GhIO.GetGuid(it);
                if (ObjectsById.ContainsKey(g)) kept.Add(g);
                else removed++;
            }
            c.RemoveItems("ID");
            for (int i = 0; i < kept.Count; i++) {
                c.Items.Add(new GhItem { Name = "ID", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(kept[i]) });
            }
            c.SetItem("ID_Count", 3, kept.Count);
        }
        return removed;
    }

    // Rewires EVERY consumer of oldSourceId to read from newSourceId instead (excluding excludeOwnerId)
    public int RewireConsumers(Guid oldSourceId, Guid newSourceId, Guid excludeOwnerId) {
        int count = 0;
        foreach (var o in DefObjects.Chunks) {
            var c = o.GetChunk("Container");
            if (c == null) continue;
            Guid ownerId = GhIO.GetGuid(c.GetItem("InstanceGuid"));
            if (ownerId == excludeOwnerId) continue;

            // Check standalone sources
            foreach (var it in c.GetItems("Source")) {
                if (GhIO.GetGuid(it) == oldSourceId) {
                    it.Value = GhIO.GuidBytes(newSourceId);
                    count++;
                }
            }
            // Check input params
            foreach (var inp in GetInputs(c)) {
                foreach (var it in inp.GetItems("Source")) {
                    if (GhIO.GetGuid(it) == oldSourceId) {
                        it.Value = GhIO.GuidBytes(newSourceId);
                        count++;
                    }
                }
            }
        }
        return count;
    }

    public GhChunk AddSlider(float x, float y, string nick, double val, double min, double max, int digits = 1) {
        var obj = CloneTemplate("Number Slider", x, y, nick, false);
        var c = obj.GetChunk("Container");
        var sl = c.GetChunk("Slider");
        sl.SetItem("Value", 6, val);
        sl.SetItem("Min", 6, min);
        sl.SetItem("Max", 6, max);
        sl.SetItem("Digits", 3, digits);
        sl.SetItem("Interval", 3, 0);
        // Set comfortable width for Spanish slider names
        var at = c.GetChunk("Attributes");
        at.SetItem("Bounds", 35, new float[] { x, y, 280f, 20f });
        at.SetItem("Pivot", 31, new float[] { x, y });
        return obj;
    }

    public GhChunk AddToggle(float x, float y, string nick, bool val) {
        var obj = CloneTemplate("Boolean Toggle", x, y, nick, false);
        var c = obj.GetChunk("Container");
        c.SetItem("ToggleValue", 1, val);
        var at = c.GetChunk("Attributes");
        at.SetItem("Bounds", 35, new float[] { x, y, 220f, 22f });
        at.SetItem("Pivot", 31, new float[] { x, y });
        return obj;
    }

    public GhChunk AddPanel(float x, float y, string nick, string text, float w = 110f, float h = 28f) {
        var obj = CloneTemplate("Panel", x, y, nick, false);
        var c = obj.GetChunk("Container");
        c.SetItem("UserText", 10, text);
        c.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
        var at = c.GetChunk("Attributes");
        at.SetItem("Bounds", 35, new float[] { x, y, w, h });
        at.SetItem("Pivot", 31, new float[] { x, y });
        return obj;
    }

    public GhChunk AddExpression(float x, float y, string expr, string[] varNames, string nick = "Expression") {
        var obj = CloneTemplate("Expression", x, y, nick, true);
        var c = obj.GetChunk("Container");
        c.SetItem("Expression", 10, expr);
        var pd = c.GetChunk("ParameterData");
        // Keep one InputParam template and one OutputParam template
        GhChunk inpTmpl = null, outTmpl = null;
        foreach (var ch in pd.Chunks) {
            if (ch.Name == "InputParam" && inpTmpl == null) inpTmpl = ch.Clone();
            if (ch.Name == "OutputParam" && outTmpl == null) outTmpl = ch.Clone();
        }
        pd.Chunks.Clear();
        pd.RemoveItems("InputId");
        pd.SetItem("InputCount", 3, varNames.Length);
        Guid paramTypeId = Guid.Parse("ba80fd98-91a1-4958-b6a7-a94e40e52bdb");
        for (int i = 0; i < varNames.Length; i++) {
            pd.Items.Add(new GhItem { Name = "InputId", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(paramTypeId) });
            var ip = inpTmpl.Clone();
            ip.Index = i;
            ip.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            ip.SetItem("Name", 10, varNames[i]);
            ip.SetItem("NickName", 10, varNames[i]);
            ip.SetItem("Description", 10, "'" + varNames[i] + "' variable");
            ip.RemoveItems("Locked");
            ip.RemoveItems("Source");
            ip.SetItem("SourceCount", 3, 0);
            ip.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            pd.Chunks.Add(ip);
        }
        outTmpl.Index = 0;
        outTmpl.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
        outTmpl.RemoveItems("Locked");
        outTmpl.RemoveItems("Source");
        outTmpl.SetItem("SourceCount", 3, 0);
        pd.Chunks.Add(outTmpl);
        Reindex();
        return obj;
    }

    public GhChunk AddMerge(float x, float y, int inputCount, string nick = "Merge") {
        var obj = CloneTemplate("Merge", x, y, nick, true);
        var c = obj.GetChunk("Container");
        var pd = c.GetChunk("ParameterData");
        GhChunk inpTmpl = null, outTmpl = null;
        foreach (var ch in pd.Chunks) {
            if (ch.Name == "InputParam" && inpTmpl == null) inpTmpl = ch.Clone();
            if (ch.Name == "OutputParam" && outTmpl == null) outTmpl = ch.Clone();
        }
        pd.Chunks.Clear();
        pd.RemoveItems("InputId");
        pd.SetItem("InputCount", 3, inputCount);
        Guid genTypeId = Guid.Parse("8ec86459-bf01-4409-baee-174d0d2b13d0");
        for (int i = 0; i < inputCount; i++) {
            pd.Items.Add(new GhItem { Name = "InputId", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(genTypeId) });
            var ip = inpTmpl.Clone();
            ip.Index = i;
            ip.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            ip.SetItem("Name", 10, "Data " + (i + 1));
            ip.SetItem("NickName", 10, "D" + (i + 1));
            ip.RemoveItems("Source");
            ip.SetItem("SourceCount", 3, 0);
            ip.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            pd.Chunks.Add(ip);
        }
        outTmpl.Index = 0;
        outTmpl.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
        outTmpl.RemoveItems("Source");
        outTmpl.SetItem("SourceCount", 3, 0);
        pd.Chunks.Add(outTmpl);
        Reindex();
        return obj;
    }

    public GhChunk AddStreamFilter2(float x, float y, string nick = "Filtro R2/R3") {
        var obj = CloneTemplate("Stream Filter", x, y, nick, true);
        var c = obj.GetChunk("Container");
        var pd = c.GetChunk("ParameterData");
        GhChunk gateTmpl = null, sTmpl = null, outTmpl = null;
        foreach (var ch in pd.Chunks) {
            if (ch.Name == "InputParam" && ch.Index == 0) gateTmpl = ch.Clone();
            else if (ch.Name == "InputParam" && sTmpl == null) sTmpl = ch.Clone();
            else if (ch.Name == "OutputParam" && outTmpl == null) outTmpl = ch.Clone();
        }
        pd.Chunks.Clear();
        pd.RemoveItems("InputId");
        pd.SetItem("InputCount", 3, 3);
        pd.Items.Add(new GhItem { Name = "InputId", Index = 0, TypeCode = 9, Value = GhIO.GuidBytes("2e3ab970-8545-46bb-836c-1c11e5610bce") });
        pd.Items.Add(new GhItem { Name = "InputId", Index = 1, TypeCode = 9, Value = GhIO.GuidBytes("8ec86459-bf01-4409-baee-174d0d2b13d0") });
        pd.Items.Add(new GhItem { Name = "InputId", Index = 2, TypeCode = 9, Value = GhIO.GuidBytes("8ec86459-bf01-4409-baee-174d0d2b13d0") });

        gateTmpl.Index = 0;
        gateTmpl.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
        gateTmpl.RemoveItems("Source"); gateTmpl.SetItem("SourceCount", 3, 0);
        gateTmpl.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
        pd.Chunks.Add(gateTmpl);

        for (int i = 0; i < 2; i++) {
            var sp = sTmpl.Clone();
            sp.Index = i + 1;
            sp.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            sp.SetItem("Name", 10, "Stream " + i);
            sp.SetItem("NickName", 10, i.ToString());
            sp.RemoveItems("Source"); sp.SetItem("SourceCount", 3, 0);
            sp.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            pd.Chunks.Add(sp);
        }
        outTmpl.Index = 0;
        outTmpl.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
        outTmpl.RemoveItems("Source"); outTmpl.SetItem("SourceCount", 3, 0);
        pd.Chunks.Add(outTmpl);
        Reindex();
        return obj;
    }

    public GhChunk AddGroup(string nick, int argbColor, List<Guid> memberIds) {
        var obj = CloneTemplate("c552a431-af5b-46a9-a8a4-0fcbc27ef596", 0, 0, nick, false);
        var c = obj.GetChunk("Container");
        c.RemoveItems("ID");
        c.SetItem("Colour", 36, argbColor);
        c.SetItem("Border", 3, 1);
        int idx = 0;
        var uniq = new HashSet<Guid>();
        foreach (var id in memberIds) {
            if (id != Guid.Empty && uniq.Add(id)) {
                c.Items.Add(new GhItem { Name = "ID", Index = idx++, TypeCode = 9, Value = GhIO.GuidBytes(id) });
            }
        }
        c.SetItem("ID_Count", 3, idx);
        return obj;
    }

    public GhChunk AddScribble(float x, float y, string text, float fontSize = 36f) {
        var obj = CloneTemplate("Scribble", x, y, "Scribble", false);
        var c = obj.GetChunk("Container");
        c.SetItem("Text", 10, text);
        c.SetItem("Size", 5, fontSize);
        c.SetItem("Bold", 1, true);
        float w = Math.Max(300f, text.Length * fontSize * 0.55f);
        float h = fontSize * 1.4f;
        c.SetItem("Ca", 31, new float[] { x, y });
        c.SetItem("Cb", 31, new float[] { x + w, y });
        c.SetItem("Cc", 31, new float[] { x + w, y + h });
        c.SetItem("Cd", 31, new float[] { x, y + h });
        var at = c.GetChunk("Attributes");
        at.SetItem("Pivot", 31, new float[] { x, y });
        at.SetItem("Bounds", 35, new float[] { x - 5f, y - 5f, w + 10f, h + 10f });
        return obj;
    }

    // Build a 100% native GH Cluster "Alinear Plano Determinista (RH9)" using verified templates!
    public GhChunk AddAlignPlaneCluster(float x, float y, GhChunk templateClusterDoc, GhChunk mainDefObjs) {
        // Build internal ClusterDocument cloned from an existing valid ClusterDocument header
        var cDoc = templateClusterDoc.Clone();
        var cObjs = cDoc.GetChunk("DefinitionObjects");
        // Extract Cluster Input & Cluster Output templates from inside templateClusterDoc
        GhChunk clInTmpl = null, clOutTmpl = null;
        foreach (var o in cObjs.Chunks) {
            string gd = GhIO.GetGuid(o.GetItem("GUID")).ToString();
            if (gd == "448de216-3a12-43cf-a135-e3bfafc87744" && clInTmpl == null) clInTmpl = o.Clone();
            if (gd == "a4b285fe-2e13-4204-b65c-189aa6704da5" && clOutTmpl == null) clOutTmpl = o.Clone();
        }
        cObjs.Chunks.Clear();
        cObjs.SetItem("ObjectCount", 3, 0);

        var subEd = new GhDocEditor(cDoc, mainDefObjs);

        // Helper to add Cluster Input / Output inside cDoc
        Func<string, string, float, float, GhChunk> mkIn = (nm, nk, px, py) => {
            var o = clInTmpl.Clone(); o.Index = cObjs.Chunks.Count;
            o.SetItem("Name", 10, nm);
            var cc = o.GetChunk("Container");
            cc.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            cc.SetItem("Name", 10, nm); cc.SetItem("NickName", 10, nk);
            cc.SetItem("CustomName", 10, nm); cc.SetItem("CustomNickName", 10, nk);
            cc.RemoveItems("Source"); if (cc.GetItem("SourceCount") != null) cc.SetItem("SourceCount", 3, 0);
            cc.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            SetPosition(o, px, py);
            cObjs.Chunks.Add(o); cObjs.SetItem("ObjectCount", 3, cObjs.Chunks.Count);
            subEd.Reindex();
            return o;
        };
        Func<string, string, float, float, GhChunk> mkOut = (nm, nk, px, py) => {
            var o = clOutTmpl.Clone(); o.Index = cObjs.Chunks.Count;
            o.SetItem("Name", 10, nm);
            var cc = o.GetChunk("Container");
            cc.SetItem("InstanceGuid", 9, GhIO.GuidBytes(Guid.NewGuid()));
            cc.SetItem("Name", 10, nm); cc.SetItem("NickName", 10, nk);
            cc.SetItem("CustomName", 10, nm); cc.SetItem("CustomNickName", 10, nk);
            cc.RemoveItems("Source"); if (cc.GetItem("SourceCount") != null) cc.SetItem("SourceCount", 3, 0);
            cc.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            SetPosition(o, px, py);
            cObjs.Chunks.Add(o); cObjs.SetItem("ObjectCount", 3, cObjs.Chunks.Count);
            subEd.Reindex();
            return o;
        };

        // Inputs: P (raw Plane), Vz (reference normal), Vx (reference X guide)
        var inP  = mkIn("Plano entrada", "P", 0, 100);
        var inVz = mkIn("Vector Z ref", "Vz", 0, 220);
        var inVx = mkIn("Vector X ref", "Vx", 0, 340);

        // 1. Deconstruct Plane (P) -> O(0), X(1), Y(2), Z(3)
        var deP = subEd.CloneTemplate("Deconstruct Plane", 180, 100, "DePlane");
        subEd.AddWire(GetObjId(inP), GetInputId(deP, 0));

        // 2. Angle(Z, Vz) -> angZ (0..pi)
        var angZ = subEd.CloneTemplate("Angle", 360, 160, "AngZ");
        subEd.AddWire(GetOutputId(deP, 3), GetInputId(angZ, 0));
        subEd.AddWire(GetObjId(inVz), GetInputId(angZ, 1));

        // 3. Expression("If(a > 1.57079632679, -1, 1)", a = angZ) -> signZ (-1 or +1 PER ITEM!)
        var signExpr = subEd.AddExpression(540, 160, "If(a > 1.57079632679, -1, 1)", new string[] { "a" }, "Signo Z");
        subEd.AddWire(GetOutputId(angZ, 0), GetInputId(signExpr, 0));

        // 4. Amplitude: Z_fixed = Amplitude(Z, signZ) (guaranteed Vector output!)
        var mulZ = subEd.CloneTemplate("Amplitude", 720, 140, "Z*Signo");
        subEd.AddWire(GetOutputId(deP, 3), GetInputId(mulZ, 0));
        subEd.AddWire(GetOutputId(signExpr, 0), GetInputId(mulZ, 1));

        // 5. Plane Normal(O, Z_fixed) -> P_z (guaranteed right-handed plane with Z aligned to Vz!)
        var plNorm = subEd.CloneTemplate("Plane Normal", 900, 120, "PlNorm");
        subEd.AddWire(GetOutputId(deP, 0), GetInputId(plNorm, 0));
        subEd.AddWire(GetOutputId(mulZ, 0), GetInputId(plNorm, 1));

        // 6. Parallel-guide safety check: isPar = If(Abs(Sin(Angle(Z_fixed, Vx))) < 0.01, 1, 0)
        var angPar = subEd.CloneTemplate("Angle", 900, 300, "AngPar");
        subEd.AddWire(GetOutputId(mulZ, 0), GetInputId(angPar, 0));
        subEd.AddWire(GetObjId(inVx), GetInputId(angPar, 1));

        var exprPar = subEd.AddExpression(1080, 300, "If(Abs(Sin(a)) < 0.01, 1, 0)", new string[] { "a" }, "EsParalelo");
        subEd.AddWire(GetOutputId(angPar, 0), GetInputId(exprPar, 0));

        var exprNotPar = subEd.AddExpression(1080, 380, "1 - p", new string[] { "p" }, "1-p");
        subEd.AddWire(GetOutputId(exprPar, 0), GetInputId(exprNotPar, 0));

        var ux = subEd.CloneTemplate("Unit X", 1080, 460, "UnitX");

        var mulVx = subEd.CloneTemplate("Amplitude", 1260, 340, "Vx*(1-p)");
        subEd.AddWire(GetObjId(inVx), GetInputId(mulVx, 0));
        subEd.AddWire(GetOutputId(exprNotPar, 0), GetInputId(mulVx, 1));

        var mulUx = subEd.CloneTemplate("Amplitude", 1260, 440, "Ux*p");
        subEd.AddWire(GetOutputId(ux, 0), GetInputId(mulUx, 0));
        subEd.AddWire(GetOutputId(exprPar, 0), GetInputId(mulUx, 1));

        var vxSafe = subEd.CloneTemplate("Addition", 1440, 380, "VxSeguro");
        subEd.AddWire(GetOutputId(mulVx, 0), GetInputId(vxSafe, 0));
        subEd.AddWire(GetOutputId(mulUx, 0), GetInputId(vxSafe, 1));

        // 7. Exact orthonormal frame via Move + Project onto P_z + Rotate 3D(+pi/2 around Z_fixed) + Plane 3Pt!
        //    ZERO Angle(A,B,P) ambiguity! X = exact projection of Vx_safe onto face, Y = Z_fixed x X, Z = Z_fixed!
        var mvX = subEd.CloneTemplate("Move", 1600, 220, "Pt_Vx");
        subEd.AddWire(GetOutputId(deP, 0),    GetInputId(mvX, 0));
        subEd.AddWire(GetOutputId(vxSafe, 0), GetInputId(mvX, 1));

        var projX = subEd.CloneTemplate("Project", 1760, 220, "Pt_X_EnPlano");
        subEd.AddWire(GetOutputId(mvX, 0),    GetInputId(projX, 0));
        subEd.AddWire(GetOutputId(plNorm, 0), GetInputId(projX, 1));

        var pnlPi2 = subEd.AddPanel(1760, 340, "pi/2", "1.5707963267948966", 125, 24);
        var rotY = subEd.CloneTemplate("Rotate 3D", 1940, 260, "Pt_Y_CCW90");
        subEd.AddWire(GetOutputId(projX, 0),  GetInputId(rotY, 0));
        subEd.AddWire(GetObjId(pnlPi2),       GetInputId(rotY, 1));
        subEd.AddWire(GetOutputId(deP, 0),    GetInputId(rotY, 2));
        subEd.AddWire(GetOutputId(mulZ, 0),   GetInputId(rotY, 3));

        var plFinal = subEd.CloneTemplate("Plane 3Pt", 2120, 180, "PlanoExacto");
        subEd.AddWire(GetOutputId(deP, 0),   GetInputId(plFinal, 0));
        subEd.AddWire(GetOutputId(projX, 0), GetInputId(plFinal, 1));
        subEd.AddWire(GetOutputId(rotY, 0),  GetInputId(plFinal, 2));

        // Output: P
        var outP = mkOut("Plano alineado", "P", 2290, 180);
        subEd.AddWire(GetOutputId(plFinal, 0), GetObjId(outP));

        // Wrap cDoc into an external Cluster object cloned from "Cull first and last"
        var clObj = CloneTemplate("Cull first and last", x, y, "Alinear Plano (RH9)", true);
        clObj.SetItem("Name", 10, "Alinear Plano (RH9)");
        var clC = clObj.GetChunk("Container");
        clC.SetItem("Name", 10, "Alinear Plano (RH9)");
        clC.SetItem("NickName", 10, "Alinear Plano (RH9)");
        clC.SetItem("Description", 10, "Alinea Z y X de un plano de forma determinista (compatible Rhino 8 y Rhino 9)");
        clC.RemoveItems("IconOverride");
        clC.SetItem("ClusterDocument", 20, GhIO.WriteDeflatedBytes(cDoc));

        // Rebuild ParameterData & ParamMap for 3 inputs (P, Vz, Vx) + 1 output (P)
        var pd = clC.GetChunk("ParameterData");
        GhChunk inpTmpl = null, outTmpl = null;
        foreach (var ch in pd.Chunks) {
            if (ch.Name == "InputParam" && inpTmpl == null) inpTmpl = ch.Clone();
            if (ch.Name == "OutputParam" && outTmpl == null) outTmpl = ch.Clone();
        }
        pd.Chunks.Clear();
        pd.RemoveItems("InputId"); pd.RemoveItems("OutputId");
        pd.SetItem("InputCount", 3, 3);
        pd.SetItem("OutputCount", 3, 1);
        Guid genId = Guid.Parse("8ec86459-bf01-4409-baee-174d0d2b13d0");
        for (int i = 0; i < 3; i++) pd.Items.Add(new GhItem { Name = "InputId", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(genId) });
        pd.Items.Add(new GhItem { Name = "OutputId", Index = 0, TypeCode = 9, Value = GhIO.GuidBytes(genId) });

        Guid extInP = Guid.NewGuid(), extInVz = Guid.NewGuid(), extInVx = Guid.NewGuid(), extOutP = Guid.NewGuid();
        string[] inNames = { "Plano entrada", "Vector Z ref", "Vector X ref" };
        string[] inNicks = { "P", "Vz", "Vx" };
        Guid[] extInIds = { extInP, extInVz, extInVx };
        Guid[] intInIds = { GetObjId(inP), GetObjId(inVz), GetObjId(inVx) };

        for (int i = 0; i < 3; i++) {
            var ip = inpTmpl.Clone();
            ip.Index = i;
            // IMPORTANT: In GH_IO, Item access omits the Access item completely (Access=0 triggers IO error!)
            ip.RemoveItems("Access");
            ip.SetItem("InstanceGuid", 9, GhIO.GuidBytes(extInIds[i]));
            ip.SetItem("Name", 10, inNames[i]);
            ip.SetItem("NickName", 10, inNicks[i]);
            ip.SetItem("Description", 10, inNames[i]);
            ip.RemoveItems("Source"); ip.SetItem("SourceCount", 3, 0);
            ip.Chunks.RemoveAll(ch => ch.Name == "PersistentData");
            pd.Chunks.Add(ip);
        }
        var op = outTmpl.Clone();
        op.Index = 0;
        op.RemoveItems("Access");
        op.SetItem("InstanceGuid", 9, GhIO.GuidBytes(extOutP));
        op.SetItem("Name", 10, "Plano alineado");
        op.SetItem("NickName", 10, "P");
        op.SetItem("Description", 10, "Plano con ejes Z y X deterministas");
        op.RemoveItems("Source"); op.SetItem("SourceCount", 3, 0);
        pd.Chunks.Add(op);

        // Rebuild ParamMap
        var pm = clC.GetChunk("ParamMap");
        pm.Items.Clear();
        pm.SetItem("Count", 3, 4);
        Guid[] keys = { extOutP, extInP, extInVz, extInVx };
        Guid[] vals = { GetObjId(outP), intInIds[0], intInIds[1], intInIds[2] };
        for (int i = 0; i < 4; i++) {
            pm.Items.Add(new GhItem { Name = "Key", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(keys[i]) });
            pm.Items.Add(new GhItem { Name = "Value", Index = i, TypeCode = 9, Value = GhIO.GuidBytes(vals[i]) });
        }

        Reindex();
        return clObj;
    }
}
