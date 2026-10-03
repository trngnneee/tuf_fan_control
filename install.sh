#!/bin/sh
# install tuf-fan-control (run as root)
set -e
[ "$(id -u)" -eq 0 ] || { echo 'root permissions needed'; exit 1; }
cd "$(dirname "$0")"
install -Dm755 src/tuf-fan-control /usr/local/bin/tuf-fan-control
ln -sf /usr/local/bin/tuf-fan-control /usr/local/bin/tfc
install -Dm644 install/tuf-fan-control.service /etc/systemd/system/tuf-fan-control.service
install -Dm644 install/tuf-fan-control-auto.service /etc/systemd/system/tuf-fan-control-auto.service
systemctl daemon-reload
systemctl enable tuf-fan-control.service
[ -f /etc/tuf-fan-control/config.json ] || /usr/local/bin/tuf-fan-control profile "$(cat /sys/firmware/acpi/platform_profile)"
echo 'installed: run "tfc" for the dashboard'
