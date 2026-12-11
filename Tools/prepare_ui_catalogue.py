#!/usr/bin/env python3
"""Build a separate catalogue from Kenney's public CC0 UI releases.
Never extract arbitrary ZIP paths; use only supported preview assets.
"""
import hashlib, io, json, re, sys, urllib.request, urllib.parse, zipfile
from pathlib import Path, PurePosixPath
PACKS = [
    ("fantasy-ui-borders", "Fantasy UI Borders", "ab29cd0165-1701602367/kenney_fantasy-ui-borders.zip"),
    ("ui-pack", "UI Pack", "f651646eab-1718203990/kenney_ui-pack.zip"),
    ("ui-pack-rpg-expansion", "UI Pack (RPG Expansion)", "7ec4a46657-1677661824/kenney_ui-pack-rpg-expansion.zip"),
    ("ui-pack-adventure", "UI Pack - Adventure", "9a877376bc-1723597274/kenney_ui-pack-adventure.zip"),
    ("game-icons", "Game Icons", "1ebf9c14af-1677661579/kenney_game-icons.zip"),
    ("game-icons-expansion", "Game Icons (Expansion)", "afac4593af-1677661643/kenney_game-icons-expansion.zip"),
    ("mobile-controls", "Mobile Controls", "0d047b3be4-1754738457/mobile-controls-1.zip"),
    ("kenney-fonts", "Kenney Fonts", "8d5435c213-1677661710/kenney_kenney-fonts.zip"),
]
EXPECTED_SHA256 = {
    "fantasy-ui-borders": "59532da3bd61195a425585455b40baa6cbf1eda8227c42adcef31a535a737769",
    "ui-pack": "a8a14a234911eb648c062622915c93e79e94e97cb7f9f375a70f6617f1174318",
    "ui-pack-rpg-expansion": "c69c30c09d74df542842e4ec811735b6d260cd6c9e2ee261d7b894d259a6adb4",
    "ui-pack-adventure": "982e8ab66842509ee9214f9c2038e594cbe029f19d1dc177fecaad3b41a67ed3",
    "game-icons": "7a86d8d58e0b851e22004b3c70bf90b003632bbf9ac633424daa3bb17d9e7e4e",
    "game-icons-expansion": "477471e820b9d8443878da0193d99506419da76ad897031531cdcca240f5672f",
    "mobile-controls": "7331c648651858fb3186a8c76e0e360e4d3ea71cfec9b502eb5cbb04a02e192b",
    "kenney-fonts": "dbbfbe27de7682ba9ce8f4642b7cc6a88bc3e2c998618c82ef922ae228e66505"
}
MAX_ARCHIVE=80*1024*1024
MAX_FILE=12*1024*1024
out=Path(sys.argv[1]).resolve()
out.mkdir(parents=True,exist_ok=True)
records=[]
for pack,title,archive in PACKS:
    source="https://kenney.nl/assets/"+pack
    # Kenney's own OpenGameArt uploads are stable distribution mirrors.
    # Check the archive, not just HTTP success (HTML error pages can return 200).
    mirror_names={
        "fantasy-ui-borders":"kenney_fantasy-ui-borders.zip",
        "ui-pack":"kenney_ui-pack.zip",
        "ui-pack-rpg-expansion":"UIpack_RPG.zip",
        "ui-pack-adventure":"kenney_ui-pack-adventure.zip",
        "game-icons":"Kenney_gameIcons.zip",
        "game-icons-expansion":"Game icons expansion.zip",
        "mobile-controls":"mobile-controls-1.0.zip",
        "kenney-fonts":"ken_fonts.zip",
    }
    urls=["https://opengameart.org/sites/default/files/"+urllib.parse.quote(mirror_names[pack]),"https://kenney.nl/media/pages/assets/"+pack+"/"+archive]
    for url in urls:
        try:
            print("UI_FETCH",pack,url,flush=True)
            req=urllib.request.Request(url,headers={"User-Agent":"GreenhillFarm-AssetCatalogue/1.0"})
            with urllib.request.urlopen(req,timeout=90) as response:
                blob=response.read(MAX_ARCHIVE+1)
            if not 0<len(blob)<=MAX_ARCHIVE or not zipfile.is_zipfile(io.BytesIO(blob)):
                raise ValueError("not a valid ZIP archive")
            if hashlib.sha256(blob).hexdigest()!=EXPECTED_SHA256[pack]:
                raise ValueError("archive SHA256 does not match verified build")
            break
        except (OSError,ValueError) as e:
            print("UI_FETCH_FAILED",pack,str(e),flush=True)
    else:
        raise ValueError(f"{pack}: no valid archive from configured sources")
    digest=hashlib.sha256(blob).hexdigest()
    folder=out/"assets"/pack
    folder.mkdir(parents=True,exist_ok=True)
    before=len(records)
    seen=set()
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        if sum(i.file_size for i in z.infolist())>300*1024*1024: raise ValueError(f"{pack}: expanded archive too large")
        license_entries=[i for i in z.infolist() if not i.is_dir() and "license" in PurePosixPath(i.filename).name.lower() and PurePosixPath(i.filename).suffix.lower()==".txt" and i.file_size<65536]
        license_text="\n".join(z.read(i).decode("utf-8-sig",errors="replace") for i in license_entries)
        if not re.search(r"CC0|Creative Commons Zero|publicdomain/zero",license_text,re.I):
            raise ValueError(f"{pack}: missing CC0 license in archive")
        (folder/"LICENSE.txt").write_text(f"{title} by Kenney\nSource: {source}\nArchive SHA256: {digest}\n\n"+license_text,encoding="utf-8")
        for item in sorted(z.infolist(),key=lambda i:i.filename.lower()):
            p=PurePosixPath(item.filename)
            if item.is_dir() or any(v.startswith(".") or v=="__MACOSX" for v in p.parts): continue
            ext=p.suffix.lower()
            if ext not in ({".ttf",".otf",".woff",".woff2"} if pack=="kenney-fonts" else {".png"}): continue
            if not 0<item.file_size<=MAX_FILE: continue
            if ext==".png" and any(v in p.stem.lower() for v in ("preview","spritesheet","sample")): continue
            data=z.read(item)
            if ext==".png":
                if data[:8]!=b"\x89PNG\r\n\x1a\n" or len(data)<24: raise ValueError(item.filename)
                width=int.from_bytes(data[16:20],"big"); height=int.from_bytes(data[20:24],"big")
                if not 0<width<=4096 or not 0<height<=4096: continue
            else:
                if data[:4] not in (b"\x00\x01\x00\x00",b"OTTO",b"wOFF",b"wOF2"): raise ValueError(item.filename)
                width=height=None
            sha=hashlib.sha256(data).hexdigest()
            if sha in seen: continue
            seen.add(sha)
            name=sha+ext
            (folder/name).write_bytes(data)
            records.append(dict(id=pack+":"+sha,pack=pack,packName=title,name=p.stem,original=str(p),kind="font" if pack=="kenney-fonts" else "image",src="assets/"+pack+"/"+name,license="CC0",author="Kenney",source=source,bytes=len(data),width=width,height=height))
    if len(records)==before: raise ValueError(f"{pack}: no supported assets found")
    print("UI_PACK",pack,len(records)-before,digest)
assert len({r["id"] for r in records})==len(records)
(out/"catalogue.json").write_text(json.dumps(records,ensure_ascii=False),encoding="utf-8")
print("UI_CATALOGUE",len(records))
