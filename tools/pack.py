"""Builds the three mods from source/ into mods/ and checks their texts."""
import pathlib, shutil, json, re
ROOT = pathlib.Path(__file__).parent.parent
OUT = ROOT / "mods"
if OUT.exists(): shutil.rmtree(OUT)

def build(mod, prefix):
    src, out = ROOT / "source" / mod, OUT / mod
    base = out / "42"
    shutil.copytree(src / "lua", base / "media/lua"); shutil.copy(src / "mod.info", base / "mod.info")
    if (src / "scripts").exists(): shutil.copytree(src / "scripts", base / "media/scripts")
    if (src / "sandbox-options.txt").exists(): shutil.copy(src / "sandbox-options.txt", base / "media")
    for f in re.findall(r"^(?:poster|icon)=(\S+)", (src / "mod.info").read_text("utf8"), re.M): shutil.copy(src / "pictures" / f, base)      # made by make_pictures.py
    (out / "common").mkdir(); (out / "common/readme.txt").write_text("Files for all game versions go here. This mod has none.\n")
    used = set(re.findall(prefix, "".join(p.read_text("utf8") for p in (src / "lua").rglob("*.lua"))))
    if not (src / "text").exists():
        assert not used, (mod, "texts belong in the main mod", used)
        return {}
    t = {l: json.loads((src / "text" / f"{l}.json").read_text("utf8")) for l in ("EN", "FR")}
    assert set(t["EN"]) == set(t["FR"]), mod
    for f in t["EN"]: assert set(t["EN"][f]) == set(t["FR"][f]), (mod, f)
    assert set(t["EN"]["IG_UI"]) == used, (mod, used ^ set(t["EN"]["IG_UI"]))
    for l in t:
        d = base / "media/lua/shared/Translate" / l; d.mkdir(parents=True)
        for f in t[l]: (d / f"{f}.json").write_text(json.dumps(t[l][f], ensure_ascii=False, indent=4), "utf8")
    return t["EN"]

main = build("KnoxInsects", r"IGUI_(?:KI|IF)_\w+")
s = (ROOT / "source/KnoxInsects/scripts/InsectFeedback.txt").read_text("utf8")
assert set(main["ItemName"]) == {"InsectFeedback." + i for i in re.findall(r"^\s*item (\w+)\s*$", s, re.M)}
assert set(main["Recipes"]) == set(re.findall(r"craftRecipe (\w+)", s))
opts = re.findall(r"translation = (\w+)", (ROOT / "source/KnoxInsects/sandbox-options.txt").read_text("utf8"))
assert set(main["Sandbox"]) == {"Sandbox_KnoxInsects"} | {f"Sandbox_{o}{e}" for o in opts for e in ("", "_tooltip")}
build("InsectFeedback", r"IGUI_\w+")
build("KnoxInsectsCleanup", r"IGUI_KIC_\w+")
print("packed")
