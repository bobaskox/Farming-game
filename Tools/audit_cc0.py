#!/usr/bin/env python3
"""Fail-closed CC0 audit for published creative assets. Runtime code has separate licenses."""
import json,re,sys,hashlib
from pathlib import Path
from urllib.parse import unquote,urlsplit
from collections import Counter

ROOT=Path(__file__).resolve().parents[1]
APPROVED={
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
APPROVED_ARCHIVE_SHA256={
    "nature": "fa7974a0d342bfe63c38664ba9f8ec1a4aab8ea25f099bdc56870e33588c4d9d",
    "town": "1a7530c09f4d2fa2cdee259876f089334f8b1f27fa86a0c4f54ef86cdd8676ef",
    "food": "cdad90853682499b94c9fda2f87678b24bfd8f3264e0ed323f6b6a27fd7c6f6f",
    "jingles": "be324b6cf26e35c95c2a344569a2470512819d0246cc81328bef3499de3682e5",
    "rpg": "3ae398ad63e293f9c450bda22d5d81c3af69c74df66fc1400f33c012c0bbc231",
    "interface": "f2193d072726d6758a5f7871b2dcc54dcce0d5c35c6f0a62f92549b327c81232",
    "quaternius-farm": "9ff42b7e2445eaf259e4734c08172637db92e4b59a6145909ac56d946152c39b",
    "quiet-village": "361cf2b94da1203f6a29c5fb7759619771b762cd0090d9350381e5482aa63ae8",
    "ambient-birds": "359e4e3f9da9d75aac64cede511c7e3ef8b461f9d9f8c230f8f80e44c4b3e35f",
    "birds-wind": "28f99f536a0772d80052f03bcb22c9ed8fd7c6e4db7f2e8356efcf26a8e24f01",
    "footsteps": "987d072b7deaa65177e005ddd8185f2351be7c9a76cd7575dea560549c39b33b"
}
MATERIALS={
 "poly-haven":("Poly Haven","https://polyhaven.com/a/",{"wood_planks","wood_plank_wall","forrest_ground_01","wood_stone_pathway"}),
 "ambientcg":("ambientCG","https://ambientcg.com/view?id=",{"WoodFloor051","Wood001","Ground037","Ground051"}),
}
def require(condition,message):
    if not condition:raise ValueError(message)
def verify_identity(a):
    p=a.get("pack");ident=a.get("id","")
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
        if p["id"] in APPROVED_ARCHIVE_SHA256:
            require(p.get("sha256")==APPROVED_ARCHIVE_SHA256[p["id"]],"Unapproved archive version: "+p["id"])
        else:
            require(p["id"]=="quaternius-ultimate-animals" and p.get("rawBase")=="https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/e47a86cdc6a7c57ea8c8e515602953da2e24c50e/public/glb/animals_pack/" and len(p.get("files",[]))==12 and all(re.fullmatch(r"[a-f0-9]{40}",f["gitBlobSha"]) for f in p["files"]),"Unapproved model distribution: "+p["id"])
    all_assets=json.loads((site/"library/catalogue.json").read_text())
    ids=set();counts=Counter();section_ids=set();allowed_dirs=set()
    for section in ("models","audio","ui","vfx","materials"):
        path=site/section/"catalogue.json"
        if not path.exists():continue
        for a in json.loads(path.read_text()):
            require(verify_identity(a)==section,"Wrong section: "+a["id"])
            require(a["id"] not in section_ids,"Duplicate section record: "+a["id"])
            section_ids.add(a["id"]);allowed_dirs.add((section,a["pack"]))
            safe_file(site/section,a["src"],a["pack"])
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
            require("cc0" in text or "publicdomain/zero" in text,"Missing CC0 evidence: "+pack)
    # Local preview does not upload files; remove disallowed pack recommendations.
    for path in site.rglob("*.html"):
        if "vendor" in path.parts:continue
        html=path.read_text(errors="replace").lower()
        require("characters-fantasy-races" not in html,"Restricted pack advertised: "+str(path))
    report={"policy":"CC0-1.0-only","total":len(ids),"sections":dict(counts),"packs":sorted({p for s,p in allowed_dirs})}
    (site/"library/license-audit.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("CC0_AUDIT PASS",json.dumps(report))
if __name__=="__main__":
    audit(Path(sys.argv[1]).resolve())
