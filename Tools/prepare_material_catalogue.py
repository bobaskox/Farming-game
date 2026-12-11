#!/usr/bin/env python3
"""Curated CC0 PBR materials for the separate catalogue, not the Godot export."""
import hashlib,io,json,re,sys,urllib.request,urllib.parse,zipfile
from pathlib import Path,PurePosixPath
OUT=Path(sys.argv[1]);OUT.mkdir(parents=True,exist_ok=True)
POLY=[("wood_planks","Deski drewniane","Drewno"),("wood_plank_wall","Drewniana ściana","Drewno"),("forrest_ground_01","Leśne podłoże","Ziemia"),("wood_stone_pathway","Ścieżka drewniano-kamienna","Kamień")]
AMBIENT=[("WoodFloor051","Podłoga drewniana","Drewno"),("Wood001","Naturalne drewno","Drewno"),("Ground037","Leśna gleba","Ziemia"),("Ground051","Podłoże naturalne","Ziemia")]
MAPS={"diff":"color","nor_gl":"normal","rough":"roughness"}
def get(url,limit):
    req=urllib.request.Request(url,headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"})
    with urllib.request.urlopen(req,timeout=90) as r:
        data=r.read(limit+1)
    if not 0<len(data)<=limit:raise ValueError("Invalid size: "+url)
    return data
def write_map(folder,role,data):
    if data.startswith(b"\xff\xd8\xff"):ext=".jpg"
    elif data.startswith(b"\x89PNG\r\n\x1a\n"):ext=".png"
    else:raise ValueError("Invalid image "+str(folder)+" "+role)
    path=folder/(role+ext);path.write_bytes(data)
    return str(path.relative_to(OUT)),len(data),hashlib.sha256(data).hexdigest()
records=[]
def record(pack,slug,name,category,source,images):
    if set(images)!={"color","normal","roughness"}:raise ValueError("Incomplete PBR material "+slug)
    folder=OUT/"assets"/pack/slug;folder.mkdir(parents=True,exist_ok=True)
    maps={role:write_map(folder,role,data) for role,data in images.items()}
    manifest={"source":source,"license":"CC0","files":{role:{"path":v[0],"bytes":v[1],"sha256":v[2]} for role,v in maps.items()}}
    (folder/"manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
    records.append(dict(id=pack+":"+slug,pack=pack,packName="Poly Haven" if pack=="poly-haven" else "ambientCG",name=name,original=slug,kind="material",category=category,author="Poly Haven" if pack=="poly-haven" else "ambientCG",source=source,license="CC0",src=maps["color"][0],maps={k:v[0] for k,v in maps.items()},bytes=sum(v[1] for v in maps.values()),resolution="1K"))
    print("MATERIAL",pack,slug,sum(v[1] for v in maps.values()),flush=True)
for slug,name,category in POLY:
    meta=json.loads(get("https://api.polyhaven.com/files/"+slug,4*1024*1024))
    images={}
    for key,role in MAPS.items():
        formats=meta[key]["1k"]
        entry=formats.get("jpg") or formats.get("png")
        if not entry:raise ValueError(slug+" missing "+key)
        url=entry["url"]
        if urllib.parse.urlparse(url).hostname not in {"dl.polyhaven.org","dl.polyhaven.com","cdn.polyhaven.com"}:raise ValueError("Unexpected Poly Haven download host")
        data=get(url,12*1024*1024)
        if len(data)!=entry["size"] or hashlib.md5(data).hexdigest()!=entry["md5"]:raise ValueError("Poly Haven checksum mismatch "+slug+" "+key)
        images[role]=data
    record("poly-haven",slug,name,category,"https://polyhaven.com/a/"+slug,images)
for slug,name,category in AMBIENT:
    url="https://ambientcg.com/get?file="+slug+"_1K-JPG.zip"
    data=get(url,40*1024*1024)
    if not zipfile.is_zipfile(io.BytesIO(data)):raise ValueError(slug+" invalid ZIP")
    images={}
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        if sum(i.file_size for i in z.infolist())>100*1024*1024:raise ValueError(slug+" oversized ZIP")
        for item in z.infolist():
            p=PurePosixPath(item.filename)
            if item.is_dir() or p.suffix.lower() not in {".jpg",".jpeg",".png"} or item.file_size>12*1024*1024:continue
            for suffix,role in [("_color","color"),("_normalgl","normal"),("_roughness","roughness")]:
                if p.stem.lower().endswith(suffix):images[role]=z.read(item)
    record("ambientcg",slug,name,category,"https://ambientcg.com/view?id="+slug,images)
(OUT/"catalogue.json").write_text(json.dumps(records,ensure_ascii=False),encoding="utf-8")
print("MATERIAL_CATALOGUE",len(records),flush=True)
