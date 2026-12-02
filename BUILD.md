# Building Virtual OS
```
sudo apt install live-build
sudo lb clean --purge        # remove old generated files
lb config                    # regenerates config/{binary,chroot,common,...} from auto/config
# optional: sh tools/brand-bootloader.sh   (needs python3-pil)
sudo lb build 2>&1 | tee build.log
```
Preview the desktop on your dev machine without building: `sh preview.sh`
(backs up your settings to ~/.virtualos-preview-backup first).
