"""Fetch only verified downloadable models with CC BY 4.0 assets for this build."""
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import struct
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.parse import unquote, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener
from zipfile import BadZipFile, ZipFile

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / ("ferry/models.json" if "--last-ferry" in sys.argv else "harbor/sketchfab.json")
OUTPUT = ROOT / "harbor" / "imported"
API = "https://api.sketchfab.com/v3/models/"
LICENSE = "https://creativecommons.org/licenses/by/4.0/"
UA = "Zorix-Neon-Harbor-Asset-Build/1.0"
MAX_DOWNLOAD = 64 * 1024 * 1024
MAX_EXTRACT = 128 * 1024 * 1024
ALLOWED_EXT = {".gltf", ".glb", ".bin", ".png", ".jpeg", ".jpg", ".webp"}


class AssetError(Exception):
    pass


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


HTTP = build_opener(NoRedirect())


def request_bytes(url, max_bytes, tag, auth=None):
    headers = {"User-Agent": UA}
    if auth:
        headers["Authorization"] = auth
        headers["Accept"] = "application/json"
    for attempt in range(4):
        try:
            with HTTP.open(Request(url, headers=headers), timeout=45) as response:
                length = response.headers.get("Content-Length")
                if length is not None and int(length) > max_bytes:
                    raise AssetError(f"{tag}: file exceeds build budget")
                data = response.read(max_bytes+1)
                if len(data) > max_bytes:
                    raise AssetError(f"{tag}: file exceeds build budget")
                return data
        except HTTPError as e:
            status = e.code
            if status == 429 and attempt < 3:
                retry = e.headers.get("Retry-After", "")
                delay = min(60, max(7, int(retry))) if retry.isdigit() else 9*(attempt+1)
                print(f"{tag}: rate limited; retrying after {delay}s", flush=True)
                time.sleep(delay)
                continue
            raise AssetError(f"{tag}: HTTP {status}") from None
        except (URLError, TimeoutError, OSError, ValueError):
            raise AssetError(f"{tag}: connection failed or invalid response") from None
    raise AssetError(f"{tag}: retry limit reached")


def api_json(uid, tag, auth=None, suffix=""):
    data = request_bytes(API+uid+suffix,1024*1024,tag,auth)
    try:
        return json.loads(data)
    except (UnicodeError, ValueError):
        raise AssetError(f"{tag}: invalid JSON response") from None


def trusted_download(url):
    p = urlsplit(url)
    host = p.hostname or ""
    return (
        p.scheme == "https" and p.port in (None,443) and not p.username and not p.password
        and (
            host == "media.sketchfab.com" or host.endswith(".sketchfab.com")
            or re.fullmatch(r"sketchfab-[a-z0-9-]+\.s3(?:[.-][a-z0-9-]+)?\.amazonaws\.com",host)
        )
    )


def safe_member(name):
    p = PurePosixPath(name)
    if p.is_absolute() or ".." in p.parts or "\\" in name or ":" in name or not p.parts:
        raise AssetError("archive has an unsafe relative path")
    return p


def clean_scene(doc, base, files=None):
    if doc.get("asset",{}).get("version") != "2.0" or not doc.get("meshes"):
        raise AssetError("no usable glTF 2.0 meshes")
    for item in doc.get("buffers",[]) + doc.get("images",[]):
        uri = item.get("uri")
        if uri is None or uri.startswith("data:"):
            continue
        if files is None:
            raise AssetError("GLB is not self-contained")
        ref = urlsplit(uri)
        if ref.scheme or ref.netloc or ref.query or ref.fragment:
            raise AssetError("glTF references an external URL")
        rel = safe_member(unquote(ref.path))
        if base/rel not in files:
            raise AssetError("glTF texture or buffer is missing")
    for node in doc.get("nodes",[]):
        node.pop("camera",None)
        if "extensions" in node:
            node["extensions"].pop("KHR_lights_punctual",None)
    doc.pop("cameras",None)
    doc.get("extensions",{}).pop("KHR_lights_punctual",None)
    for key in ("extensionsUsed","extensionsRequired"):
        if key in doc:
            doc[key] = [name for name in doc[key] if name!="KHR_lights_punctual"]
    return doc


def sanitize_glb(data):
    if len(data)<20 or data[:4]!=b"glTF":
        raise AssetError("invalid GLB header")
    magic,version,length = struct.unpack_from("<4sII",data)
    n,kind = struct.unpack_from("<I4s",data,12)
    if version!=2 or length!=len(data) or kind!=b"JSON" or 20+n>len(data):
        raise AssetError("unsupported or truncated GLB")
    doc=clean_scene(json.loads(data[20:20+n]),None)
    content=json.dumps(doc,separators=(",",":")).encode()
    content+=b" "*((-len(content))%4)
    rest=data[20+n:]
    return struct.pack("<4sIII4s",magic,2,20+len(content)+len(rest),len(content),b"JSON")+content+rest


def unpack(data,destination):
    destination.mkdir(parents=True,exist_ok=True)
    if data.startswith(b"glTF"):
        (destination/"scene.glb").write_bytes(sanitize_glb(data))
        return
    try:
        with ZipFile(io.BytesIO(data)) as z:
            files={}
            total=0
            for info in z.infolist():
                p=safe_member(info.filename)
                if stat.S_ISLNK(info.external_attr>>16):
                    raise AssetError("archive has a symbolic link")
                if info.is_dir() or p.suffix.lower() not in ALLOWED_EXT:
                    continue
                total+=info.file_size
                if total>MAX_EXTRACT or len(files)>=256 or p in files:
                    raise AssetError("archive exceeds safe size/count or has duplicate paths")
                files[p]=info
            models=[p for p in files if p.suffix.lower()==".gltf"]
            if not models:
                glbs=[p for p in files if p.suffix.lower()==".glb"]
                if len(glbs)!=1:
                    raise AssetError("archive without exactly one 3D scene")
                (destination/"scene.glb").write_bytes(sanitize_glb(z.read(files[glbs[0]])))
                return
            scene=min(models,key=lambda p:(p.name!="scene.gltf",len(p.parts),str(p)))
            doc=clean_scene(json.loads(z.read(files[scene])),scene.parent,files)
            needed=set()
            for element in doc.get("images",[])+doc.get("buffers",[]):
                uri=element.get("uri")
                if uri and not uri.startswith("data:"):
                    needed.add(safe_member(unquote(urlsplit(uri).path)))
            for p in needed:
                path=destination.joinpath(*p.parts)
                path.parent.mkdir(parents=True,exist_ok=True)
                path.write_bytes(z.read(files[scene.parent/p]))
            (destination/"scene.gltf").write_text(json.dumps(doc,separators=(",",":")),encoding="utf-8")
    except (BadZipFile, ValueError, TypeError, KeyError, UnicodeError, OSError):
        raise AssetError("invalid glTF archive") from None


def main():
    token = os.environ.get("SKETCHFAB_TOKEN","").strip()
    oauth = os.environ.get("SKETCHFAB_OAUTH_ACCESS_TOKEN","").strip()
    if not token and not oauth:
        raise AssetError("SKETCHFAB_TOKEN (or SKETCHFAB_OAUTH_ACCESS_TOKEN) is not available to this GitHub job")
    auth = "Bearer "+oauth if oauth else "Token "+token
    items=json.loads(MANIFEST.read_text())
    for index,item in enumerate(items):
        uid,slot=item["uid"],item["slot"]
        if not re.fullmatch(r"[a-f0-9]{32}",uid) or slot not in {"coupe","lamp","container","signal","spruce","broadleaf","walker","sedan","compact","radio","crate"}:
            raise AssetError("unexpected asset manifest entry")
        tag=f"Sketchfab {slot}"
        meta=api_json(uid,tag+" metadata")
        info=meta.get("license") or {}
        if not (
            meta.get("uid")==uid and meta.get("isDownloadable") is True
            and meta.get("viewerUrl")==item["url"]
            and (meta.get("user") or {}).get("username")==item["author"]
            and info.get("slug")=="by" and info.get("url","").replace("http:","https:",1)==LICENSE
        ):
            raise AssetError(f"{tag}: author, attribution license, or download permission no longer matches manifest")
        if index:
            time.sleep(5.2)
        download=api_json(uid,tag+" download API",auth,"/download")
        asset=(download.get("gltf") or download.get("glb") or {})
        url=asset.get("url") or ""
        if not trusted_download(url):
            raise AssetError(f"{tag}: download response did not contain a trusted glTF/GLB URL")
        # This authorized download uses the signed URL, not the account token.
        data=request_bytes(url,MAX_DOWNLOAD,tag+" archive")
        try:
            unpack(data,OUTPUT/slot)
        except AssetError as e:
            raise AssetError(f"{tag}: {e}") from None
        print(f"{tag}: verified CC BY 4.0 model downloaded ({len(data):,} bytes)",flush=True)
    print(f"{len(items)} credited Sketchfab models are ready for Godot.",flush=True)


if __name__=="__main__":
    try:
        main()
    except AssetError as e:
        sys.exit(str(e))
    except Exception:
        sys.exit("Sketchfab fetch failed while parsing the response; no credentials or signed URLs are logged.")
