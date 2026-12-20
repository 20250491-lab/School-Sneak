class_name Sfx
extends RefCounted
## Tiny generated beeps so the game has sound without any audio files.


static func tones(freqs: Array, dur_each: float, vol: float = 0.3) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * dur_each)
	var data := PackedByteArray()
	data.resize(per * freqs.size() * 2)
	for k in range(freqs.size()):
		var f: float = freqs[k]
		for i in range(per):
			var t := float(i) / rate
			var env := 1.0 - float(i) / per
			var v := int(sin(TAU * f * t) * env * vol * 32767.0)
			data.encode_s16((k * per + i) * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
