"""Copies source/ into the mod folder InsectFeedback and checks the texts."""
import pathlib, shutil, json, re
ROOT = pathlib.Path(__file__).parent.parent; SRC, OUT = ROOT / "source", ROOT / "InsectFeedback"
if OUT.exists(): shutil.rmtree(OUT)
base = OUT / "42"
shutil.copytree(SRC / "lua", base / "media/lua"); shutil.copytree(SRC / "scripts", base / "media/scripts"); shutil.copy(SRC / "mod.info", base / "mod.info")
t = {l: json.loads((SRC / "text" / f"{l}.json").read_text("utf8")) for l in ("EN", "FR")}
for l in t:
    d = base / "media/lua/shared/Translate" / l; d.mkdir(parents=True)
    for f in t[l]: (d / f"{f}.json").write_text(json.dumps(t[l][f], ensure_ascii=False, indent=4), "utf8")
used = set(re.findall(r"IGUI_IF_\w+", "".join(p.read_text("utf8") for p in (SRC / "lua").rglob("*.lua"))))
for f in t["EN"]: assert set(t["EN"][f]) == set(t["FR"][f]), f
assert set(t["EN"]["IG_UI"]) == used, used ^ set(t["EN"]["IG_UI"])
s = (SRC / "scripts/InsectFeedback.txt").read_text("utf8")
assert set(t["EN"]["ItemName"]) == {"InsectFeedback." + i for i in re.findall(r"^\s*item (\w+)\s*$", s, re.M)}
assert set(t["EN"]["Recipes"]) == set(re.findall(r"craftRecipe (\w+)", s))
(OUT / "common").mkdir(); (OUT / "common/readme.txt").write_text("Files for all game versions go here. This mod has none.\n")
print("packed")
