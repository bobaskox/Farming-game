#!/usr/bin/env python3
"""Build a static catalogue from verified, creator-uploaded CC0 archives."""
from pathlib import Path, PurePosixPath
import hashlib, io, json, posixpath, re, struct, urllib.parse, urllib.request, zipfile, shutil
import sys
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
registry = json.loads((Path(__file__).resolve().parents[1] / "AssetCatalogue" / "packs.json").read_text(encoding="utf-8"))
assert len({p["id"] for p in registry}) == len(registry)
packs = [(p["id"],p["name"],p["url"],p["sha256"]) for p in registry if p["kind"] == "model" and p["license"] == "CC0" and not p.get("loader")]
def category(pack, name):
    s = name.lower().replace("_","-")
    if pack == "food": return "Żywność"
    if pack == "town":
        if any(s.startswith(x) for x in ("house","building","roof","wall","tower","balcony","door","window","chimney","floor")): return "Budynki i części"
        return "Wyposażenie i dekoracje"
    if s.startswith("tree"): return "Drzewa"
    if "bush" in s or "shrub" in s: return "Krzewy"
    if "flower" in s: return "Kwiaty"
    if "grass" in s or s.startswith("plant"): return "Trawa i rośliny"
    if any(x in s for x in ("rock","stone","cliff")): return "Kamienie i skały"
    if any(x in s for x in ("fence","bridge","bench","path","road")): return "Płoty i ścieżki"
    return "Pozostała natura" if pack == "nature" else "Pozostałe modele"
def safe_path(name):
    p=PurePosixPath(name)
    if p.is_absolute() or ".." in p.parts or "\\" in name or ":" in name: raise ValueError(name)
    return p
catalogue=[]
for pack,label,url,expected in packs:
    with urllib.request.urlopen(url,timeout=90) as response:
        blob=response.read()
    assert hashlib.sha256(blob).hexdigest()==expected, f"Unexpected archive: {pack}"
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        assert z.testzip() is None
        files=set(z.namelist())
        models=sorted(n for n in files if n.lower().endswith(".glb"))
        assert models
        licence=next(n for n in sorted(files) if "license" in n.lower() and n.lower().endswith(".txt"))
        assert b"CC0" in z.read(licence)
        folder=out/"assets"/pack
        folder.mkdir(parents=True,exist_ok=True)
        (folder/"LICENSE.txt").write_bytes(z.read(licence))
        seen=set()
        def extract(name):
            dest=folder.joinpath(*safe_path(name).parts)
            if name not in seen:
                dest.parent.mkdir(parents=True,exist_ok=True)
                dest.write_bytes(z.read(name))
                seen.add(name)
        for name in models:
            data=z.read(name)
            magic,version,length=struct.unpack_from("<4sII",data)
            assert magic==b"glTF" and version==2 and length==len(data), name
            n,t=struct.unpack_from("<II",data,12)
            assert t==0x4E4F534A
            info=json.loads(data[20:20+n].decode("utf-8").rstrip("\x00 "))
            for resource in info.get("images",[])+info.get("buffers",[]):
                uri=resource.get("uri","")
                if not uri or uri.startswith("data:"): continue
                parsed=urllib.parse.urlsplit(uri)
                assert not parsed.scheme and not parsed.netloc and not parsed.query and not parsed.fragment, uri
                path=posixpath.normpath(posixpath.join(posixpath.dirname(name),urllib.parse.unquote(parsed.path)))
                safe_path(path)
                assert path in files,path
                extract(path)
            extract(name)
            stem=PurePosixPath(name).stem
            catalogue.append({"id":pack+":"+name,"name":stem,"pack":pack,"packName":label,"category":category(pack,stem),"src":"assets/"+pack+"/"+urllib.parse.quote(name,safe="/"),"bytes":len(data)})
        print("CATALOGUE_PACK",pack,len(models))
assert len({m["id"] for m in catalogue})==len(catalogue)
(out/"catalogue.json").write_text(json.dumps(catalogue,ensure_ascii=False),encoding="utf-8")
from collections import Counter
print("CATALOGUE_TOTAL",len(catalogue),dict(Counter(m["category"] for m in catalogue)))
