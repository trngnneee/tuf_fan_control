# tuf-fan-control

Fan control and live terminal dashboard for the **ASUS TUF Gaming F15
(FX506HC / FX506HCB)** on Linux.

> **Based on [asus-fan-control](https://github.com/dominiksalvet/asus-fan-control)
> by Dominik Salvet.**
> This project started as a fork/adaptation of asus-fan-control (AFC) and keeps
> its spirit: a small, dependency-free tool that sets fan behaviour based on
> temperature, stores your choice, and re-applies it at boot. The hardware
> backend was rewritten for newer TUF laptops and an interactive TUI was added.
> The original is MIT licensed; its license is kept in
> [`LICENSE.upstream`](LICENSE.upstream). All credit for the original idea and
> design goes to Dominik Salvet and the AFC contributors.

```
  TUF FAN CONTROL                           ASUS TUF Gaming F15 FX506HCB  ⚡ AC  00:20:34
 ╭─ Temperatures ───────────────────────────────────────────────────────────────────────╮
 │ CPU   56.0°C  ██████████████████████████···········································  │
 │ GPU    sleep  dGPU in power-saving (not woken)                                       │
 │ cores  52  54  53  53  55  54                                                        │
 │ hist                                                                     ▂▃▄▄▃▂▂▃▄   │
 ╰──────────────────────────────────────────────────────────────────────────────────────╯
 ╭─ Fans ───────────────────────────────────────────────────────────────────────────────╮
 │ ◑ CPU   2300 rpm  ███████████████████▏·········································· │
 │ ◑ GPU   2300 rpm  ███████████████████▏·········································· │
 ╰──────────────────────────────────────────────────────────────────────────────────────╯
 ╭─ Controls  ↑↓ select · ←→/enter change ──────────────────────────────────────────────╮
 │ ▶ Fan profile        ◌ quiet  [◍ balanced]  ● performance                            │
 │   Full-speed boost   ○ off  firmware auto                                            │
 │   Auto control       ○ off   ≥80° perf · ≥92° boost                                  │
 │     Performance at   ◂ 80°C ▸                                                        │
 │     Boost at         ◂ 92°C ▸                                                        │
 │     Hysteresis       ◂ 8°C ▸                                                         │
 │   Save as default    boot: balanced, boost off                                       │
 │   Quit                                                                               │
 ╰──────────────────────────────────────────────────────────────────────────────────────╯
```

## Relationship to asus-fan-control

| | asus-fan-control (original) | tuf-fan-control (this) |
|---|---|---|
| Target | Older ASUS laptops (UX, GL, early TUF FX505…) | TUF F15 FX506HC/FX506HCB (2021) |
| Mechanism | Writes 8 fan temperature thresholds to the EC via `acpi_call` (`\_SB.PCI0.LPCB.EC0.WRAM`) | Uses the mainline `asus-nb-wmi` kernel driver: `platform_profile` + hwmon `pwm1_enable` |
| Extra kernel module | `acpi_call` (out of tree, DKMS) | none |
| Temperature thresholds | Done by the EC firmware | Done by a userspace daemon (*auto control*) with hysteresis |
| Persist + apply at boot | `/etc/asus-fan-control/temps` + systemd | `/etc/tuf-fan-control/config.json` + systemd (boot and resume) |
| Interface | CLI (`set-temps`, `get-temps`, `model-info`) | CLI with similar commands + curses dashboard |
| Language | POSIX sh | Python 3 (stdlib only) |

**Why not just use the original?** The FX506HC doesn't load `acpi_call`, and
the EC register layout AFC writes to is only known for older models. Writing
to it blindly could be unsafe. The kernel already exposes what this laptop's
firmware supports, so this version uses that instead.

## Features

- **Fan profile**: quiet / balanced / performance (same as **Fn+F5**). Goes
  through power-profiles-daemon when it is running, so no root is needed.
- **Full-speed boost**: forces both fans to maximum (`pwm1_enable = 0`).
- **Auto control**: the spirit of AFC's temperature thresholds. A small daemon
  switches to `performance` at ≥ 80 °C and full-speed fans at ≥ 92 °C, then
  steps back down only after cooling by the hysteresis (8 °C). All three are
  adjustable.
- **Live dashboard**: CPU package and per-core temps, temperature history
  sparkline, CPU/GPU fan RPM, AC/battery state.
- **Battery-friendly GPU readout**: the NVIDIA dGPU temperature is only read
  when the GPU is already awake. `nvidia-smi` would otherwise wake it from
  power-saving.
- **Persisted settings**, re-applied at boot and after suspend/hibernate.

## Requirements

- ASUS TUF F15 FX506HC / FX506HCB (other asus-wmi laptops with
  `platform_profile` and an `asus` hwmon may work too)
- Linux with the `asus_nb_wmi` module loaded (mainline)
- Python 3, systemd
- Optional: `power-profiles-daemon`, `nvidia-smi`, GTK 4 + libadwaita (desktop app)

## Install

```sh
sudo ./install.sh      # /usr/local/bin/tuf-fan-control (+ `tfc` alias), the desktop app and the boot/resume service
sudo ./uninstall.sh    # removes everything except /etc/tuf-fan-control
```

## Usage

```sh
tfc                            # interactive dashboard
tfc status [--json]            # temperatures, fans, mode
tfc profile [quiet|balanced|performance]
sudo tfc boost on|off          # full-speed fans
sudo tfc auto on|off           # temperature driven daemon
sudo tfc apply                 # apply stored config (used by systemd)
tfc model-info | help | about
```

### Dashboard keys

| Key | Action |
|---|---|
| `↑` `↓` / `j` `k` | select item |
| `←` `→` / `h` `l` / Enter | change selected item |
| `1` `2` `3` | quiet / balanced / performance |
| `b` | toggle full-speed boost |
| `a` | toggle auto control |
| `s` | save current setup as boot default |
| `q` | quit |

When an action needs root, the dashboard steps aside for the sudo password
prompt and then comes back.

### Desktop app

Open **TUF Fan Control** from the app grid (or run `tuf-fan-control-gui`) for a
GNOME window with live temperature and fan charts (last 5 minutes, not stored),
per-core CPU temperatures and the same controls as the dashboard. Actions that
need root ask for your password through the system dialog; it is remembered for
a few minutes. Needs GTK 4 and libadwaita (preinstalled on Ubuntu GNOME).

## Files

```
src/tuf-fan-control                    the tool (single Python file)
src/tuf-fan-control-gui                desktop app (GTK 4 / libadwaita)
install/io.github.tuffancontrol.*      app launcher, icon and polkit rule
install/tuf-fan-control.service        applies saved config at boot/resume
install/tuf-fan-control-auto.service   auto control daemon
install.sh / uninstall.sh
/etc/tuf-fan-control/config.json       stored settings (created on first save)
```

## Credits & license

- Original project: [dominiksalvet/asus-fan-control](https://github.com/dominiksalvet/asus-fan-control),
  Copyright 2017-2026 Dominik Salvet, MIT License (see `LICENSE.upstream`).
- Kernel interfaces: Linux `asus-wmi` / `asus-nb-wmi` driver maintainers.

If you own an older ASUS laptop that is listed in AFC's model database, use
the original asus-fan-control. It gives finer control (8 custom thresholds)
than the firmware profiles available on newer TUF models.
