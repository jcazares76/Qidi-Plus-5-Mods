# OrcaSlicer (`orcaslicer/`)

Moving from QIDI Studio? Start with [qidi-studio-to-orca.md](qidi-studio-to-orca.md) (which Orca build to use,
what to copy and what to change).

## The "UPS Safe" printer profile

[`Qidi X-Plus 5 0.4 nozzle - UPS Safe.json`](../orcaslicer/Qidi%20X-Plus%205%200.4%20nozzle%20-%20UPS%20Safe.json)
is a user printer profile based on Orca's built-in "Qidi X-Plus 5 0.4 nozzle". Its start G-code
([readable copy](../orcaslicer/start-gcode-ups-safe.gcode)) heats **one thing at a time** so the printer's
startup draw stays under ~1000 W (useful on a UPS or a shared circuit):

1. Bed – heat and **wait** for full temperature.
2. Chamber – heat and wait (`M141`/`M191`; instant if the target is 0).
3. Only then the nozzle (via `BOX_PRINT_START` / `EXTRUSION_AND_FLUSH`).

Rated heaters for reference: nozzle 150 W, bed 500 W, chamber 550 W, box heater 245 W.

After the nozzle is at temperature (right after `ENABLE_ALL_SENSOR`), the profile runs `AUTO_BOX_TEMP`, which
heats the QIDI Box automatically for the spools loaded – Orca has no box temperature setting of its own. See
[box-slot-macros.md](box-slot-macros.md#auto_box_temp--box-temperature-during-a-print). It needs the repo's
`box_slots.cfg` on the printer (the dashboard's **Set up slot editing** / **Update macros** installs it).

It also clears skew correction before homing (`SET_SKEW CLEAR=1`) and loads the `default` skew profile
(`SKEW_PROFILE LOAD=default`) after the purge and wipe moves, right before the purge line. It does nothing until
you've calibrated. See [skew-correction.md](skew-correction.md).

It also **hard-codes the slot mapping** at the very top:

```gcode
SAVE_VARIABLE VARIABLE=value_t0 VALUE="'slot0'"
SAVE_VARIABLE VARIABLE=value_t1 VALUE="'slot1'"
SAVE_VARIABLE VARIABLE=value_t2 VALUE="'slot2'"
SAVE_VARIABLE VARIABLE=value_t3 VALUE="'slot3'"
```

So Orca filament 1–4 always feed from box slots 1–4 (left to right), no matter how the print was started.
Order your Orca filament list to match the box. This overrides the slot picker in the dashboard's print dialog.

### End G-code: no ooze, park over the chute

The stock X-Plus 5 end G-code (the same in Orca and QIDI Studio) lifts 3 mm and then runs
`UNLOAD_FILAMENT` **with the hot nozzle still over the print**. The unload reheats the nozzle to the slot's
unload temperature and waits there, goes to the cutter on the left, and only after the whole unload does the
G-code move to the back (X105 Y320). The nozzle is switched off only on the last line, so it oozes over the
print and the bed the whole time, and the head ends up stopped mid-bed at the back, not over the chute.

The profile's end G-code ([readable copy](../orcaslicer/end-gcode-ups-safe.gcode)) does this instead:

1. Retract 3 mm and lift 3 mm, as before; clear skew correction (the cutter, chute and wiper are at the edges).
2. `MOVE_TO_TRASH` **first**, so the head is over the chute before anything can ooze.
3. `UNLOAD_FILAMENT` (cut and pull the filament back into the box), then `M400`.
4. Nozzle off (`M104 S0`), back over the chute, part fan on until the nozzle is below 170 °C
   (`TEMPERATURE_WAIT SENSOR=extruder MAXIMUM=170`).
5. `WIPE_NOZZLE_DROP`: flicks the ooze into the chute and wipes the nozzle on the brush, ending over the chute.
6. Drop the bed for part removal, then `PRINT_END`.

The toolhead stays parked over the chute (X77 Y338). Nothing here needs `box_slots.cfg`.

**QIDI Studio:** paste the same G-code into **Printer settings → Machine G-code → Machine end G-code** (the
file has no Orca-only variables).

### Start G-code: final heat over the chute, wipe, then the purge line

The nozzle waits at 150 °C through the bed mesh and then has to heat to print temperature. The stock profile does
that final heat at the front edge of the bed (`G0 Y-1`), so the nozzle oozes there; the strand curls up, sticks
to the nozzle and gets dragged into the purge line and the first layer (owner's report, 2026-12). The profile now:

1. After the mesh, lifts to Z10 and parks over the chute (`MOVE_TO_TRASH`); the final heat (`M109`),
   `AUTO_BOX_TEMP` and the first tool select all happen there, so whatever oozes drops into the bin.
2. Pushes 8 mm through the nozzle into the chute (refills what oozed out while heating), retracts 1 mm so it stops
   oozing, and runs the part fan for 3 s to stiffen the hanging strand.
3. Wipes with the same strokes as `WIPE_NOZZLE_DROP` (flick into the chute, wipe on the brush), part fan off.
4. Loads the skew profile, goes straight to X140 Y-1, probes there and draws the purge line at Z0.4 from X140 to
   X180 (the first push is 6 mm instead of 5 to take up the 1 mm retract).

The only waits left are the nozzle heat, over the chute, and the 3 s fan dwell before the wipe.

### No tool change before the first layer

Orca runs the change filament G-code once right after the start G-code, even when the "change" is to the tool
that is already loaded (a sliced file shows `TOOL_CHANGE_START F=1 T=1`). The stock block then cuts the filament,
unloads and reloads the same slot, purges, wipes on the brush at the back and only then starts the print –
after the purge stripe has already been drawn. The profile's change filament G-code
([readable copy](../orcaslicer/change-filament-gcode-ups-safe.gcode)) is wrapped in
`{if current_extruder != next_extruder} … {endif}`, so it only runs for real colour changes.

### Import

Copy the `.json` into `%APPDATA%\OrcaSlicer\user\default\machine\` (or use **File → Import → Import Configs**),
restart Orca, then set the printer's address under **Printer settings → Connection** (the address is left
empty in this repo).

## Error: `change_filament_gcode Parsing error at line 90. Expecting tag literal-char`

Orca parses its `{…}` and `[…]` template syntax everywhere in a custom G-code box, comments included. An early
copy of [change-filament-gcode-ups-safe.gcode](../orcaslicer/change-filament-gcode-ups-safe.gcode) mentioned the
`if` guard in its header comment with the braces written out, so pasting the whole file opened a second `if`
that was never closed and the parser hit the end of the text (line 90) still waiting for it. The header no
longer uses brackets. Keep comments in pasted G-code free of `{ } [ ]`.

## Error: `Variable does not exist … [chamber_temperatures]`

```
machine_start_gcode Parsing error at line 19: Variable does not exist
M141 S[chamber_temperatures]
```

QIDI Studio's start G-code uses `[chamber_temperatures]`; OrcaSlicer calls it `[overall_chamber_temperature]`.

- The profile in this repo already uses the Orca name.
- The error still appears when you open a **project saved by QIDI Studio** in Orca: a `.3mf` project carries its
  own copy of the printer settings, which overrides your profile. Fix: in Orca pick your own printer profile in
  the **Printer** dropdown, choose **Discard** for the project's changed settings, slice, and **Save Project**.
- Don't bulk-edit QIDI Studio projects to the Orca name – they would then fail in QIDI Studio.

## Uploading from Orca

In **Send G-code to printer host**, choose storage **gcodes** (the print folder). **config** is the printer's
settings folder – never upload prints there.

Before using **Upload and Print** with the box, check which slot each filament will come from: Orca doesn't
set the mapping, so the printer uses the last `value_t…` values unless your start G-code sets them
(the UPS Safe profile does).
