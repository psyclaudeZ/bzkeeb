# Loaded by dmgbuild from the repository root.
import os
import subprocess

format = "UDZO"
files = ["dist/bzkeeb.app"]
symlinks = {"Applications": "/Applications"}
# Leave room around the 560 × 300 background for Finder's borders and path bar.
window_rect = ((180, 150), (564, 336))
background = ".build/dmg/background.png"
icon_size = 108
text_size = 14
icon_locations = {"bzkeeb.app": (130, 150), "Applications": (430, 150)}


def create_hook(volume, options):
    # Check the copy after Finder metadata has been applied.
    subprocess.run(["codesign", "--verify", "--deep", "--strict",
                    os.path.join(volume, "bzkeeb.app")], check=True)
