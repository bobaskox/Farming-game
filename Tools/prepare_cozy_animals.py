#!/usr/bin/env python3
"""Add actual first-party Godot exports and a CC0 Grab3D kit to model catalogue."""
import hashlib,json,struct,sys,urllib.request,urllib.parse
from pathlib import Path
out=Path(sys.argv[1]).resolve(); catalogue=json.loads((out/"catalogue.json").read_text())
originals={
 "ania":"Ania — różowa kokarda","pig-pink":"Świnia — różowa","pig-beige":"Świnia — beżowa","pig-grey":"Świnia — szara","pig-spotted":"Świnia — łaciata",
 "hen-cream":"Kura — jasna","hen-brown":"Kura — brązowa","rooster":"Kogut","chick":"Kurczak","cow":"Krowa","bull":"Byk","ewe":"Owca","ram":"Baran",
}
original_dir=out/"assets/greenhill-originals"
def inspect(data):
    assert len(data)>=20
    magic,version,length,n,typ=struct.unpack_from("<4sIIII",data)
    assert magic==b"glTF" and version==2 and length==len(data) and typ==0x4e4f534a
    info=json.loads(data[20:20+n].decode().rstrip("\x00 "))
    assert info.get("meshes") and info.get("nodes")
    for item in info.get("images",[])+info.get("buffers",[]):
        assert not item.get("uri") or item["uri"].startswith("data:"),"External GLB dependency"
    return info
def record(pack,slug,name,path,source,author,license,category,extra=None):
    data=path.read_bytes();info=inspect(data)
    rec=dict(id=pack+":"+slug+".glb",name=name,pack=pack,packName="Greenhill Originals" if pack=="greenhill-originals" else "Grab3D — Cozy Animals Kit",category=category,src=str(path.relative_to(out)),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),author=author,license=license,source=source,animations=[a.get("name","Animation") for a in info.get("animations",[])])
    if extra:rec.update(extra)
    catalogue.append(rec)
for slug,name in originals.items():
    record("greenhill-originals",slug,name,original_dir/(slug+".glb"),"https://github.com/bobaskox/Farming-game/blob/main/GodotProject/FarmWorld3D.gd","Greenhill Farm","Original — Greenhill Farm","Zwierzęta gospodarskie",{"firstParty":True,"used":{"path":"res://FarmWorld3D.gd — proceduralny model"}})
(original_dir/"LICENSE.txt").write_text("Greenhill Originals — first-party models from Greenhill Farm. Displayed in the project's catalogue with the project owner's permission. No CC0 grant or third-party redistribution license is asserted.\n",encoding="utf-8")
def fetch(url,limit):
    parsed=urllib.parse.urlsplit(url)
    assert parsed.scheme=="https" and parsed.hostname=="grab3d.com" and not parsed.username and not parsed.password
    req=urllib.request.Request(url,headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"})
    with urllib.request.urlopen(req,timeout=90) as r:
        assert urllib.parse.urlsplit(r.geturl()).hostname=="grab3d.com"
        data=r.read(limit+1)
    assert 0<len(data)<=limit
    return data
folder=out/"assets/grab3d-cozy-animals"
folder.mkdir(parents=True,exist_ok=True)
models=json.loads(fetch("https://grab3d.com/api/v1/models.json",40*1024*1024))["models"]
kit=sorted((m for m in models if (m.get("kit") or {}).get("slug")=="cozy-animals"),key=lambda m:m["slug"])
assert len(kit)>=30,"Cozy Animals Kit incomplete"
for m in kit:
    if m.get("license")!="CC0-1.0":raise ValueError("Non-CC0 model "+m["slug"])
    slug=m["slug"];assert slug and all(c.isascii() and (c.isalnum() or c=="-") for c in slug)
    glbs=[f for f in m["files"] if f["format"]=="glb"]
    f=next((x for x in glbs if x["variant"]=="light"),None) or next((x for x in glbs if x["variant"]=="full"),None)
    assert f is not None
    assert urllib.parse.urlsplit(f["url"]).path.startswith("/dl/"+slug+"/")
    license_data=fetch("https://grab3d.com/dl/"+slug+"/LICENSE.txt",128*1024)
    assert b"cc0" in license_data.lower() or b"publicdomain/zero" in license_data.lower()
    data=fetch(f["url"],20*1024*1024);assert len(data)==f["bytes"]
    path=folder/(slug+".glb");path.write_bytes(data)
    (folder/(slug+"-LICENSE.txt")).write_bytes(license_data)
    record("grab3d-cozy-animals",slug,m["name"]["en"],path,"https://grab3d.com/kits/cozy-animals/","Grab3D","CC0","Zwierzęta gospodarskie" if any(t in slug for t in ("pig","cow","sheep","goat","chicken","rooster","duck","horse","donkey")) else "Zwierzęta pozostałe",{"origin":m.get("origin"),"sourceModel":m["page"],"triangles":m.get("specs",{}).get("trianglesLight") if f["variant"]=="light" else m.get("specs",{}).get("triangles"),"variant":f["variant"]})
(folder/"LICENSE.txt").write_text("Grab3D Cozy Animals Kit — CC0 1.0. Individual original license and origin disclosure included per model. https://grab3d.com/kits/cozy-animals/\n",encoding="utf-8")
assert len({a["id"] for a in catalogue})==len(catalogue)
(out/"catalogue.json").write_text(json.dumps(catalogue,ensure_ascii=False),encoding="utf-8")
print("COZY_ANIMALS_IMPORTED",len(kit),"GREENHILL_ORIGINALS",len(originals))
