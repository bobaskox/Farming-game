#!/usr/bin/env python3
"""Aggregate the verified catalogue data and exact game asset manifest."""
import json,sys
from pathlib import Path
from collections import Counter
site=Path(sys.argv[1]); library=site/"library";library.mkdir(exist_ok=True)
registry=json.loads(Path("AssetCatalogue/packs.json").read_text())
packs={p["id"]:p for p in registry}
manifest=json.loads(Path("GodotProject/Art/Kenney/nature/manifest.json").read_text())
used={"nature:"+m["original"]:{"path":"res://Art/Kenney/nature/"+role+"/model.glb","sha256":m["sha256"]} for role,m in manifest["models"].items()}
all_assets=[]
for section,kind in [("models","model"),("audio","audio")]:
    path=site/section/"catalogue.json"
    assets=json.loads(path.read_text())
    for item in assets:
        pack=packs[item["pack"]]
        item.update(kind=kind,author=pack["author"],license=pack["license"],source=pack.get("source",pack["url"]))
        item["used"]=used.get(item["id"])
        item["format"]=item.get("format","GLB")
        assert item["id"].startswith(pack["id"]+":")
        all_assets.append(dict(item,src="../"+section+"/"+item["src"],view="../"+section+"/"))
    path.write_text(json.dumps(assets,ensure_ascii=False),encoding="utf-8")
# UI catalogue carries source/license metadata from its independently validated archives.
ui_path=site/"ui"/"catalogue.json"
if ui_path.exists():
    for item in json.loads(ui_path.read_text()):
        assert item["license"]=="CC0" and item["kind"] in {"image","font"}
        item.update(used=None,category="Czcionki" if item["kind"]=="font" else "Interfejs i ikony",format=Path(item["src"]).suffix[1:].upper())
        all_assets.append(dict(item,src="../ui/"+item["src"],view="../ui/"))
vfx_path=site/"vfx"/"catalogue.json"
if vfx_path.exists():
    for item in json.loads(vfx_path.read_text()):
        assert item["license"]=="CC0" and item["kind"]=="vfx"
        item.update(used=None,category="Efekty wizualne",format="PNG")
        all_assets.append(dict(item,src="../vfx/"+item["src"],view="../vfx/"))
material_path=site/"materials"/"catalogue.json"
if material_path.exists():
    for item in json.loads(material_path.read_text()):
        assert item["license"]=="CC0" and item["kind"]=="material"
        item.update(used=None,format="PBR 1K")
        all_assets.append(dict(item,src="../materials/"+item["src"],view="../materials/"))
assert len({a["id"] for a in all_assets})==len(all_assets)
assert {a["id"] for a in all_assets if a["used"]}==set(used)
(library/"catalogue.json").write_text(json.dumps(all_assets,ensure_ascii=False),encoding="utf-8")
print("LIBRARY_TOTAL",len(all_assets),"USED",len(used),"PACKS",dict(Counter(a["pack"] for a in all_assets)))
