# QIDI Plus 5 Mods

Configuration changes, a local web dashboard, and notes for the **QIDI Plus 5** with the **QIDI Box**
(multi-material unit), running QIDI's Klipper + Moonraker firmware.

Why this exists: on current QIDI firmware the box stores each slot's filament as a QIDI filament ID
(e.g. `QFA00`) and a hex color. QIDI's bundled Fluidd still expects the old numbered format, so its
Control Box panel shows `?` for every slot, can't map filaments to slots when printing, and its
dropdowns write values the firmware treats as "not set". This repo works around that without
touching QIDI's own files.

## What's here

| Folder | What it is |
|---|---|
| [`printer/box_slots.cfg`](printer/box_slots.cfg) | Klipper macros to set/list box slot filament and color (`SET_SLOT_FILAMENT`, `LIST_SLOT_FILAMENTS`, `LIST_FILAMENT_TYPES`) |
| [`printer/printer.cfg`](printer/printer.cfg) | QIDI's `printer.cfg` with the added lines (`[include box_slots.cfg]` after `[include box.cfg]`, and the optional `[skew_correction]`), for reference. The printer's auto-saved calibration section is left out |
| [`printer/original/printer.cfg`](printer/original/printer.cfg) | QIDI's stock `printer.cfg` without any mods, for comparison and undo (same calibration section left out) |
| [`dashboard/`](dashboard) | A Fluidd-style dashboard that runs from your PC: status, thermals, control box (slot editor, load/unload/eject, dryer), camera, console, fans/outputs, jobs. Built app in `dashboard/app/` |
| [`angular/`](angular) | Angular 22 source of the dashboard (build output goes to `dashboard/app/`) |
| [`orcaslicer/`](orcaslicer) | An OrcaSlicer printer profile with a "UPS safe" start G-code (heats one thing at a time to keep startup draw under ~1000 W) and an end G-code that parks over the chute instead of oozing on the print |
| [`scripts/package.ps1`](scripts/package.ps1), [`.github/workflows/release.yml`](.github/workflows/release.yml) | Build the download-and-run zip; GitHub publishes it on each version tag (see [docs/releasing.md](docs/releasing.md)) |
| [`docs/`](docs) | Install steps and everything learned about how the box and firmware work |

## Just want the dashboard? (no technical knowledge needed)

1. Go to the [**Releases** page](https://github.com/jcazares76/Qidi-Plus-5-Mods/releases) and download
   `QIDI-Plus-5-Dashboard-v<version>.zip`.
2. Unzip it and double-click **`Open Dashboard.bat`**.
3. Click **Find my printer**, then **Connect**.
4. First time only: in the Control Box panel click **Set up slot editing** (it backs up your printer settings first).

Step-by-step instructions are in `README-FIRST.txt` inside the zip. Windows 10/11, printer on the same network.

## Quick start (from the repo)

1. **Run the dashboard** – double-click `dashboard/Open Dashboard.bat`, click **Find my printer**.
   See [docs/dashboard.md](docs/dashboard.md).
2. **Install the macros** – one click in the dashboard (**Set up slot editing**), or by hand: see
   [docs/install.md](docs/install.md). One new file plus one `[include]` line in `printer.cfg`.
3. **OrcaSlicer (optional)** – import the profile in `orcaslicer/`. See [docs/orcaslicer.md](docs/orcaslicer.md).

## Docs

- [Install / undo](docs/install.md)
- [Box slot macros](docs/box-slot-macros.md)
- [Dashboard](docs/dashboard.md)
- [OrcaSlicer profile and gotchas](docs/orcaslicer.md)
- [Migrating from QIDI Studio to OrcaSlicer](docs/qidi-studio-to-orca.md)
- [Skew correction](docs/skew-correction.md) – fix parts that print as parallelograms and tall prints that lean
- [Machine notes: everything specific to the QIDI Plus 5 + QIDI Box](docs/machine-notes.md) – start here if you pick up this project

## Tested with

- QIDI Plus 5 with one QIDI Box, QIDI's Fluidd v1.30.5, Moonraker on port 7125 (Linux user `qidi`)
- OrcaSlicer 2.5.0-dev, QIDI Studio 2.07
- Windows 11 for the dashboard launcher (the page itself works in any modern browser)

Use at your own risk. Keep a backup of your printer's config folder before changing anything.
