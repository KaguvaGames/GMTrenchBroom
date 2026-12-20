"""A COPY of the demo with GMJolt, GMRender3D and the scripts of bridges/, so that the self-test covers the bridges too.
    python tools/with_bridges.py <folder that holds the repos GMJolt and GMRender3D> <new folder>"""
import pathlib, re, shutil, sys
root, out = map(pathlib.Path, sys.argv[1:3])
me = pathlib.Path(__file__).resolve().parent.parent
shutil.rmtree(out, ignore_errors=True)
shutil.copytree(me / "source/GMTrenchBroom_gml", out, ignore=shutil.ignore_patterns("output"))
entry = lambda kind, name: '    {"id":{"name":"%s","path":"%s/%s/%s.yy",},},\n' % (name, kind, name, name)
new = ""
for ext in ("GMJolt", "GMRender3D"):
    proj = root / ext / "source" / (ext + "_gml")
    for kind in ("extensions", "scripts", "shaders"):
        for d in sorted((proj / kind).iterdir()):
            if not d.is_dir() or d.name.startswith("scr_") or (out / kind / d.name).exists():
                continue
            shutil.copytree(d, out / kind / d.name, ignore=shutil.ignore_patterns("source", "AndroidSource", "iOSSourceFromMac"))
            new += entry(kind, d.name)
script = (out / "scripts/scr_demo/scr_demo.yy").read_text(encoding="utf8")
for gml in sorted((me / "bridges").glob("*.gml")):
    d = out / "scripts" / gml.stem
    d.mkdir()
    shutil.copy(gml, d)
    (d / (gml.stem + ".yy")).write_text(script.replace("scr_demo", gml.stem), encoding="utf8", newline="\n")
    new += entry("scripts", gml.stem)
for yy in [*out.glob("extensions/*/*.yy"), *out.glob("scripts/*/*.yy"), *out.glob("shaders/*/*.yy")]:
    t = yy.read_text(encoding="utf8")
    yy.write_text(re.sub(r'"parent":\s*\{[^}]*\}', '"parent":{"name":"GMTrenchBroom","path":"folders/GMTrenchBroom.yy",}', t), encoding="utf8", newline="\n")
yyp = out / "GMTrenchBroom.yyp"
t = yyp.read_text(encoding="utf8")
at = t.index('"resources":[') + len('"resources":[\n')
yyp.write_text(t[:at] + new + t[at:], encoding="utf8", newline="\n")
test = out / "objects/obj_demo_test/Create_0.gml"
test.write_text(test.read_text(encoding="utf8").replace('["large", t_large]', '["GMJolt", t_bridge_jolt], ["GMRender3D", t_bridge_render3d]'), encoding="utf8", newline="\n")
print("ready:", out)
