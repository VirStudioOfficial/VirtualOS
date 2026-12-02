#!/bin/sh
# Virtual OS - live preview of the ISO config on THIS (dev) machine, no ISO build needed.
# Usage:  cd /path/to/project && sh preview.sh
P="$(cd "$(dirname "$0")" && pwd)/config/includes.chroot"
[ -d "$P" ] || { echo "config/includes.chroot not found next to preview.sh"; exit 1; }

# 1) packages the preview needs (fast if already installed)
sudo apt-get install -y xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin \
    arc-theme breeze-icon-theme gnome-themes-extra adwaita-icon-theme fonts-noto-core fonts-vazirmatn \
    xcape xfce4-taskmanager xfce4-docklike-plugin picom xfce4-xkb-plugin python3-gi gir1.2-gtk-3.0 \
    librsvg2-common zram-tools earlyoom plymouth plymouth-themes \
    || echo "WARNING: package install failed"

# 2) one-time backup of everything this script overwrites in $HOME
BK="$HOME/.virtualos-preview-backup"
if [ ! -d "$BK" ]; then
    mkdir -p "$BK"
    for x in .config/xfce4 .config/gtk-3.0 .config/picom .config/virtualos .face; do
        [ -e "$HOME/$x" ] && { mkdir -p "$BK/$(dirname "$x")"; cp -r "$HOME/$x" "$BK/$x"; }
    done
    echo "Backup saved in $BK"
fi

# 3) stop panel/settings daemons so they do not overwrite the new files
xfce4-panel -q 2>/dev/null
pkill xfce4-panel 2>/dev/null
pkill xfsettingsd 2>/dev/null
pkill xfconfd 2>/dev/null
pkill xcape 2>/dev/null
pkill thunar 2>/dev/null
pkill picom 2>/dev/null
sleep 1

# 4) copy the project files (NOT /etc/os-release, NOT the desktop installer icon)
sudo cp -r "$P/usr/." /usr/
sudo cp -r "$P/etc/xdg/." /etc/xdg/
sudo mkdir -p /etc/gtk-3.0
sudo cp -r "$P/etc/gtk-3.0/." /etc/gtk-3.0/
sudo mkdir -p /etc/virtualos
sudo cp -r "$P/etc/virtualos/." /etc/virtualos/
[ -f /etc/lightdm/lightdm-gtk-greeter.conf.orig ] || sudo cp /etc/lightdm/lightdm-gtk-greeter.conf /etc/lightdm/lightdm-gtk-greeter.conf.orig 2>/dev/null
sudo cp -r "$P/etc/lightdm/." /etc/lightdm/
sudo cp -r "$P/etc/default/." /etc/default/ 2>/dev/null
sudo cp -r "$P/etc/sysctl.d/." /etc/sysctl.d/ 2>/dev/null
sudo mkdir -p /etc/systemd/journald.conf.d
sudo cp -r "$P/etc/systemd/journald.conf.d/." /etc/systemd/journald.conf.d/ 2>/dev/null
sudo sysctl --system >/dev/null 2>&1
sudo mkdir -p /etc/default/grub.d
sudo cp -r "$P/etc/default/grub.d/." /etc/default/grub.d/ 2>/dev/null
sudo plymouth-set-default-theme -R virtualos >/dev/null 2>&1 || true
sudo update-grub >/dev/null 2>&1 || true

sudo systemctl enable --now fstrim.timer zramswap.service earlyoom.service >/dev/null 2>&1
sudo systemctl restart systemd-journald >/dev/null 2>&1

mkdir -p "$HOME/.config" "$HOME/Templates"
cp -r "$P/etc/skel/.config/." "$HOME/.config/"
cp -r "$P/etc/skel/Templates/." "$HOME/Templates/" 2>/dev/null
cp "$P/etc/skel/.face" "$HOME/.face" 2>/dev/null
sudo chmod +x /usr/local/bin/virtualos-* /usr/local/bin/xfce4-taskmanager 2>/dev/null
# hide clutter apps (same list the ISO hook uses; reverted by reinstalling the package or editing the .desktop)
if [ -f "$P/usr/share/virtualos/hidden-apps.list" ]; then
    mkdir -p "$HOME/.local/share/applications"
    while read -r f; do
        [ -n "$f" ] && printf '[Desktop Entry]\nType=Application\nName=Hidden\nNoDisplay=true\nHidden=true\n' > "$HOME/.local/share/applications/$f"
    done < "$P/usr/share/virtualos/hidden-apps.list"
fi
sudo gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1

# 5) restart the desktop pieces and apply xfdesktop menu setting live
nohup xfsettingsd >/dev/null 2>&1 &
nohup xfce4-panel >/dev/null 2>&1 &
xfconf-query -c xsettings -p /Gtk/CursorThemeName -n -t string -s 'VirtualOS-Cursors' 2>/dev/null
xfconf-query -c xsettings -p /Gtk/CursorThemeSize -n -t int -s 24 2>/dev/null
xfconf-query -c xfwm4 -p /general/use_compositing -n -t bool -s false 2>/dev/null
xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Primary><Shift>Escape' -n -t string -s 'virtualos-taskmanager' 2>/dev/null
nohup xfwm4 --replace >/dev/null 2>&1 &
sleep 1
/usr/local/bin/virtualos-picom
nohup xcape -e 'Super_L=Control_L|Shift_L|F12' >/dev/null 2>&1 &
sleep 2
xfconf-query -c xfce4-desktop -p /desktop-menu/show -n -t bool -s false 2>/dev/null
xfdesktop --quit 2>/dev/null
nohup xfdesktop >/dev/null 2>&1 &
for f in /usr/share/backgrounds/xfce/xfce-shapes.svg /usr/share/backgrounds/xfce/xfce-verticals.png /usr/share/backgrounds/xfce/xfce-teal.jpg; do
    if [ -e "$f" ] && [ ! -L "$f" ]; then
        [ -e "$f.orig" ] || sudo cp "$f" "$f.orig" 2>/dev/null
        sudo ln -sf /usr/share/backgrounds/virtualos/default.svg "$f"
    fi
done
/usr/local/bin/virtualos-wallpaper >/dev/null 2>&1 &
/usr/local/bin/virtualos-theme >/dev/null 2>&1
echo "Done. Close and reopen the terminal for Ctrl+V. To see the new login screen: Log out."
echo "To restore your old settings: copy files back from $BK"
