; OrcaSlicer change filament G-code from 'Qidi X-Plus 5 0.4 nozzle - UPS Safe'
; (readable copy of change_filament_gcode in the .json next to this file)
; Wrapped in an "if current_extruder != next_extruder" guard: Orca also runs this block right after the start G-code
; for the first tool (e.g. T1 -> T1), which cut, unloaded, reloaded, purged and wiped the filament the start
; G-code had just loaded - see docs/orcaslicer.md#no-tool-change-before-the-first-layer
; Never put curly or square brackets in these comments: Orca parses its template syntax inside comments too.

{if current_extruder != next_extruder}
{if max_layer_z + 3 > max_print_height}
G0 Z{max_print_height} F1200
{else}
G0 Z{max_layer_z + 3} F1200
{endif}
TOOL_CHANGE_START F=[current_extruder] T=[next_extruder]
DISABLE_ALL_SENSOR
M104 S{old_filament_temp - 10}
M106 S255
{if long_retractions_when_cut[previous_extruder]}
G1 E-{retraction_distances_when_cut[previous_extruder]} F{old_filament_e_feedrate}
{else}
G1 E-5 F{old_filament_e_feedrate}
{endif}
M400
CUT_FILAMENT T=[current_extruder]
MOVE_TO_TRASH
M106 P2 S0
UNLOAD_T[current_extruder]
T[next_extruder]
M106 S0
{if nozzle_temperature_range_high[current_extruder] >= nozzle_temperature_range_high[next_extruder]}
M104 S{nozzle_temperature_range_high[current_extruder]}
M109.0 S{(nozzle_temperature_range_high[current_extruder])-25}
{else}
M104 S{nozzle_temperature_range_high[next_extruder]}
M109.0 S{(nozzle_temperature_range_high[next_extruder])-25}
{endif}
{if long_retractions_when_cut[previous_extruder]}
G1 E{retraction_distances_when_cut[previous_extruder]} F{old_filament_e_feedrate}
{endif}
{if flush_length_1 > 1}
; FLUSH_START
G1 E{flush_length_1} F{old_filament_e_feedrate * 0.5}
; FLUSH_END
{endif}
{if flush_length_2 > 1}
; FLUSH_START
G1 E{flush_length_2} F{new_filament_e_feedrate * 0.5}
; FLUSH_END
{endif}
{if flush_length_3 > 1}
; FLUSH_START
G1 E{flush_length_3} F{new_filament_e_feedrate * 0.5}
; FLUSH_END
{endif}
{if flush_length_4 > 1}
; FLUSH_START
G1 E{flush_length_4} F{new_filament_e_feedrate * 0.5}
; FLUSH_END
{endif}
M400
M106 S180
M104 S{new_filament_temp - 10}
G1 E1 F10
M109.1 S{new_filament_temp - 10}
G1 E-4 F1000
G4 P2000
M204 S5000
G1 X109 F8000
G1 X95 F5000
G1 X109 F8000
G1 X95 F5000
G1 X140 F10000
G1 Y319
G1 X110
G4 P2000
G1 Y339 F2000
G1 X123 F6000
G1 X110
G1 X123
G1 X110
G1 X123
G1 X110
G1 X123
G1 X95
G1 Y319 F10000
M104 S[new_filament_temp]
TOOL_CHANGE_END
G1 E{new_retract_length_toolchange} F{new_filament_e_feedrate}
ENABLE_ALL_SENSOR
{endif}
