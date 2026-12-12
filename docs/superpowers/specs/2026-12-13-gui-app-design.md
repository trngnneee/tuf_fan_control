# tuf-fan-control GUI app — short design

## Intent
A desktop window (GNOME) next to the existing `tfc` terminal dashboard: see
temperatures and fans live as charts, and change fan settings with buttons.
`tfc` (TUI, CLI, daemon, services) stays exactly as it is.

## Goals / non-goals
- Goals: live view (CPU/GPU temp, per-core temps, fan RPM, profile, AC),
  charts of the last few minutes, controls equal to the TUI (profile, boost,
  auto on/off, thresholds, save as default). Listed in the GNOME app grid.
- Non-goals (user decided): no data saved to disk, no top-bar/panel item,
  no tray icon.
- Anti-goals: changing `tfc` behaviour; importing GTK on the TUI / daemon /
  `apply` paths (they run as root under systemd without a display).

## Approaches considered
1. **GTK4 + libadwaita in Python** — picked. Already installed on the
   machine (Ubuntu 26.04, GNOME 50, Wayland), reuses `Hardware` from `tfc`,
   native look, polkit password dialog for root actions. Charts drawn by hand
   with Cairo.
2. Local web dashboard — not a real app, needs a root server on a port for
   the boost/auto buttons.
3. Electron/Tauri — heavy dependencies, second language for the hardware
   logic.

## Design
- New file `src/tuf-fan-control-gui` (Python). Loads the `tfc` script from
  its own directory with `importlib.machinery.SourceFileLoader` and reuses
  `Hardware`, `load_config`, `PROFILES`, `CONFIG_PATH`, `MODEL_PATH`, `read`.
  `src/tuf-fan-control` is not modified.
- Window layout (Adw.ApplicationWindow, follows system light/dark):
  ```
  ┌─ TUF Fan Control ──────────────────── FX506HCB · AC ─┐
  │  CPU 72°C ██████████░░░░      GPU 65°C ███████░░░░   │
  │  Cores  ▂▃▅▃▂▃▄▅                                     │
  │ ┌ Temperature · 5 min ─────────────────────────────┐ │
  │ │  — CPU  — GPU   - - perf 80° / boost 92° lines   │ │
  │ └──────────────────────────────────────────────────┘ │
  │ ┌ Fans · 5 min ────────────────────────────────────┐ │
  │ │  — CPU 3200 rpm  — GPU 3400 rpm                  │ │
  │ └──────────────────────────────────────────────────┘ │
  │  Profile       [ Quiet | Balanced | Performance ]    │
  │  Full speed    [switch]                              │
  │  Auto control  [switch]                              │
  │    Perf at [80]°C  Boost at [92]°C  Hysteresis [8]°  │
  │                                [ Save as default ]   │
  └──────────────────────────────────────────────────────┘
  ```
- Sampling: a background thread reads sensors every 1 s and hands the sample
  to the UI with `GLib.idle_add` (so `nvidia-smi` inside `gpu_temp()` never
  stalls the window). History is an in-memory deque of 300 samples (5 min),
  lost on close.
- Controls mirror the TUI:
  - Profile: `hw.set_profile` (through power-profiles-daemon, no root);
    fall back to the privileged `profile <name>` command on failure.
  - Boost: privileged `boost on|off --no-save`.
  - Auto: privileged `auto on|off`, then reload config.
  - Thresholds: edited in memory with the TUI's clamps (perf 50–100,
    boost 50–105, hysteresis 2–20, boost ≥ perf); "Save as default" runs the
    privileged `save <profile> <on|off> <perf> <boost> <hyst>`.
- Privileged commands: `pkexec <absolute path of tuf-fan-control> …`, run
  with `Gio.Subprocess` async so the window stays responsive while the
  password dialog is up. Exit 126/127 = user dismissed → "cancelled" toast,
  not an error. Results shown as `Adw.Toast`.
- Polkit policy (`install/io.github.tuffancontrol.policy`) for
  `/usr/local/bin/tuf-fan-control` with `auth_admin_keep`, so the password is
  remembered for a few minutes like `sudo` in the TUI (otherwise every click
  asks). Running from `src/` still works, it just asks every time.
- Desktop entry `install/io.github.tuffancontrol.TufFanControl.desktop`;
  the app id matches its basename so Wayland shows the right icon/grouping.
- App icon (added by user request): `install/io.github.tuffancontrol.TufFanControl.svg`
  (GNOME-style fan on a rounded tile), installed to
  `/usr/local/share/icons/hicolor/scalable/apps/`, named after the app id.
- `install.sh` / `uninstall.sh` install/remove the GUI, desktop entry and
  policy. README gets the GUI in Features, Usage and Files.

## Proof
- Assert-based self-check for the chart value→pixel scaling.
- Launch from `src/`: no warnings, charts move, profile switch works,
  boost asks for password and the window stays responsive.
- `tfc status` and the auto daemon still work (no `gi` import on those paths).

## Calls made by Claude (veto any)
- UI text in English, matching `tfc`.
- 5-minute chart window, 1 s refresh.
- `auth_admin_keep` polkit policy (password remembered briefly, never
  skipped).
