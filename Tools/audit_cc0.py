#!/usr/bin/env python3
"""Fail-closed CC0 audit for published creative assets. Runtime code has separate licenses."""
import json,re,sys,hashlib
from pathlib import Path
from urllib.parse import unquote,urlsplit
from collections import Counter

ROOT=Path(__file__).resolve().parents[1]
APPROVED={
 "grab3d-cozy-animals":("Grab3D","https://grab3d.com/kits/cozy-animals/","models"),
 "nature":("Kenney","https://kenney.nl/assets/nature-kit","models"),
 "town":("Kenney","https://kenney.nl/assets/fantasy-town-kit","models"),
 "food":("Kenney","https://kenney.nl/assets/food-kit","models"),
 "quaternius-farm":("Quaternius","https://opengameart.org/content/lowpoly-animated-farm-animal-pack","models"),
 "quaternius-ultimate-animals":("Quaternius","https://quaternius.com/packs/ultimateanimatedanimals.html","models"),
 "jingles":("Kenney","https://opengameart.org/content/85-short-music-jingles","audio"),
 "rpg":("Kenney","https://opengameart.org/content/50-rpg-sound-effects","audio"),
 "interface":("Kenney","https://opengameart.org/content/interface-sounds","audio"),
 "quiet-village":("Holizna","https://opengameart.org/content/quiet-village-collection","audio"),
 "ambient-birds":("isaiah658","https://opengameart.org/content/ambient-bird-sounds","audio"),
 "birds-wind":("Spring Spring; isaiah658, syncopika, pauliuw","https://opengameart.org/content/birds-and-wind-ambient-birds-wind-and-synth","audio"),
 "footsteps":("TinyWorlds","https://opengameart.org/node/5701","audio"),
}
for p in ("fantasy-ui-borders","ui-pack","ui-pack-rpg-expansion","ui-pack-adventure","game-icons","game-icons-expansion","mobile-controls","kenney-fonts"):
    APPROVED[p]=("Kenney","https://kenney.nl/assets/"+p,"ui")
for p in ("particle-pack","smoke-particles","light-masks"):
    APPROVED[p]=("Kenney","https://kenney.nl/assets/"+p,"vfx")
MATERIALS={
 "poly-haven":("Poly Haven","https://polyhaven.com/a/",{"wood_planks","wood_plank_wall","forrest_ground_01","wood_stone_pathway"}),
 "ambientcg":("ambientCG","https://ambientcg.com/view?id=",{"WoodFloor051","Wood001","Ground037","Ground051"}),
}
def require(condition,message):
    if not condition:raise ValueError(message)
def verify_identity(a):
    p=a.get("pack");ident=a.get("id","")
    if p=="greenhill-originals":
        require(a.get("firstParty") is True and a.get("license")=="Original — Greenhill Farm" and a.get("author")=="Greenhill Farm" and a.get("source")=="https://github.com/bobaskox/Farming-game/blob/main/GodotProject/FarmWorld3D.gd" and ident in {"greenhill-originals:"+s+".glb" for s in ("ania","pig-pink","pig-beige","pig-grey","pig-spotted","hen-cream","hen-brown","rooster","chick","cow","bull","ewe","ram")},"Unapproved first-party model: "+str(ident))
        return "models"
    require(a.get("license")=="CC0","Non-CC0 resource: "+str(ident))
    require(isinstance(ident,str) and ident.startswith(str(p)+":"),"Invalid ID")
    if p in MATERIALS:
        author,base,ids=MATERIALS[p];slug=ident.split(":",1)[1]
        require(slug in ids and a.get("source")==base+slug and a.get("author")==author,"Unapproved material: "+ident)
        return "materials"
    require(p in APPROVED,"Pack not approved: "+str(p))
    author,source,section=APPROVED[p]
    require(a.get("author")==author and a.get("source")==source,"Wrong provenance: "+ident)
    return section
def safe_file(base,src,pack):
    u=urlsplit(src);require(not (u.scheme or u.netloc or u.query or u.fragment),"Remote asset: "+src)
    rel=Path(unquote(u.path));require(not rel.is_absolute() and ".." not in rel.parts,"Unsafe path: "+src)
    require(rel.parts[:2]==("assets",pack),"Asset outside approved pack: "+src)
    path=(base/rel).resolve();require(path.is_relative_to(base.resolve()) and path.is_file(),"Missing asset: "+src)
    return path
def audit(site):
    registry=json.loads((ROOT/"AssetCatalogue/packs.json").read_text())
    for p in registry:
        verify_identity(dict(p,pack=p["id"],id=p["id"]+":registry"))
        require(p.get("sha256") and re.fullmatch(r"[a-f0-9]{64}",p["sha256"]) or p.get("files") and all(re.fullmatch(r"[a-f0-9]{40}",f["gitBlobSha"]) for f in p["files"]),"Unpinned archive: "+p["id"])
    all_assets=json.loads((site/"library/catalogue.json").read_text())
    ids=set();counts=Counter();section_ids=set();allowed_dirs=set()
    for section in ("models","audio","ui","vfx","materials"):
        path=site/section/"catalogue.json"
        if not path.exists():continue
        for a in json.loads(path.read_text()):
            require(verify_identity(a)==section,"Wrong section: "+a["id"])
            require(a["id"] not in section_ids,"Duplicate section record: "+a["id"])
            section_ids.add(a["id"]);allowed_dirs.add((section,a["pack"]))
            asset_file=safe_file(site/section,a["src"],a["pack"])
            if a["pack"] in {"greenhill-originals","grab3d-cozy-animals"}:
                require(hashlib.sha256(asset_file.read_bytes()).hexdigest()==a["sha256"],"Model checksum mismatch")
                if a["pack"]=="grab3d-cozy-animals":
                    proof=asset_file.with_name(asset_file.stem+"-LICENSE.txt")
                    require(proof.is_file() and ("cc0" in proof.read_text(errors="replace").lower() or "publicdomain/zero" in proof.read_text(errors="replace").lower()),"Missing per-model CC0 proof")
            if section=="materials":
                require(set(a["maps"])=={"color","normal","roughness"},"Incomplete maps")
                for src in a["maps"].values():safe_file(site/section,src,a["pack"])
    for a in all_assets:
        section=verify_identity(a);ident=a["id"]
        require(ident not in ids,"Duplicate library record: "+ident);ids.add(ident);counts[section]+=1
        require(a.get("view")=="../"+section+"/" and a["src"].startswith("../"+section+"/"),"Wrong library link: "+ident)
        safe_file(site/section,a["src"][len("../"+section+"/"):],a["pack"])
    require(ids==section_ids,"Central and section catalogues disagree")
    for section in ("models","audio","ui","vfx","materials"):
        base=site/section/"assets"
        if base.exists():
            for child in base.iterdir():
                require(child.is_dir() and (section,child.name) in allowed_dirs,"Unapproved published directory: "+str(child))
    for section,pack in allowed_dirs:
        if section!="materials":
            license_file=site/section/"assets"/pack/"LICENSE.txt"
            require(license_file.is_file(),"Missing license evidence: "+pack)
            text=license_file.read_text(errors="replace").lower()
            if pack=="greenhill-originals":
                require("first-party" in text,"Missing original model evidence")
            else:
                require("cc0" in text or "publicdomain/zero" in text,"Missing CC0 evidence: "+pack)
    # Local preview does not upload files; remove disallowed pack recommendations.
    for path in site.rglob("*.html"):
        if "vendor" in path.parts:continue
        html=path.read_text(errors="replace").lower()
        require("characters-fantasy-races" not in html,"Restricted pack advertised: "+str(path))
    report={"policy":"CC0-1.0 for third-party assets; separate first-party originals","total":len(ids),"sections":dict(counts),"packs":sorted({p for s,p in allowed_dirs})}
    (site/"library/license-audit.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("CC0_AUDIT PASS",json.dumps(report))
if __name__=="__main__":
    audit(Path(sys.argv[1]).resolve())
