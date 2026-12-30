// Converts GTA V resource files (.ytd .yft .ydd .ydr) to and from XML, with the CodeWalker.Core library.
// Usage: kj-gta <library folder> <input> <type: ytd|yft|ydd|ydr|...xml> <target: xml|dds|ytd|yft|ydd|ydr> <output folder> <base name>
// The library is loaded from the folder given, so nothing of it is part of this program.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Text;
using System.Xml;
using CodeWalker.GameFiles;
using CodeWalker.Utils;

class Fail : Exception { public Fail(string m) : base(m) { } }

static class Program
{
    static int Main(string[] a)
    {
        Console.OutputEncoding = new UTF8Encoding(false);
        System.Threading.Thread.CurrentThread.CurrentCulture = System.Globalization.CultureInfo.InvariantCulture;
        var lib = a[0];
        AppDomain.CurrentDomain.AssemblyResolve += (s, e) =>
        {
            var f = Path.Combine(lib, new AssemblyName(e.Name).Name + ".dll");
            return File.Exists(f) ? Assembly.LoadFrom(f) : null;
        };
        try { Work.Run(a[1], a[2], a[3], a[4], a[5]); return 0; }
        catch (Fail e) { Console.Error.WriteLine("KJ: " + e.Message); return 2; }
        catch (Exception e) { Console.Error.WriteLine(e); return 1; }
    }
}

static class Work
{
    [MethodImpl(MethodImplOptions.NoInlining)]
    public static void Run(string input, string type, string target, string outDir, string name)
    {
        // readable shader names in the XML (Blender's Sollumz needs them)
        using (var r = new StreamReader(typeof(Work).Assembly.GetManifestResourceStream("shaders.txt")))
            for (string l; (l = r.ReadLine()) != null;) if (l != "") { JenkIndex.Ensure(l); JenkIndex.Ensure(l + ".sps"); }
        JenkIndex.Ensure(name.ToLowerInvariant());

        object file = type.EndsWith("xml") ? FromXml(input) : FromBinary(input, type);
        Check(file);
        foreach (var t in Textures(file)) if (t.Name != null && (Safe(t.Name) != t.Name || t.Name.Trim('.', ' ') == "")) t.Name = "texture_" + t.NameHash.ToString("x8"); // names become file names
        var kind = Kind(file);
        Directory.CreateDirectory(outDir);

        if (target == "dds" || (target == "ytd" && kind != "ytd"))
        {
            var tex = Textures(file);
            if (tex.Count == 0) throw new Fail("This model has no textures inside. They are in its separate .ytd file.");
            if (target == "dds") foreach (var t in tex) File.WriteAllBytes(Path.Combine(outDir, Safe(t.Name) + ".dds"), DDSIO.GetDDSFile(t));
            else { var td = new TextureDictionary(); td.BuildFromTextureList(tex); Write(new YtdFile { TextureDict = td }, outDir, name); }
            return;
        }
        if (target == "xml")
        {
            var tex = Path.Combine(outDir, name);
            Directory.CreateDirectory(tex);
            File.WriteAllText(Path.Combine(outDir, name + "." + kind + ".xml"), ToXml(file, tex), new UTF8Encoding(false));
            if (!Directory.EnumerateFileSystemEntries(tex).Any()) Directory.Delete(tex);
            return;
        }
        if (target != kind) file = Convert(file, target, name, outDir);
        Write(file, outDir, name);
    }

    static object FromBinary(string input, string type)
    {
        var d = File.ReadAllBytes(input);
        var magic = d.Length < 16 ? "" : Encoding.ASCII.GetString(d, 0, 4);
        if (magic == "FXAP") throw new Fail("This file is locked by FiveM asset escrow. Only its creator can convert it.");
        if (magic != "RSC7") throw new Fail("This is not a complete GTA V file. Export it again with OpenIV or CodeWalker.");
        var ver = BitConverter.ToInt32(d, 4);
        var expected = new Dictionary<string, int[]> { { "ytd", new[] { 13, 5 } }, { "ydr", new[] { 165, 159 } }, { "ydd", new[] { 165, 159 } }, { "yft", new[] { 162, 171 } } }[type];
        if (ver == expected[1]) throw new Fail("This file is from GTA V Enhanced. Only Legacy (and FiveM) files are supported.");
        if (ver != expected[0]) throw new Fail("The content does not match the ." + type + " extension.");
        switch (type)
        {
            case "ytd": { var f = new YtdFile(); f.Load(d); return f; }
            case "ydr": { var f = new YdrFile(); f.Load(d); return f; }
            case "ydd": { var f = new YddFile(); f.Load(d); return f; }
            default: { var f = new YftFile(); f.Load(d); return f; }
        }
    }

    static object FromXml(string input)
    {
        var doc = new XmlDocument { XmlResolver = null };
        try { doc.Load(input); } catch (XmlException e) { throw new Fail("Invalid XML file: " + e.Message); }
        // textures are .dds files in a folder next to the XML, named like it
        var b = Path.GetFileNameWithoutExtension(input);
        if (Path.GetExtension(b).Length == 4) b = Path.GetFileNameWithoutExtension(b);
        var folder = Path.Combine(Path.GetDirectoryName(Path.GetFullPath(input)), b);
        var missing = doc.SelectNodes("//FileName[../Format]").Cast<XmlNode>().Select(n => n.InnerText.Trim()).Where(n => n != "" && !File.Exists(Path.Combine(folder, n))).Distinct().ToList();
        if (missing.Count > 0) throw new Fail("Texture files are missing: " + string.Join(", ", missing.Take(3)) + (missing.Count > 3 ? " and " + (missing.Count - 3) + " more" : "") + ". Put them in a folder named \"" + b + "\" next to the XML file.");
        switch (doc.DocumentElement.Name)
        {
            case "TextureDictionary": return XmlYtd.GetYtd(doc, folder);
            case "Drawable": return XmlYdr.GetYdr(doc, folder);
            case "DrawableDictionary": return XmlYdd.GetYdd(doc, folder);
            case "Fragment": return XmlYft.GetYft(doc, folder);
            default: throw new Fail("This XML does not describe a .ytd, .yft, .ydd or .ydr file.");
        }
    }

    static string Kind(object f) { return f is YtdFile ? "ytd" : f is YdrFile ? "ydr" : f is YddFile ? "ydd" : "yft"; }

    static void Check(object f)
    {
        var ok = f is YtdFile ? ((YtdFile)f).TextureDict != null : f is YdrFile ? ((YdrFile)f).Drawable != null : f is YddFile ? ((YddFile)f).DrawableDict != null : ((YftFile)f).Fragment != null;
        if (!ok) throw new Fail("The file is empty or damaged.");
    }

    static string ToXml(object f, string tex)
    {
        return f is YtdFile ? YtdXml.GetXml((YtdFile)f, tex) : f is YdrFile ? YdrXml.GetXml((YdrFile)f, tex) : f is YddFile ? YddXml.GetXml((YddFile)f, tex) : YftXml.GetXml((YftFile)f, tex);
    }

    static void Write(object f, string dir, string name)
    {
        var d = f is YtdFile ? ((YtdFile)f).Save() : f is YdrFile ? ((YdrFile)f).Save() : f is YddFile ? ((YddFile)f).Save() : ((YftFile)f).Save();
        File.WriteAllBytes(Path.Combine(dir, name + "." + Kind(f)), d);
    }

    static IEnumerable<DrawableBase> Drawables(object f)
    {
        if (f is YdrFile) return new DrawableBase[] { ((YdrFile)f).Drawable };
        if (f is YddFile) return (((YddFile)f).DrawableDict.Drawables?.data_items ?? new Drawable[0]).Cast<DrawableBase>();
        if (f is YftFile) { var g = ((YftFile)f).Fragment; return new DrawableBase[] { g.Drawable, g.DrawableCloth }.Concat(g.DrawableArray?.data_items ?? new FragDrawable[0]).Where(d => d != null); }
        return new DrawableBase[0];
    }

    static List<Texture> Textures(object f)
    {
        var sets = f is YtdFile ? new[] { ((YtdFile)f).TextureDict } : Drawables(f).Select(d => d.ShaderGroup?.TextureDictionary);
        return sets.Where(s => s != null).SelectMany(s => s.Textures?.data_items ?? new Texture[0]).Where(t => t != null).GroupBy(t => t.NameHash).Select(g => g.First()).ToList();
    }

    // model to model: goes through the same XML that the files export to
    static object Convert(object f, string target, string name, string outDir)
    {
        if (f is YtdFile) throw new Fail("A texture file holds no model, so it cannot become a ." + target + ".");
        if (target == "yft") throw new Fail("A .yft also needs physics and parts, which this file does not have.");
        var tex = Path.Combine(outDir, "~tex");
        Directory.CreateDirectory(tex);
        try
        {
            var list = Drawables(f).ToList();
            if (list.Count == 0) throw new Fail("There is no model in this file.");
            if (target == "ydr" && list.Count > 1 && !(f is YftFile)) throw new Fail("This .ydd holds " + list.Count + " models, a .ydr can hold only one.");
            if (f is YftFile) list = list.Take(1).ToList();
            var sb = new StringBuilder("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" + (target == "ydd" ? "<DrawableDictionary>\n" : ""));
            foreach (var d in list)
            {
                var n = d is Drawable ? ((Drawable)d).Name : null;
                n = string.IsNullOrEmpty(n) || f is YftFile ? name : n;
                if (n.EndsWith(".#dr")) n = n.Substring(0, n.Length - 4);
                var x = new StringBuilder();
                d.WriteXml(x, 1, tex);
                var doc = new XmlDocument();
                doc.LoadXml("<r>" + x + "</r>");
                foreach (var tag in new[] { "Name", "Matrix", "Matrices" }) { var c = doc.DocumentElement.SelectSingleNode(tag); if (c != null) doc.DocumentElement.RemoveChild(c); }
                var el = target == "ydd" ? "Item" : "Drawable";
                sb.Append("<" + el + ">\n<Name>" + System.Security.SecurityElement.Escape(target == "ydr" ? n + ".#dr" : n) + "</Name>\n" + doc.DocumentElement.InnerXml + "\n</" + el + ">\n");
            }
            if (target == "ydd") sb.Append("</DrawableDictionary>");
            if (target == "ydd") return XmlYdd.GetYdd(sb.ToString(), tex);
            return XmlYdr.GetYdr(sb.ToString(), tex);
        }
        finally { Directory.Delete(tex, true); }
    }

    static string Safe(string n) { foreach (var c in Path.GetInvalidFileNameChars()) n = (n ?? "texture").Replace(c, '_'); return n; }
}
