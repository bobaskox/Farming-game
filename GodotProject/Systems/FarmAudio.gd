extends RefCounted
# Synthesized voices and playback. No external assets or new saved fields.
# Retain the same waveform, cooldowns, distances, night silence and volume.

static func setup_crow_audio(farm: Node) -> void:
	# Short, stylized synthesized crow, no external audio assets.
	var sample_rate := 22050
	var frames := int(float(sample_rate)*1.75)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(sample_rate)
		var pulse := 0.0
		var freq := 620.0
		if t<.24:
			pulse=sin(PI*t/.24)
			freq=590.0+t*450.0
		elif t>.31 and t<.55:
			pulse=sin(PI*(t-.31)/.24)
			freq=730.0
		elif t>.62:
			var u := clampf((t-.62)/1.08,0,1)
			pulse=sin(PI*u)*.94
			freq=850.0-320.0*u
		phase+=TAU*freq/float(sample_rate)
		var tone := sin(phase)+.36*sin(phase*2.0)+.18*sin(phase*3.0)
		var sample := int(clampf(tone*pulse*.31,-1,1)*32767.0)
		pcm.encode_s16(i*2,sample)
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=sample_rate
	wav.stereo=false
	wav.data=pcm
	farm.crow_audio=AudioStreamPlayer.new()
	farm.crow_audio.stream=wav
	farm.crow_audio.volume_db=-12.0
	farm.add_child(farm.crow_audio)

static func make_bird_voice(chick: bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(float(rate)*(.38 if chick else .52))
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(rate)
		var pulse_time := fmod(t,.13 if chick else .18)
		var pulse_length := .095 if chick else .125
		var envelope := sin(PI*pulse_time/pulse_length) if pulse_time<pulse_length else 0.0
		var frequency := (1900.0+350.0*sin(t*19.0)) if chick else (340.0+160.0*sin(t*31.0))
		phase+=TAU*frequency/float(rate)
		var tone := sin(phase)+(.25 if chick else .48)*sin(phase*2.0)
		pcm.encode_s16(i*2,int(clampf(tone*envelope*.26,-1,1)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	return wav

static func make_pig_voice(young: bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(float(rate)*.62)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i)/float(rate)
		var pulse := fmod(t,.23)
		var envelope := sin(PI*pulse/.18) if pulse<.18 else 0.0
		var freq := (570.0+200.0*sin(t*25)) if young else (100.0+35.0*sin(t*34))
		phase+=TAU*freq/float(rate)
		var tone := sin(phase)+.45*sin(phase*2)+.18*sin(phase*3)
		pcm.encode_s16(i*2,int(clampf(tone*envelope*.26,-1,1)*32767.0))
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	return wav

static func setup_pig_audio(farm: Node) -> void:
	farm.pig_grunt=make_pig_voice(false)
	farm.pig_squeal=make_pig_voice(true)
	farm.pig_audio=AudioStreamPlayer.new()
	farm.add_child(farm.pig_audio)

static func play_pig_voice_ready(farm: Node, at: Vector3,young: bool) -> void:
	var distance:float = farm.player.distance_to(Vector2(at.x,at.z))
	if distance>7.5: return
	farm.next_pig_sound=farm.clock+randf_range(6,12)
	farm.pig_audio.stream=farm.pig_squeal if young else farm.pig_grunt
	farm.pig_audio.volume_db=-16-distance*2
	farm.pig_audio.play()

static func setup_flock_audio(farm: Node) -> void:
	farm.cluck_sound=make_bird_voice(false)
	farm.chick_sound=make_bird_voice(true)
	farm.flock_audio=AudioStreamPlayer.new()
	farm.flock_audio.volume_db=-17.0
	farm.add_child(farm.flock_audio)

static func play_flock_voice_ready(farm: Node, at: Vector3,chick: bool) -> void:
	if farm.player.distance_to(Vector2(at.x,at.z))>7.5: return
	farm.next_flock_sound=farm.clock+randf_range(5.5,11.0)
	farm.flock_audio.volume_db=-17.0-farm.player.distance_to(Vector2(at.x,at.z))*2.0
	farm.flock_audio.stream=farm.chick_sound if chick else farm.cluck_sound
	farm.flock_audio.pitch_scale=randf_range(.9,1.1)
	farm.flock_audio.play()

static func shutdown(farm: Node) -> void:
	for voice in [farm.crow_audio,farm.flock_audio,farm.pig_audio]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null

static func apply_volume(level: int) -> void:
	var volume := -80.0 if level==0 else linear_to_db(float(level)/100.0)
	AudioServer.set_bus_volume_db(0,volume)

static func dawn_crow(farm: Node) -> void:
	if farm.rooster_count>0 and farm.profile!=farm.HILLS:
		farm.crow_until=farm.clock+2.2
		if is_instance_valid(farm.crow_audio):
			farm.crow_audio.play()
