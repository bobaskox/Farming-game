#!/usr/bin/env python3
"""Prepare a small, reproducible subset of the original Kenney Nature Kit.
No runtime downloads. Run before opening Godot or exporting the graphics preview.
"""
from pathlib import Path, PurePosixPath
import argparse, hashlib, io, json, re, struct, urllib.parse, urllib.request, zipfile

URL = "https://opengameart.org/sites/default/files/Nature%20Kit%20%282.1%29.zip"
SHA256 = "fa7974a0d342bfe63c38664ba9f8ec1a4aab8ea25f099bdc56870e33588c4d9d"
ROOT = Path(__file__).resolve().parents[1] / "GodotProject" / "Art" / "Kenney" / "nature"
parser = argparse.ArgumentParser()
parser.add_argument("--archive", type=Path)
args = parser.parse_args()
data = args.archive.read_bytes() if args.archive else urllib.request.urlopen(URL, timeout=90).read()
if hashlib.sha256(data).hexdigest() != SHA256:
    raise SystemExit("Unexpected Nature Kit archive SHA256")
with zipfile.ZipFile(io.BytesIO(data)) as z:
    assert z.testzip() is None
    names = sorted(n for n in z.namelist() if n.lower().endswith(".glb"))
    def stem(n):
        return re.sub(r"[^a-z0-9]", "", PurePosixPath(n).stem.lower())
    def choose(candidates, pattern, exclude=()):
        for c in candidates:
            exact = [n for n in names if stem(n) == c]
            if exact:
                return exact[0]
        matches = [n for n in names if re.match(pattern, stem(n)) and not any(x in stem(n) for x in exclude)]
        if not matches:
            raise RuntimeError(f"No matching asset: {candidates}")
        return matches[0]
    selected = {
        "tree": choose(["treeoak", "treedefault", "treeround", "treedetailed"], r"tree", ("dead", "stump", "trunk", "fall", "autumn", "snow", "pine", "palm", "log", "branch")),
        "rock": choose(["rocksmall", "rock", "stonesmall", "rockmedium"], r"(rock|stone)", ("large", "cliff", "snow", "path", "tile")),
        "grass": choose(["grasslarge", "grasssmall", "grassleafs", "grass"], r"grass", ("tile", "ground", "platform", "path")),
        "flower": choose(["floweryellowa", "flowerwhitea", "flowerpinka", "flowerred", "flower"], r"flower", ("pot", "patch", "bed", "dead")),
    }
    ROOT.mkdir(parents=True, exist_ok=True)
    license_name = next(n for n in z.namelist() if "license" in n.lower() and n.lower().endswith(".txt"))
    license_bytes = z.read(license_name)
    assert b"CC0" in license_bytes
    (ROOT / "LICENSE.txt").write_bytes(license_bytes)
    manifest = {}
    for role, name in selected.items():
        dest = ROOT / role
        dest.mkdir(exist_ok=True)
        blob = z.read(name)
        magic, version, length = struct.unpack_from("<4sII", blob)
        assert magic == b"glTF" and version == 2 and length == len(blob), name
        chunk_len, chunk_type = struct.unpack_from("<II", blob, 12)
        assert chunk_type == 0x4E4F534A
        info = json.loads(blob[20:20+chunk_len].decode("utf-8").rstrip("\x00 "))
        # Preserve referenced palette textures, if not already embedded in GLB.
        for record in info.get("images", []) + info.get("buffers", []):
            uri = record.get("uri", "")
            if not uri or uri.startswith("data:"):
                continue
            relative = PurePosixPath(urllib.parse.unquote(uri))
            if relative.is_absolute() or ".." in relative.parts or ":" in uri:
                raise RuntimeError(f"Unsafe external resource: {uri}")
            source = str(PurePosixPath(name).parent / relative)
            target = dest.joinpath(*relative.parts)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(z.read(source))
        (dest / "model.glb").write_bytes(blob)
        manifest[role] = {"original": name, "bytes": len(blob), "sha256": hashlib.sha256(blob).hexdigest()}
    (ROOT / "manifest.json").write_text(json.dumps({"source": URL, "archive_sha256": SHA256, "models": manifest}, indent=2))
    print("KENNEY_SELECTED", json.dumps(manifest))
