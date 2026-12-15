"""Package a Godot Linux export on any host, including Windows."""
from pathlib import Path
import shutil
import tarfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
GAME = BUILD / "Niva-Linux"


def package():
    player = GAME / "Niva.x86_64"
    pack = GAME / "Niva.pck"
    with player.open("rb") as stream:
        header = stream.read(20)
    if header[:6] != b"\x7fELF\x02\x01" or header[18:20] != b"\x3e\x00":
        raise ValueError("Expected a Linux x86-64 executable")
    if not pack.stat().st_size:
        raise ValueError("Empty Niva.pck")

    files = [player, pack]
    for source in (ROOT / "README.md", ROOT / "CREDITS.md",
                   BUILD / "Godot-LICENSE.txt", ROOT / "tools/linux-start.txt"):
        files.append(shutil.copyfile(source, GAME / source.name))

    target = BUILD / "Niva-Linux.tar.gz"
    temp = target.with_suffix(".tmp")
    with tarfile.open(temp, "w:gz", compresslevel=6) as archive:
        for path in files:
            info = archive.gettarinfo(str(path), arcname=f"{GAME.name}/{path.name}")
            info.uid = info.gid = 0
            info.uname = info.gname = ""
            info.mode = 0o755 if path == player else 0o644
            with path.open("rb") as stream:
                archive.addfile(info, stream)
    temp.replace(target)
    print(target)


if __name__ == "__main__":
    package()
