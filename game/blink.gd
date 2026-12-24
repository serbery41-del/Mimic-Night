extends Node3D
# a mimic's face only slips for a moment, every few seconds

var phase := 0.0

func _process(delta: float) -> void:
	phase = fmod(phase + delta, 4.5)
	visible = phase < 0.7
