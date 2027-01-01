#!/usr/bin/env python3
"""Makes the two downloads of the fork's installer from this repository:
     python3 fork-installer/build.py <out folder> [<folder with the voices' .wav files>]
   <out>/VICEHUSTLING-fork-installer/          the fork on top of VICEHUSTLING 1.7.1, text lines only
   <out>/VICEHUSTLING-fork-installer-voices/   the same with the recorded voices (only with the second argument)
   and a .zip of each. base-1.7.1.txt is made from the commit of sylvester's 1.7.1 source (BASE)."""
import hashlib, os, shutil, subprocess, sys, zipfile
BASE = "1dab5d8"
here = os.path.dirname(os.path.abspath(__file__))
repo = os.path.dirname(here)
src = os.path.join(repo, "source", "scripts")

def mark(data, name):
    if name.endswith((".luau", ".txt")):
        data = data.replace(b"\r", b"")
    return hashlib.sha256(data).hexdigest()

def make(out, voices):
    if os.path.exists(out):
        shutil.rmtree(out)
    os.makedirs(os.path.join(out, "tools"))
    for f in ("Install-Fork.bat", "Uninstall-Fork.bat", "README.txt"):
        shutil.copy(os.path.join(here, f), out)
    shutil.copy(os.path.join(here, "tools", "fork-install.ps1"), os.path.join(out, "tools"))
    shutil.copy(os.path.join(repo, "LICENSE"), os.path.join(out, "LICENSE.txt"))
    shutil.copy(os.path.join(repo, "FORK-CHANGES.md"), os.path.join(out, "FORK-CHANGES.md"))
    pay = os.path.join(out, "payload")
    lines = []
    for root, _, files in os.walk(src):
        for f in sorted(files):
            full = os.path.join(root, f)
            rel = os.path.relpath(full, src).replace(os.sep, "/")
            to = os.path.join(pay, *rel.split("/"))
            os.makedirs(os.path.dirname(to), exist_ok=True)
            shutil.copy(full, to)
            lines.append((rel, mark(open(full, "rb").read(), rel)))
    lines.sort()
    open(os.path.join(pay, "files.txt"), "w", newline="\n").write("".join(f"{h} {r}\n" for r, h in lines))
    names = subprocess.run(["git", "-C", repo, "ls-tree", "-r", "--name-only", BASE, "source/scripts"],
                           check=True, capture_output=True, text=True).stdout.split("\n")
    base = []
    for n in sorted(x for x in names if x.endswith(".luau")):
        data = subprocess.run(["git", "-C", repo, "show", f"{BASE}:{n}"], check=True, capture_output=True).stdout
        rel = n[len("source/scripts/"):]
        base.append(f"{mark(data, rel)} {rel}\n")
    open(os.path.join(pay, "base-1.7.1.txt"), "w", newline="\n").write("".join(base))
    n = 0
    if voices:
        os.makedirs(os.path.join(pay, "voices"))
        for f in sorted(os.listdir(voices)):
            if f.endswith(".wav"):
                shutil.copy(os.path.join(voices, f), os.path.join(pay, "voices"))
                n += 1
    z = zipfile.ZipFile(out + ".zip", "w", zipfile.ZIP_DEFLATED)
    top = os.path.basename(out)
    for root, _, files in os.walk(out):
        for f in sorted(files):
            full = os.path.join(root, f)
            z.write(full, os.path.join(top, os.path.relpath(full, out)))
    z.close()
    print(os.path.basename(out), len(lines), "files,", len(base), "of 1.7.1 known,", n, "voices,", os.path.getsize(out + ".zip") // 1024, "KB")

out = sys.argv[1]
make(os.path.join(out, "VICEHUSTLING-fork-installer"), None)
if len(sys.argv) > 2:
    make(os.path.join(out, "VICEHUSTLING-fork-installer-voices"), sys.argv[2])
