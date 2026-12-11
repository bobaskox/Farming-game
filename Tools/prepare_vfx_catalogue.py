#!/usr/bin/env python3
"""Import CC0 particle sprites and light masks from the author's uploads."""
import hashlib,io,json,re,sys,urllib.request,urllib.parse,zipfile
from pathlib import Path,PurePosixPath
PACKS=[
 ("particle-pack","Particle Pack","kenney_particlePack.zip","particle-pack-80-sprites"),
 ("smoke-particles","Smoke Particles","smokeParticleAssets.zip","smoke-particle-assets"),
 ("light-masks","Light Masks","kenney_light-masks-1.0.zip","light-masks"),
]
EXPECTED={
 "particle-pack":"163b839ba7f62f8a420da93a62beaa80013588d5d6b1eb30841e1a553635ad70",
 "smoke-particles":"da9260580d0f6a522496d03783fc9f740f13faa70844b52fb8df90ea9b72cb7a",
 "light-masks":"e1238694d7e49046e42d67f2975be0217861c7cc9bc358383a8e5e583645004f",
}
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
records=[]
for pack,title,archive,slug in PACKS:
 url="https://opengameart.org/sites/default/files/"+urllib.parse.quote(archive)
 print("VFX_FETCH",pack,url,flush=True)
 with urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"}),timeout=90) as r:
  blob=r.read(80*1024*1024+1)
 if len(blob)>80*1024*1024 or not zipfile.is_zipfile(io.BytesIO(blob)):raise ValueError(pack+": invalid ZIP")
 digest=hashlib.sha256(blob).hexdigest()
 if digest!=EXPECTED[pack]:raise ValueError(pack+': archive hash differs from audited release')
 folder=out/"assets"/pack;folder.mkdir(parents=True,exist_ok=True)
 before=len(records);seen=set()
 with zipfile.ZipFile(io.BytesIO(blob)) as z:
  if sum(i.file_size for i in z.infolist())>400*1024*1024:raise ValueError(pack+": oversized archive")
  licenses="\n".join(z.read(i).decode("utf-8-sig",errors="replace") for i in z.infolist() if not i.is_dir() and "license" in PurePosixPath(i.filename).name.lower() and PurePosixPath(i.filename).suffix.lower()==".txt" and i.file_size<65536)
  # Author's CC0 declaration is also available on the original asset page.
  if licenses and not re.search(r"CC0|Creative Commons Zero|publicdomain/zero",licenses,re.I):raise ValueError(pack+": unexpected license")
  (folder/"LICENSE.txt").write_text(f"{title} — Kenney — CC0\nhttps://kenney.nl/assets/{pack}\nhttps://opengameart.org/content/{slug}\nArchive SHA256: {digest}\n"+licenses,encoding="utf-8")
  for item in sorted(z.infolist(),key=lambda i:i.filename.lower()):
   p=PurePosixPath(item.filename)
   if item.is_dir() or p.suffix.lower()!=".png" or not 24<=item.file_size<=12*1024*1024 or any(v.startswith(".") or v=="__MACOSX" for v in p.parts):continue
   if any(v in p.stem.lower() for v in ("preview","spritesheet","sample","tilesheet")):continue
   data=z.read(item)
   if data[:8]!=b"\x89PNG\r\n\x1a\n":raise ValueError(item.filename)
   width=int.from_bytes(data[16:20],"big");height=int.from_bytes(data[20:24],"big")
   if not 0<width<=4096 or not 0<height<=4096:continue
   sha=hashlib.sha256(data).hexdigest()
   if sha in seen:continue
   seen.add(sha);name=sha+".png";(folder/name).write_bytes(data)
   records.append(dict(id=pack+":"+sha,pack=pack,packName=title,name=p.stem,original=str(p),kind="vfx",src="assets/"+pack+"/"+name,license="CC0",author="Kenney",source="https://kenney.nl/assets/"+pack,bytes=len(data),width=width,height=height))
 if len(records)==before:raise ValueError(pack+": no sprites")
 print("VFX_PACK",pack,len(records)-before,digest,flush=True)
assert len({r["id"] for r in records})==len(records)
(out/"catalogue.json").write_text(json.dumps(records,ensure_ascii=False),encoding="utf-8")
print("VFX_CATALOGUE",len(records))
