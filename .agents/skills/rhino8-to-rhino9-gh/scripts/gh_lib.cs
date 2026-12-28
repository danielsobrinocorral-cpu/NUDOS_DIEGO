using System;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Text;

public class GhItem {
    public string Name;
    public int Index;
    public int TypeCode;
    public object Value; // Exact raw typed value for lossless round-trip!

    public GhItem Clone() {
        var c = new GhItem { Name = Name, Index = Index, TypeCode = TypeCode };
        if (Value is byte[]) { var b = (byte[])Value; var nb = new byte[b.Length]; Array.Copy(b, nb, b.Length); c.Value = nb; }
        else if (Value is double[]) { var a = (double[])Value; var na = new double[a.Length]; Array.Copy(a, na, a.Length); c.Value = na; }
        else if (Value is float[]) { var a = (float[])Value; var na = new float[a.Length]; Array.Copy(a, na, a.Length); c.Value = na; }
        else if (Value is int[]) { var a = (int[])Value; var na = new int[a.Length]; Array.Copy(a, na, a.Length); c.Value = na; }
        else c.Value = Value;
        return c;
    }
}

public class GhChunk {
    public string Name;
    public int Index;
    public List<GhItem> Items = new List<GhItem>();
    public List<GhChunk> Chunks = new List<GhChunk>();

    public GhItem GetItem(string name) {
        foreach (var it in Items) if (it.Name == name) return it;
        return null;
    }
    public List<GhItem> GetItems(string name) {
        var r = new List<GhItem>();
        foreach (var it in Items) if (it.Name == name) r.Add(it);
        return r;
    }
    public GhChunk GetChunk(string name) {
        foreach (var ch in Chunks) if (ch.Name == name) return ch;
        return null;
    }
    public List<GhChunk> GetChunks(string name) {
        var r = new List<GhChunk>();
        foreach (var ch in Chunks) if (ch.Name == name) r.Add(ch);
        return r;
    }
    public void SetItem(string name, int typeCode, object value, int index = -1) {
        foreach (var it in Items) {
            if (it.Name == name && it.Index == index) {
                it.TypeCode = typeCode;
                it.Value = value;
                return;
            }
        }
        Items.Add(new GhItem { Name = name, Index = index, TypeCode = typeCode, Value = value });
    }
    public void RemoveItems(string name) {
        Items.RemoveAll(it => it.Name == name);
    }
    public GhChunk Clone() {
        var c = new GhChunk { Name = Name, Index = Index };
        foreach (var it in Items) c.Items.Add(it.Clone());
        foreach (var ch in Chunks) c.Chunks.Add(ch.Clone());
        return c;
    }
}

public static class GhIO {
    public static GhChunk ReadFile(string path) {
        using (var fs = File.OpenRead(path))
        using (var ds = new DeflateStream(fs, CompressionMode.Decompress))
        using (var ms = new MemoryStream()) {
            ds.CopyTo(ms);
            return ReadBytes(ms.ToArray());
        }
    }

    public static GhChunk ReadDeflatedBytes(byte[] deflated) {
        using (var msIn = new MemoryStream(deflated))
        using (var ds = new DeflateStream(msIn, CompressionMode.Decompress))
        using (var msOut = new MemoryStream()) {
            ds.CopyTo(msOut);
            return ReadBytes(msOut.ToArray());
        }
    }

    public static GhChunk ReadBytes(byte[] raw) {
        using (var ms = new MemoryStream(raw))
        using (var br = new BinaryReader(ms, Encoding.UTF8)) {
            return ReadChunk(br);
        }
    }

    public static byte[] WriteBytes(GhChunk root) {
        using (var ms = new MemoryStream()) {
            using (var bw = new BinaryWriter(ms, Encoding.UTF8, true)) {
                WriteChunk(bw, root);
            }
            return ms.ToArray();
        }
    }

    public static byte[] WriteDeflatedBytes(GhChunk root) {
        byte[] raw = WriteBytes(root);
        using (var ms = new MemoryStream()) {
            using (var ds = new DeflateStream(ms, CompressionLevel.Optimal, true)) {
                ds.Write(raw, 0, raw.Length);
            }
            return ms.ToArray();
        }
    }

    public static void WriteFile(string path, GhChunk root) {
        byte[] deflated = WriteDeflatedBytes(root);
        File.WriteAllBytes(path, deflated);
    }

    private static GhChunk ReadChunk(BinaryReader br) {
        var c = new GhChunk();
        c.Name = br.ReadString();
        c.Index = br.ReadInt32();
        int ic = br.ReadInt32();
        int cc = br.ReadInt32();
        for (int i = 0; i < ic; i++) c.Items.Add(ReadItem(br));
        for (int i = 0; i < cc; i++) c.Chunks.Add(ReadChunk(br));
        return c;
    }

    private static void WriteChunk(BinaryWriter bw, GhChunk c) {
        bw.Write(c.Name);
        bw.Write(c.Index);
        bw.Write(c.Items.Count);
        bw.Write(c.Chunks.Count);
        foreach (var it in c.Items) WriteItem(bw, it);
        foreach (var ch in c.Chunks) WriteChunk(bw, ch);
    }

    private static GhItem ReadItem(BinaryReader br) {
        var it = new GhItem();
        it.Name = br.ReadString();
        it.Index = br.ReadInt32();
        it.TypeCode = br.ReadInt32();
        switch (it.TypeCode) {
            case 0: it.Value = null; break;
            case 1: it.Value = br.ReadBoolean(); break;
            case 2: it.Value = br.ReadByte(); break;
            case 3: it.Value = br.ReadInt32(); break;
            case 4: it.Value = br.ReadInt64(); break;
            case 5: it.Value = br.ReadSingle(); break;
            case 6: it.Value = br.ReadDouble(); break;
            case 7: it.Value = br.ReadDecimal(); break;
            case 8: it.Value = br.ReadInt64(); break; // DateTime binary int64 exact!
            case 9: it.Value = br.ReadBytes(16); break; // Guid exact 16 bytes!
            case 10: it.Value = br.ReadString(); break;
            case 20: { int l = br.ReadInt32(); it.Value = br.ReadBytes(l); break; }
            case 21: { int l = br.ReadInt32(); var a = new double[l]; for (int i=0;i<l;i++) a[i]=br.ReadDouble(); it.Value = a; break; }
            case 30: it.Value = new int[] { br.ReadInt32(), br.ReadInt32() }; break;
            case 31: it.Value = new float[] { br.ReadSingle(), br.ReadSingle() }; break;
            case 32: it.Value = new int[] { br.ReadInt32(), br.ReadInt32() }; break;
            case 33: it.Value = new float[] { br.ReadSingle(), br.ReadSingle() }; break;
            case 34: it.Value = new int[] { br.ReadInt32(), br.ReadInt32(), br.ReadInt32(), br.ReadInt32() }; break;
            case 35: it.Value = new float[] { br.ReadSingle(), br.ReadSingle(), br.ReadSingle(), br.ReadSingle() }; break;
            case 36: it.Value = br.ReadInt32(); break;
            case 37: { int l = br.ReadInt32(); it.Value = br.ReadBytes(l); break; }
            case 50: it.Value = new double[] { br.ReadDouble(), br.ReadDouble() }; break;
            case 51: it.Value = new double[] { br.ReadDouble(), br.ReadDouble(), br.ReadDouble() }; break;
            case 52: it.Value = new double[] { br.ReadDouble(), br.ReadDouble(), br.ReadDouble(), br.ReadDouble() }; break;
            case 60: it.Value = new double[] { br.ReadDouble(), br.ReadDouble() }; break;
            case 61: it.Value = new double[] { br.ReadDouble(), br.ReadDouble(), br.ReadDouble(), br.ReadDouble() }; break;
            case 70: { var a = new double[6]; for (int i=0;i<6;i++) a[i]=br.ReadDouble(); it.Value = a; break; }
            case 71: { var a = new double[6]; for (int i=0;i<6;i++) a[i]=br.ReadDouble(); it.Value = a; break; }
            case 72: { var a = new double[9]; for (int i=0;i<9;i++) a[i]=br.ReadDouble(); it.Value = a; break; }
            case 80: it.Value = new int[] { br.ReadInt32(), br.ReadInt32(), br.ReadInt32() }; break;
            default: throw new Exception("Unknown TypeCode " + it.TypeCode + " for item " + it.Name);
        }
        return it;
    }

    private static void WriteItem(BinaryWriter bw, GhItem it) {
        bw.Write(it.Name);
        bw.Write(it.Index);
        bw.Write(it.TypeCode);
        switch (it.TypeCode) {
            case 0: break;
            case 1: bw.Write((bool)it.Value); break;
            case 2: bw.Write((byte)it.Value); break;
            case 3: bw.Write((int)it.Value); break;
            case 4: bw.Write((long)it.Value); break;
            case 5: bw.Write((float)it.Value); break;
            case 6: bw.Write((double)it.Value); break;
            case 7: bw.Write((decimal)it.Value); break;
            case 8: bw.Write((long)it.Value); break;
            case 9: bw.Write((byte[])it.Value); break;
            case 10: bw.Write((string)it.Value); break;
            case 20: { var b = (byte[])it.Value; bw.Write(b.Length); bw.Write(b); break; }
            case 21: { var a = (double[])it.Value; bw.Write(a.Length); foreach (var d in a) bw.Write(d); break; }
            case 30: case 32: case 34: case 80: { foreach (var v in (int[])it.Value) bw.Write(v); break; }
            case 31: case 33: case 35: { foreach (var v in (float[])it.Value) bw.Write(v); break; }
            case 36: bw.Write((int)it.Value); break;
            case 37: { var b = (byte[])it.Value; bw.Write(b.Length); bw.Write(b); break; }
            case 50: case 51: case 52: case 60: case 61: case 70: case 71: case 72: { foreach (var d in (double[])it.Value) bw.Write(d); break; }
            default: throw new Exception("Unknown TypeCode " + it.TypeCode);
        }
    }

    public static Guid GetGuid(GhItem it) {
        if (it == null || !(it.Value is byte[])) return Guid.Empty;
        return new Guid((byte[])it.Value);
    }
    public static byte[] GuidBytes(Guid g) { return g.ToByteArray(); }
    public static byte[] GuidBytes(string s) { return Guid.Parse(s).ToByteArray(); }
}
