#!/bin/sh
# Optional: rebrand the boot menu (syslinux + GRUB) from "Debian" to "Virtual OS".
# Run once from the project root, BEFORE `lb build`:   sh tools/brand-bootloader.sh
set -e
SRC=/usr/share/live/build/bootloaders
[ -d "$SRC" ] || { echo "live-build not installed ($SRC missing)"; exit 1; }
rm -rf config/bootloaders; mkdir -p config
cp -r "$SRC" config/bootloaders
# text branding
grep -rIl -E 'Debian|DEBIAN' config/bootloaders | xargs -r sed -i -E 's/Debian GNU\/Linux/Virtual OS/g; s/Debian Live/Virtual OS Live/g; s/Debian/Virtual OS/g'
# splash images: replace with logo centred on dark background
python3 - <<'PY'
import glob, os
from PIL import Image
logo = Image.open("config/includes.chroot/usr/share/virtualos/logo-512.png").convert("RGBA")
for p in glob.glob("config/bootloaders/**/splash.png", recursive=True):
    w, h = Image.open(p).size
    bg = Image.new("RGBA", (w, h), (15, 20, 29, 255))
    l = logo.copy(); l.thumbnail((h // 2, h // 2))
    bg.paste(l, ((w - l.width) // 2, (h - l.height) // 2 - h // 10), l)
    bg.convert("RGB").save(p); print("branded", p)
PY
echo "Bootloader templates copied to config/bootloaders and branded."
