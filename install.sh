#!/bin/sh
# install tuf-fan-control (run as root)
set -e
[ "$(id -u)" -eq 0 ] || { echo 'root permissions needed'; exit 1; }
cd "$(dirname "$0")"
install -Dm755 src/tuf-fan-control /usr/local/bin/tuf-fan-control
ln -sf /usr/local/bin/tuf-fan-control /usr/local/bin/tfc
install -Dm755 src/tuf-fan-control-gui /usr/local/bin/tuf-fan-control-gui
install -Dm644 install/io.github.tuffancontrol.TufFanControl.desktop /usr/local/share/applications/io.github.tuffancontrol.TufFanControl.desktop
install -Dm644 install/io.github.tuffancontrol.TufFanControl.svg /usr/local/share/icons/hicolor/scalable/apps/io.github.tuffancontrol.TufFanControl.svg
# icon caches only recheck the theme root mtime; bump it so GNOME Shell drops the old icon
touch /usr/local/share/icons/hicolor
install -Dm644 install/io.github.tuffancontrol.TufFanControl.policy /usr/share/polkit-1/actions/io.github.tuffancontrol.TufFanControl.policy
install -Dm644 install/tuf-fan-control.service /etc/systemd/system/tuf-fan-control.service
install -Dm644 install/tuf-fan-control-auto.service /etc/systemd/system/tuf-fan-control-auto.service
systemctl daemon-reload
systemctl enable tuf-fan-control.service
[ -f /etc/tuf-fan-control/config.json ] || /usr/local/bin/tuf-fan-control profile "$(cat /sys/firmware/acpi/platform_profile)"
echo 'installed: run "tfc" for the dashboard, or open "TUF Fan Control" from the app grid'
