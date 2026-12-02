# Skew correction (squares and leaning towers)

Klipper's built-in `[skew_correction]` module corrects a frame that isn't perfectly square, in software:

- **XY skew**: X and Y aren't exactly 90° apart. Squares print as slight parallelograms, the two diagonals of a
  square part measure differently, and holes don't line up across a large part.
- **XZ / YZ skew**: Z isn't square to X or Y. Tall prints lean more and more as they get taller. (A sudden step
  partway up is a layer shift instead, which this won't fix.)

Tested on a QIDI Plus 5 (Nov–Dec 2026): QIDI's Klipper includes the module, and XY + XZ skew of about 0.1° each
was measured, corrected and confirmed with a check print. Details are in the
[machine notes](machine-notes.md#motion-probe-and-calibration).

> **Mechanics first.** On a CoreXY like the Plus 5, XY skew usually comes from the two belts having different
> tension or the gantry being slightly out of square. If one belt is clearly looser, fix that first. On this
> printer `z_tilt` only levels the bed left to right, because the two Z motors are at the left and right, so a
> slight front-to-back bed tilt shows up as YZ lean. Software correction takes care of what's left. You measure
> against the bed surface, so that tilt is included.

## 1. Turn the module on

Add one line to `printer.cfg` (anywhere outside the `#*#` block at the end; this repo puts it after `[printer]`):

```ini
[skew_correction]               # XY skew correction - see docs/skew-correction.md
```

Save, then `RESTART`, then run `GET_CURRENT_SKEW` in the console. It should answer with 0.00 degrees for XY, XZ and
YZ. On its own the line changes nothing: no correction is applied until a profile is loaded.

QIDI's version of the module is older and has no status object. Moonraker and Fluidd don't list it, so check with
`GET_CURRENT_SKEW` instead.

## 2. Print the calibration model

Use the all-planes model linked from Klipper's docs:
[thingiverse.com/thing:2972743](https://www.thingiverse.com/thing:2972743/files), file **`SKEW-new-100.STL`**. That's the
newer, easier-to-print version of `SKEW_100mm.STL`; the 100 mm size measures twice as precisely as the 50 mm one. It's
three 100 mm squares with clipped corners in one print: a flat base (XY) and two upright walls (XZ and YZ).

1. Run `SET_SKEW CLEAR=1`. This repo's Orca profile also clears it at the start of every print.
2. Slice it **without rotating or scaling it**, in the middle of the bed. The print is marked **A**, **X** and **Y**: A is
   the shared corner and goes toward the front-left (X0 Y0), and X / Y mark the edges that must run along the
   printer's X and Y axes. If the model is rotated, the XZ and YZ results get mixed up.
3. Use your usual material and settings (0.2 mm layers), at moderate outer-wall speed with the part-cooling fan on,
   so the tips are crisp. Orca's *Precise wall* and *Precise Z height* don't matter here.
4. Let it cool on the bed before taking it off.

## 3. Measure

The corners follow Marlin's skew diagram (the model's author uses it): **D** is at the far end of the first axis,
**B** at the far end of the second, and **C** is opposite A. The tall centre peak above A is B for both walls.

| Square | A | D | B | C |
|---|---|---|---|---|
| **XY** (flat base) | the A corner | far end of the X edge | far end of the Y edge | the corner opposite A |
| **XZ** (wall along X) | bottom tip at A | bottom tip at the far end of the X wall | top of the centre peak | top of the far end of the X wall |
| **YZ** (wall along Y) | bottom tip at A | bottom tip at the far end of the Y wall | top of the centre peak | top of the far end of the Y wall |

On each square, with calipers (each twice, averaged, to 0.01 mm):

- **AC** and **BD**: the two diagonals, **tip to tip** between the small flats at the corners.
- **AD**: the straight edge from A to D, **wall to wall**, *without* the corner nubs. The nubs stick out about
  2.5 mm past each corner, so measuring over them gives about 105 mm instead of about 100. AD barely affects the
  result (a 5 mm error moved it by about 0.0005°), but it should be about the average diagonal ÷ √2.

What to expect: diagonals near 141 mm, AD near 99.7–99.8 mm (PLA shrinks a little), and a few tenths of a mm
difference between AC and BD on a skewed square. A difference of 0.25 mm is about 0.1°, which is about 0.27 mm of
lean over 150 mm.

## 4. Enter and save

In the console, with the printer idle (example numbers):

```
SET_SKEW XY=140.93,141.18,99.79 XZ=140.96,141.24,99.80    ; each is AC,BD,AD
GET_CURRENT_SKEW
SKEW_PROFILE SAVE=default
SAVE_CONFIG                                               ; writes printer.cfg and restarts Klipper
```

`GET_CURRENT_SKEW` shows each plane in degrees, usually well under 0.5°. **Leave out a plane whose AC and BD are
within about 0.05 mm** (about ±0.02°): that's caliper noise, and "correcting" it only adds error. `SET_SKEW` only
changes the planes you give it.

The profile goes into the auto-saved `#*#` block at the end of `printer.cfg` as `[skew_correction default]` (with
`xy_skew`, `xz_skew`, `yz_skew` in radians). `SAVE_CONFIG` also writes anything else that's pending, usually the
`bed_mesh kamp` profile that QIDI's adaptive mesh leaves after each print. That's normal.

## 5. Use it in prints

Klipper never loads a skew profile by itself: after a restart `GET_CURRENT_SKEW` reads 0. The print has to load it
**after** homing, purging and nozzle wiping, because those moves run at the very edge of the bed and the correction
could push them past the axis limits.

- **This repo's OrcaSlicer profile** does this. It runs `SET_SKEW CLEAR=1` before `G28` and
  `SKEW_PROFILE LOAD=default` right before the purge line. Re-import it if your copy is older. Before a profile is
  saved, the load only prints `Load failed, unknown profile [default]` and the print carries on.
- **Other slicer profiles (QIDI Studio, stock Orca):** add the same two lines in the same places, meaning
  `SET_SKEW CLEAR=1` at the top and `SKEW_PROFILE LOAD=default` after the last wipe or probing move, before the
  first extrusion. Prints that don't load the profile come out uncorrected.

To check that a print used it, run `GET_CURRENT_SKEW` after the print. The profile stays loaded until the next print
clears it or Klipper restarts. If you jog to the edge of the bed in the meantime and get `Move out of range`, run
`SET_SKEW CLEAR=1`.

How much it moves: X shifts by Y × tan(XY skew) and by Z × tan(XZ skew); Y shifts by Z × tan(YZ skew). At 0.1° that's
about 0.5 mm at 300 mm. Keep parts a few mm from the left and right edges of the bed.

## 6. Check it

Reprint the same model with the same settings (sliced with the profile above) and measure it the same way.
On every corrected square, **AC and BD should now be within about 0.05 mm of each other**.
`CALC_MEASURED_SKEW AC=<ac> BD=<bd> AD=<ad>` gives the remaining skew in degrees, which should be about 0.

| What you see on a corrected square | Meaning | Fix |
|---|---|---|
| AC and BD within ~0.05 mm | Done | – |
| Same difference as before, but about **double** | The correction went the wrong way (corners read the wrong way round) | Re-run `SET_SKEW` for that plane with the original AC and BD swapped, then save |
| Same direction, smaller | Partly corrected (usually a measuring slip) | Re-measure the first print; or `SET_SKEW CLEAR=1`, print again and repeat steps 3–4 |
| Difference now the other way round | Overcorrected | Same as above |

## Other ways to measure

- **XY only:** the flat square YACS, [thingiverse.com/thing:2563185](https://www.thingiverse.com/thing:2563185/files),
  file `YACS.stl`, with corners A–D labelled on the part and A toward X0 Y0. Measure it as above and run
  `SET_SKEW XY=AC,BD,AD`.
- **A tall tower:** print a 20 × 20 × 150 mm box (vase mode is fine), stand it on a flat surface and measure how far the
  top has moved from the bottom with a machinist's square and feeler gauges, in X and in Y. Check which way +X and +Y
  are by jogging in Fluidd (usually +X = right, +Y = back). For each axis, `s = lean / sqrt(lean² + height²)`, with
  lean **positive if the top leans toward +X** (or +Y). Then `AC = 100 × sqrt(2 × (1 + s))`, `BD = 100 × sqrt(2 × (1 − s))`,
  and run `SET_SKEW XZ=<AC>,<BD>,100` (lean in X) or `YZ=…` (lean in Y). Example: 0.4 mm toward +X over 150 mm gives
  `SET_SKEW XZ=141.6098,141.2327,100` (0.15°). This works because Klipper commands X as `x − z × xz_skew`, so a positive
  value pulls the top back toward −X.

## Undo

`SKEW_PROFILE REMOVE=default`, then `SAVE_CONFIG`, and remove the `[skew_correction]` line. The `SKEW_PROFILE`
and `SET_SKEW` lines in the start G-code then do nothing, because QIDI's Klipper ignores unknown commands silently.

## After a QIDI firmware update

Updates replace `printer.cfg`. The old copy is kept as `printer-<date>.cfg`. Re-add the `[skew_correction]` line,
and copy the `[skew_correction default]` section from the old file's `#*#` block into the new one (or measure again).
