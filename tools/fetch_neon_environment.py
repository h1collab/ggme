"""Make the verified Poly Haven panorama and forest-floor photo available for Godot."""
from hashlib import sha256
from pathlib import Path
from urllib.request import urlopen

OUT=Path(__file__).resolve().parents[1]/"harbor"/"environment"
BASE="https://dl.polyhaven.org/file/ph-assets/"
FILES={
    "sunset.hdr":("HDRIs/hdr/2k/qwantani_sunset_puresky_2k.hdr","d66e08231e9c09ca40c6d035214ae8efb638782745c82addbb2a063fa32cabef"),
    "forest_floor.jpg":("Textures/jpg/1k/forest_leaves_02/forest_leaves_02_diffuse_1k.jpg","2bac85cdc76927fa7dc311037bbbc4dfa2633ea56eb0a24c9cabe163a68c9aa5"),
}
if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    for name,(rel,digest) in FILES.items():
        dest=OUT/name
        if dest.is_file() and sha256(dest.read_bytes()).hexdigest()==digest:
            print("Verified local",name)
            continue
        with urlopen(BASE+rel,timeout=70) as response:
            data=response.read(12*1024*1024)
        if sha256(data).hexdigest()!=digest:
            raise SystemExit("Poly Haven asset rejected by checksum: "+name)
        (OUT/(name+".part")).write_bytes(data)
        (OUT/(name+".part")).replace(dest)
        print("Downloaded verified Poly Haven",name,len(data),flush=True)
