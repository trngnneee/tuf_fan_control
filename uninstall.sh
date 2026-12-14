#!/bin/sh
[ "$(id -u)" -eq 0 ] || { echo 'root permissions needed'; exit 1; }
systemctl disable --now tuf-fan-control.service tuf-fan-control-auto.service 2>/dev/null
/usr/local/bin/tuf-fan-control boost off --no-save 2>/dev/null
rm -f /usr/local/bin/tuf-fan-control /usr/local/bin/tfc \
      /usr/local/bin/tuf-fan-control-gui \
      /usr/local/share/applications/io.github.tuffancontrol.TufFanControl.desktop \
      /usr/local/share/icons/hicolor/scalable/apps/io.github.tuffancontrol.TufFanControl.svg \
      /usr/share/polkit-1/actions/io.github.tuffancontrol.TufFanControl.policy \
      /etc/systemd/system/tuf-fan-control.service \
      /etc/systemd/system/tuf-fan-control-auto.service
touch -c /usr/local/share/icons/hicolor
systemctl daemon-reload
echo 'removed (config kept in /etc/tuf-fan-control)'
