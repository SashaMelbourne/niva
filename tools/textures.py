"""Reproduce the CC0 texture set. Run from the project root."""
from concurrent.futures import ThreadPoolExecutor
import json, hashlib, subprocess
from pathlib import Path
from urllib.parse import urlparse
import time

root = Path("assets/ground")
root.mkdir(exist_ok=True, parents=True)
def fetch(url):
    assert urlparse(url).hostname in ("api.polyhaven.com", "dl.polyhaven.org", "dl.polyhaven.com")
    return subprocess.check_output(["curl", "-A", "NivaVillage/1.0", "--retry", "3", "-fsSL", url])

def material(name):
    maps = json.loads(fetch("https://api.polyhaven.com/files/"+name))
    for channel in (["Diffuse","nor_gl"] if name in ["brown_mud_02","gravel_road","withered_grass","weathered_plank_siding","rusty_corrugated_iron"] else ["Diffuse"]):
        info = maps[channel]["1k"]["jpg"]
        f = root / (name+("_n" if channel=="nor_gl" else "")+".jpg")
        if f.exists() and hashlib.md5(f.read_bytes()).hexdigest()==info['md5']:
            continue
        data = fetch(info["url"])
        if hashlib.md5(data).hexdigest()!=info['md5']: raise ValueError(f)
        f.write_bytes(data)
        print(f, len(data), flush=True)
        time.sleep(0.1)
with ThreadPoolExecutor(4) as pool:
    list(pool.map(material, ["withered_grass","brown_mud_02","gravel_road","forest_leaves_02","weathered_plank_siding","rusty_corrugated_iron","dirty_concrete","bark_brown_01"]))
