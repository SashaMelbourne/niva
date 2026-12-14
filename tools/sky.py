import json, hashlib, subprocess
from pathlib import Path
url="https://api.polyhaven.com/files/hausdorf_meadow"
info=json.loads(subprocess.check_output(["curl","-A","NivaVillage/1.0","--retry","3","-sfL",url]))["hdri"]["2k"]["hdr"]
assert info['url'].startswith("https://dl.polyhaven.org/") or info['url'].startswith("https://dl.polyhaven.com/")
data=subprocess.check_output(["curl","-fsSL","--retry","3",info["url"]])
assert hashlib.md5(data).hexdigest()==info['md5']
Path('assets/ground/hausdorf_meadow.hdr').write_bytes(data)
