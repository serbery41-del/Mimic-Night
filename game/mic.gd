extends Node
# only listens to HOW LOUD you are. Nothing is recorded, saved or sent anywhere.

var level := 0.0
var active := false
var capture: AudioEffectCapture
var source: AudioStreamPlayer

func start() -> void:
	if active:
		return
	if AudioServer.get_bus_index("Mic") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Mic")
		AudioServer.add_bus_effect(i, AudioEffectCapture.new())
		AudioServer.set_bus_volume_db(i, -80.0)       # you never hear yourself
	capture = AudioServer.get_bus_effect(AudioServer.get_bus_index("Mic"), 0)
	source = AudioStreamPlayer.new()
	source.stream = AudioStreamMicrophone.new()
	source.bus = "Mic"
	add_child(source)
	source.play()
	active = true

func stop() -> void:
	if source:
		source.queue_free()
		source = null
	active = false
	level = 0.0

func _process(delta: float) -> void:
	if not active:
		return
	var n := capture.get_frames_available()
	var loud := 0.0
	if n > 0:
		var frames := capture.get_buffer(n)
		var sum := 0.0
		for i in range(0, frames.size(), 4):
			sum += frames[i].x * frames[i].x
		loud = clampf((sqrt(sum / maxf(frames.size() / 4.0, 1.0)) - 0.012) * 9.0, 0.0, 1.0)
	level = maxf(loud, level - delta * 1.6)
