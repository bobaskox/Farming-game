#!/usr/bin/env python3
"""Add animated CC0 animals to the existing model catalogue. No game imports."""
import hashlib,io,json,re,struct,subprocess,sys,tempfile,urllib.parse,urllib.request,zipfile
from pathlib import Path,PurePosixPath
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]).resolve()
registry=json.loads((root/"AssetCatalogue/packs.json").read_text())
catalogue=json.loads((out/"catalogue.json").read_text())
def fetch(url,max_bytes=40*1024*1024):
    req=urllib.request.Request(url,headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"})
    with urllib.request.urlopen(req,timeout=90) as r: data=r.read(max_bytes+1)
    assert 0<len(data)<=max_bytes
    return data
def classify(name):
    key=name.lower().replace("_","")
    if key in {"pug","husky","shibainu"}: return "Zwierzęta domowe"
    if key in {"deer","stag","fox","wolf","zebra"}: return "Zwierzęta dzikie"
    return "Zwierzęta gospodarskie"
def record(p,name,path,original):
    b=path.read_bytes()
    magic,version,length=struct.unpack_from("<4sII",b)
    assert magic==b"glTF" and version==2 and length==len(b),path
    size,typ=struct.unpack_from("<II",b,12)
    assert typ==0x4e4f534a
    info=json.loads(b[20:20+size].decode().rstrip("\x00 "))
    assert info.get("meshes") and info.get("skins") and info.get("animations"), (name,"missing skin/animation")
    for item in info.get("images",[])+info.get("buffers",[]):
        assert not item.get("uri") or item["uri"].startswith("data:"),(name,"external resource")
    clips=[a.get("name",f"Animation {i+1}") for i,a in enumerate(info["animations"])]
    assert all(a.get("channels") and a.get("samplers") for a in info["animations"]),name
    catalogue.append(dict(id=p["id"]+":"+name+".glb",name=name,pack=p["id"],packName=p["name"],category=classify(name),src="assets/"+p["id"]+"/"+urllib.parse.quote(path.name),bytes=len(b),animations=clips,sha256=hashlib.sha256(b).hexdigest(),original=original))
    print("ANIMAL",p["id"],name,len(clips),clips)
for p in registry:
    if p.get("loader")!="animals": continue
    assert p["license"]=="CC0" and re.fullmatch(r"[a-z0-9-]+",p["id"])
    folder=out/"assets"/p["id"];folder.mkdir(parents=True,exist_ok=True)
    (folder/"LICENSE.txt").write_text(f'{p["name"]} by {p["author"]}\nCC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/\nOriginal source: {p["source"]}\nDistribution: {p["url"]}\n',encoding="utf-8")
    if p.get("files"):
        for f in p["files"]:
            assert re.fullmatch(r"[A-Za-z0-9_]+\.glb",f["name"])
            blob=fetch(p["rawBase"]+f["name"])
            actual=hashlib.sha1(b"blob "+str(len(blob)).encode()+b"\x00"+blob).hexdigest()
            assert actual==f["gitBlobSha"],f["name"]
            path=folder/f["name"];path.write_bytes(blob)
            record(p,path.stem,path,f["name"])
    else:
        blob=fetch(p["url"]);digest=hashlib.sha256(blob).hexdigest()
        if p.get("sha256"): assert digest==p["sha256"]
        print("ANIMAL_ARCHIVE",p["id"],digest)
        with zipfile.ZipFile(io.BytesIO(blob)) as z,tempfile.TemporaryDirectory() as work:
            assert sum(i.file_size for i in z.infolist())<150*1024*1024
            assert z.testzip() is None
            names={PurePosixPath(n).stem.lower():n for n in z.namelist() if n.lower().endswith(".blend") and "__MACOSX" not in n and not PurePosixPath(n).name.startswith("._")}
            assert set(names)=={n.lower() for n in p["expectedNames"]},names
            for name in p["expectedNames"]:
                src=Path(work)/(name+".blend");src.write_bytes(z.read(names[name.lower()]))
                dest=folder/(name+".glb")
                subprocess.run(["blender","--background","--disable-autoexec",str(src),"--python-exit-code","1","--python",str(root/"Tools/convert_animal.py"),"--",str(dest)],check=True,timeout=120)
                record(p,name,dest,names[name.lower()])
    print("ANIMAL_PACK",p["id"],sum(a["pack"]==p["id"] for a in catalogue))
assert len({a["id"] for a in catalogue})==len(catalogue)
(out/"catalogue.json").write_text(json.dumps(catalogue,ensure_ascii=False),encoding="utf-8")
print("ANIMATED_CATALOGUE",len(catalogue))
