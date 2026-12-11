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
        if item["pack"] in {"greenhill-originals","grab3d-cozy-animals"}:
            assert kind=="model"
            item["kind"]=kind
            item["used"]=item.get("used") if item.get("firstParty") else None
        else:
            pack=packs[item["pack"]]
            item.update(kind=kind,author=pack["author"],license=pack["license"],source=pack.get("source",pack["url"]))
            item["used"]=used.get(item["id"])
        item["format"]=item.get("format","GLB")
        assert item["id"].startswith(item["pack"]+":")
        all_assets.append(dict(item,src="../"+section+"/"+item["src"],view="../"+section+"/"))
    path.write_text(json.dumps(assets,ensure_ascii=False),encoding="utf-8")
assert len({a["id"] for a in all_assets})==len(all_assets)
assert {a["id"] for a in all_assets if a["used"] and not a.get("firstParty")}==set(used)
(library/"catalogue.json").write_text(json.dumps(all_assets,ensure_ascii=False),encoding="utf-8")
print("LIBRARY_TOTAL",len(all_assets),"USED",len(used),"PACKS",dict(Counter(a["pack"] for a in all_assets)))
