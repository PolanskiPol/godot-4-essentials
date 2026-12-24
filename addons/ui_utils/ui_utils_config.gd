## Values of the effects and sounds of UIUtils. The plugin creates the one of the game in UIUtils.CONFIG_PATH
class_name UIUtilsConfig
extends Resource

@export_group("Sounds")
## Audio bus of the sounds, Master if it doesn't exist
@export var sfx_bus : StringName = &"SFX"
## Pitch of the play_sfx_pitched sounds, a random one between both
@export_range(0.01, 4.0, 0.01, "or_greater") var pitch_min : float = 0.88
@export_range(0.01, 4.0, 0.01, "or_greater") var pitch_max : float = 1.12

@export_group("Expand and contract")
@export_range(0.0, 3.0, 0.01, "or_greater") var expand_scale : float = 1.15
@export_range(0.0, 3.0, 0.01, "or_greater") var contract_scale : float = 0.85
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var scale_duration : float = 0.2

@export_group("Shake")
## Pixels the first swing of a shake of strength 1 goes to the side
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:px") var shake_distance : float = 10.0
@export_range(0.01, 1.0, 0.01, "or_greater", "suffix:s") var shake_swing_duration : float = 0.05
## Swings of a shake, more when its strength is above 1
@export_range(1, 20, 1, "or_greater") var shake_swings : int = 4
## Part of the distance of UIUtils.shake_all() that also goes up and down, a random one for every node
@export_range(0.0, 1.0, 0.01, "or_greater") var shake_all_vertical : float = 0.6

@export_group("Pulse")
@export_range(0.0, 3.0, 0.01, "or_greater") var pulse_scale : float = 1.04
## Seconds it takes to grow, and the same to go back
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var pulse_duration : float = 0.5
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var pulse_stop_duration : float = 0.15

@export_group("Ping")
@export_range(0.0, 3.0, 0.01, "or_greater") var ping_scale : float = 1.1
## Opacity the ping starts with
@export_range(0.0, 1.0, 0.01) var ping_alpha : float = 0.6
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var ping_duration : float = 0.5
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var loop_ping_duration : float = 0.8
## Seconds between two pings of the loop
@export_range(0.0, 5.0, 0.01, "or_greater", "suffix:s") var loop_ping_interval : float = 0.4

@export_group("Spin")
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var spin_duration : float = 0.45
## Seconds of every turn of the loop
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var loop_spin_duration : float = 1.0
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var spin_stop_duration : float = 0.3

@export_group("Fade and move")
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var fade_in_duration : float = 0.2
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var fade_out_duration : float = 0.15
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var move_duration : float = 0.3
