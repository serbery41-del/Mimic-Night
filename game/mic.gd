extends Node
# how loud you are (for The Listener) and, in co-op with the mic on, your voice
# for the other players. Nothing is recorded or saved.

var level := 0.0
var active := false
var capture: AudioEffectCapture
var source: AudioStreamPlayer
var voice_sink: Callable        # co-op: gets mono 16-bit @22050 chunks to send on
var voice_acc := PackedVector3Array()
var voice_peak := 0.0
var cap_rate := 0.0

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
	cap_rate = AudioServer.get_mix_rate()
	voice_acc.clear()
	voice_peak = 0.0
	active = true

func stop() -> void:
	if source:
		source.queue_free()
		source = null
	active = false
	level = 0.0
	voice_acc.clear()
	voice_peak = 0.0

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
		if voice_sink.is_valid():
			for fr in frames:
				voice_acc.append(fr)
				voice_peak = maxf(voice_peak, maxf(absf(fr.x), absf(fr.y)))
			var cap: int = int(cap_rate * 0.3)
			if voice_acc.size() > cap:
				var keep := PackedVector3Array()
				for k in range(voice_acc.size() - cap / 3, voice_acc.size()):
					keep.append(voice_acc[k])
				voice_acc = keep
	while voice_sink.is_valid() and voice_acc.size() >= int(cap_rate * 0.05):
		_emit_voice()
	level = maxf(loud, level - delta * 1.6)

# 50 ms of voice, mono 16-bit at 22050 Hz; silence is not sent
func _emit_voice() -> void:
	var want := int(cap_rate * 0.05)
	if want < 2 or voice_acc.size() < want:
		return
	var peak := voice_peak
	voice_peak = 0.0
	var rest := PackedVector3Array()
	for k in range(want, voice_acc.size()):
		rest.append(voice_acc[k])
	if peak < 0.012:
		voice_acc = rest
		return
	var step := cap_rate / 22050.0
	var data := PackedByteArray()
	var i := 0.0
	while int(i) < want:
		var fr: Vector3 = voice_acc[int(i)]
		var v := int(clampf((fr.x + fr.y) * 0.5, -1.0, 1.0) * 32767.0)
		if v < 0:
			v += 65536
		data.append(v & 0xff)
		data.append((v >> 8) & 0xff)
		i += step
	voice_acc = rest
	voice_sink.call(data)
