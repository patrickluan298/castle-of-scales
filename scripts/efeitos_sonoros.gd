extends RefCounted

enum Cue { CRACK, BELL, BREATH }

const SAMPLE_RATE := 22050
const DURATIONS := [0.38, 0.75, 0.70]


static func make(cue: Cue) -> AudioStreamWAV:
	var frames := roundi(DURATIONS[cue] * SAMPLE_RATE)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 371
	var filtered := 0.0

	for frame in frames:
		var t := float(frame) / SAMPLE_RATE
		var noise := random.randf_range(-1.0, 1.0)
		var sample := 0.0
		match cue:
			Cue.CRACK:
				var pulse := fposmod(t, 0.12)
				sample = noise * exp(-pulse * 115.0) * (1.0 - t / DURATIONS[cue]) * 0.40
			Cue.BELL:
				sample = (sin(TAU * 421.0 * t) * 0.23 + sin(TAU * 1087.0 * t) * 0.15
					+ sin(TAU * 1661.0 * t) * 0.08) * exp(-t * 5.7)
			Cue.BREATH:
				filtered = lerpf(filtered, noise, 0.13)
				var envelope := sin(PI * t / DURATIONS[cue])
				sample = (filtered * 0.56 + sin(TAU * (155.0 * t - 43.0 * t * t)) * 0.10) * envelope
		var fade := minf(t * 350.0, 1.0) * minf((DURATIONS[cue] - t) * 70.0, 1.0)
		samples.encode_s16(frame * 2, roundi(sample * fade * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = samples
	return stream


static func chuva() -> AudioStreamWAV:
	var frames := SAMPLE_RATE * 4
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 719
	var baixo := 0.0
	var alto := 0.0
	for frame in frames:
		var noise := random.randf_range(-1.0, 1.0)
		alto = lerpf(alto, noise, 0.49)
		baixo = lerpf(baixo, noise, 0.035)
		var fade := clampf(float(mini(frame, frames - 1 - frame)) / 400, 0.0, 1.0)
		var sample := (alto - baixo) * 0.46 + baixo * 0.76
		samples.encode_s16(frame * 2, roundi(sample * fade * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
