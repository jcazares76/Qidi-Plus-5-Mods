; OrcaSlicer machine end G-code from 'Qidi X-Plus 5 0.4 nozzle - UPS Safe'
; (readable copy of machine_end_gcode in the .json next to this file; also works pasted into QIDI Studio)
; Replaces the stock end G-code, which runs UNLOAD_FILAMENT with the hot nozzle still over the print and only
; turns the nozzle off at the very end - see docs/orcaslicer.md#end-g-code-no-ooze-park-over-the-chute

SET_PRINT_MAIN_STATUS MAIN_STATUS=print_end
DISABLE_BOX_HEATER
M141 S0
M140 S0
DISABLE_ALL_SENSOR
; Retract and lift straight up off the part
G1 E-3 F1800
{if max_layer_z + 3 > max_print_height}
G0 Z{max_print_height} F600
{else}
G0 Z{max_layer_z + 3} F600
{endif}
; Skew correction off: the cutter, chute and wiper are at the frame edges - see docs/skew-correction.md
SET_SKEW CLEAR=1
; Go to the chute right away, so anything that oozes from here on drops into the bin, not onto the print
MOVE_TO_TRASH
M400
; Cut and pull the filament back into the box (it may reheat the nozzle and visit the cutter)
UNLOAD_FILAMENT T=[current_extruder]
M400
; Nozzle off, back over the chute, part fan on it until it's below 170 C (stops oozing)
M104 S0
MOVE_TO_TRASH
M106 S255
TEMPERATURE_WAIT SENSOR=extruder MAXIMUM=170
; Flick the ooze into the chute and wipe the nozzle on the brush; ends parked over the chute
WIPE_NOZZLE_DROP
M106 S0
M400
; Drop the bed for part removal (the toolhead stays parked over the chute)
{if max_layer_z < max_print_height / 2}G1 Z{max_print_height / 2 + 10} F600{else}G1 Z{min(max_print_height, max_layer_z + 3)} F600{endif}
PRINT_END
