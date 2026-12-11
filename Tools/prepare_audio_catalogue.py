#!/usr/bin/env python3
"""Download registered CC0 audio packs and generate a static audio catalogue.
First import validates creator source, file count, ZIP integrity and format, and
records the digest. Subsequent builds may require the digest via packs.json."""
from pathlib import Path, PurePosixPath
import hashlib, io, json, re, sys, urllib.parse, urllib.request, zipfile
out=Path(sys.argv[1])
out.mkdir(parents=True,exist_ok=True)
registry=json.loads((Path(__file__).resolve().parents[1]/"AssetCatalogue"/"packs.json").read_text(encoding="utf-8"))
assert len({p["id"] for p in registry})==len(registry)
records=[]
manifest=[]
for p in registry:
    if p["kind"]!="audio": continue
    assert p["license"]=="CC0" and re.fullmatch(r"[a-z0-9-]+",p["id"])
    req=urllib.request.Request(p["url"],headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"})
    limit=p.get('maxArchiveMiB',50)*1024*1024
    with urllib.request.urlopen(req,timeout=90) as r:
        blob=r.read(limit+1)
    assert 0<len(blob)<=limit
    digest=hashlib.sha256(blob).hexdigest()
    if p.get("sha256"): assert digest==p["sha256"],p["id"]
    folder=out/"assets"/p["id"]
    folder.mkdir(parents=True,exist_ok=True)
    if p.get("single"):
        single=p["single"]
        assert PurePosixPath(single).name==single and single.lower().endswith(".ogg")
        assert blob.startswith(b"OggS"),p["id"]
        assert p.get("count",1)==1
        (folder/single).write_bytes(blob)
        records.append(dict(id=p["id"]+":"+single,name=Path(single).stem,pack=p["id"],packName=p["name"],category=p["category"],src="assets/"+p["id"]+"/"+urllib.parse.quote(single),bytes=len(blob),format="OGG",author=p["author"],license=p["license"],source=p["source"]))
        (folder/"LICENSE.txt").write_text(f'{p["name"]} by {p["author"]}\nCC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/\nSource: {p["source"]}\nFile SHA256: {digest}\n',encoding="utf-8")
        manifest.append(dict(p,sha256=digest,actualCount=1))
        print("AUDIO_PACK",p["id"],1,"SHA256",digest,flush=True)
        continue
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        assert sum(i.file_size for i in z.infolist())<=200*1024*1024
        assert z.testzip() is None
        names=sorted(n for n in z.namelist() if n.lower().endswith((".ogg",".wav",".mp3")) and "__MACOSX" not in n and not PurePosixPath(n).name.startswith("._"))
        assert names and len(names)==len(set(names))
        if p.get("count") is not None: assert len(names)==p["count"],(p["id"],len(names))
        for name in names:
            path=PurePosixPath(name)
            assert not path.is_absolute() and ".." not in path.parts and "\\" not in name and ":" not in name
            data=z.read(name)
            ext=path.suffix.lower()
            if ext==".ogg": assert data.startswith(b"OggS"),name
            elif ext==".wav": assert data[:4]==b"RIFF" and data[8:12]==b"WAVE",name
            elif ext==".mp3": assert data.startswith(b"ID3") or (len(data)>1 and data[0]==255 and data[1]&224==224),name
            dest=folder.joinpath(*path.parts)
            dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
            records.append({"id":p["id"]+":"+name,"name":path.stem,"pack":p["id"],"packName":p["name"],"category":p["category"],"src":"assets/"+p["id"]+"/"+urllib.parse.quote(name,safe="/"),"bytes":len(data),"format":ext[1:].upper(),"author":p["author"],"license":p["license"],"source":p["source"]})
        for i,name in enumerate(sorted(n for n in z.namelist() if "license" in n.lower() and n.lower().endswith(".txt"))):
            (folder/f"ORIGINAL-LICENSE-{i}.txt").write_bytes(z.read(name))
    (folder/"LICENSE.txt").write_text(f'{p["name"]} by {p["author"]}\nCC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/\nSource: {p["source"]}\nArchive SHA256: {digest}\n',encoding="utf-8")
    manifest.append(dict(p,sha256=digest,actualCount=len(names)))
    print("AUDIO_PACK",p["id"],len(names),"SHA256",digest)
(out/"catalogue.json").write_text(json.dumps(records,ensure_ascii=False),encoding="utf-8")
(out/"manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf-8")
assert records and len({r["id"] for r in records})==len(records)
print("AUDIO_TOTAL",len(records))
