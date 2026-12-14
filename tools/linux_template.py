"""Stage the official Godot 4.8 release player for a Linux x86-64 export."""
from pathlib import Path
import hashlib
import os
import struct
import subprocess
import sys
import zlib

ROOT = Path(__file__).resolve().parents[1]
NAME = "linux_release.x86_64"
TARGET = ROOT/"build"/"templates"/NAME
SHA = "b82e14a8372e07ac58abf333459175bbe2c156e2c66258390dcc7adb4900a535"
URL = ("https://github.com/godotengine/godot-builds/releases/download/"
       "4.8-stable/Godot_v4.8-stable_export_templates.tpz")


def verified(data):
    return hashlib.sha256(data).hexdigest() == SHA


def template():
    if sys.platform == "darwin":
        data_root = Path.home()/"Library/Application Support/Godot"
    elif sys.platform == "win32":
        data_root = Path(os.environ["APPDATA"])/"Godot"
    else:
        data_root = Path(os.environ.get("XDG_DATA_HOME", Path.home()/".local/share"))/"godot"
    for path in (TARGET, data_root/"export_templates"/"4.8.stable"/NAME):
        if path.is_file() and verified(path.read_bytes()):
            return path.read_bytes()
    # Read only this entry of the pinned 1.35 GB template archive. Offsets
    # come from the ZIP directory for the exact release specified above.
    block = subprocess.check_output(["curl", "-fsSL", "--max-filesize", "31000000",
                                     "--range", "818517690-848790019", URL])
    n, extra = struct.unpack_from("<HH", block, 26)
    if block[:4] != b"PK\x03\x04" or block[30:30+n] != b"templates/linux_release.x86_64":
        raise RuntimeError("Unexpected Linux template header")
    data = zlib.decompress(block[30+n+extra:], -15)
    if not verified(data):
        raise RuntimeError("Linux template SHA-256 mismatch")
    return data


if __name__ == "__main__":
    result = template()
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    if not TARGET.exists() or not verified(TARGET.read_bytes()):
        TARGET.write_bytes(result)
    TARGET.chmod(0o755)
    print("Linux x86-64 template SHA-256 verified")
