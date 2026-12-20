# Writes docs/API.md from the /// comments, structs and enums of the library's scripts. Run it after changing them:
#   python tools/make_api_docs.py
import os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = "source/GMTrenchBroom_gml/scripts/"
FILES = [
    (S + "GMTrenchBroom/GMTrenchBroom.gml", "Levels and entities", "Script `GMTrenchBroom`."),
    (S + "GMTrenchBroom_draw/GMTrenchBroom_draw.gml", "Drawing and light", "Script `GMTrenchBroom_draw`."),
    (S + "GMTrenchBroom_solid/GMTrenchBroom_solid.gml", "Bumping into things", "Script `GMTrenchBroom_solid`."),
    (S + "GMTrenchBroom_compact/GMTrenchBroom_compact.gml", "The compact file", "Script `GMTrenchBroom_compact`."),
    (S + "GMTrenchBroom_config/GMTrenchBroom_config.gml", "The editor's configuration", "Script `GMTrenchBroom_config`. For development only: a finished game can leave it out, unless it uses the option `fgd`."),
    ("bridges/GMTrenchBroom_to_GMJolt.gml", "Bridge to GMJolt", "`bridges/GMTrenchBroom_to_GMJolt.gml`, only for projects with both extensions."),
    ("bridges/GMTrenchBroom_to_GMRender3D.gml", "Bridge to GMRender3D", "`bridges/GMTrenchBroom_to_GMRender3D.gml`, only for projects with both extensions."),
]
cell = lambda s: s.replace("|", "\\|")
out = ["# GMTrenchBroom API", "", "Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file.", ""]
missing = []

for path, name, intro in FILES:
    lines = open(os.path.join(ROOT, path), encoding="utf-8").read().splitlines()
    out += [f"## {name}", "", intro, ""]
    doc = []
    i = 0
    while i < len(lines):
        ln = lines[i]
        if ln.startswith("///"):
            doc.append(ln[3:].strip())
        elif m := re.match(r"enum (\w+)", ln):
            out += [f"### enum {m[1]}", "", "| Member | Value | |", "|---|---|---|"]
            i += 2
            while not lines[i].startswith("}"):
                if e := re.match(r"\s+(\w+)\s*=\s*(-?\w+),?\s*(?://\s*(.*))?", lines[i]):
                    out.append(f"| {e[1]} | {e[2]} | {cell(e[3] or '')} |")
                i += 1
            out.append("")
            doc = []
        elif m := re.match(r"function (\w+)\((.*)\)( constructor)?", ln):
            if not m[1].startswith("__") and "@ignore" not in doc:
                desc, params, ret, where = [], [], "", "desc"
                for d in doc:
                    if d.startswith("@func"): continue
                    if d.startswith("@desc"): desc.append(d[5:].strip()); where = "desc"
                    elif p := re.match(r"@param \{(.+?)\} (\S+)\s*(.*)", d): params.append([p[2], p[1], p[3]]); where = "param"
                    elif r := re.match(r"@returns \{(.+?)\}\s*(.*)", d): ret = f"`{r[1]}` {r[2]}".strip(); where = "ret"
                    elif where == "desc": desc.append(d)
                    elif where == "param": params[-1][2] += " " + d
                    else: ret += " " + d
                if not desc and not ret: missing.append(m[1])
                args = re.sub(r"(?<!\w)_(\w+)", r"\1", m[2]) if not m[3] else m[2].replace("_", "", 1).replace(", _", ", ")
                out += [f"### {'struct ' if m[3] else ''}{m[1]}", "", f"`{'new ' if m[3] else ''}{m[1]}({args})`", ""]
                if desc: out += [re.sub(r"(?<![\w])_([a-z])", r"\1", " ".join(desc)), ""]
                for p in params: out.append(f"- `{p[0].replace('_', '', 1)}` ({p[1]}) {p[2]}".rstrip())
                if params: out.append("")
                if ret: out += [f"Returns {ret}", ""]
                if m[3]:
                    fields = []
                    i += 2
                    while lines[i].strip() and not lines[i].startswith("}"):
                        if f := re.match(r"    ([a-z]\w*) = (.+?);\s*(?://\s*(.*))?$", lines[i]):
                            fields.append(f"| {f[1]} | `{cell(re.sub(r'^_', '', f[2]))}` | {cell(f[3] or '')} |")
                        i += 1
                    if fields: out += ["| Field | Starts as | |", "|---|---|---|"] + fields + [""]
            doc = []
        elif ln.strip() == "" or not ln.startswith("//"):
            doc = []
        i += 1

os.makedirs(os.path.join(ROOT, "docs"), exist_ok=True)
open(os.path.join(ROOT, "docs/API.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out).rstrip() + "\n")
print("docs/API.md:", sum(l.startswith("### ") for l in out), "entries; undocumented:", missing)
