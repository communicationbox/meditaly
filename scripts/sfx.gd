class_name Sfx
extends Node3D
## Effetti sonori: file CC0 in res://assets/sfx (nome_1.wav, nome_2.wav… = varianti scelte a caso,
## vedi CREDITS.md lì). Se un suono manca resta quello sintetizzato a runtime.

const RATE := 22050
static var cache: Dictionary = {}
var pool: Array[AudioStreamPlayer3D] = []
var pool_i := 0


func _ready() -> void:
	Settings.ensure_buses()
	for k in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = Settings.BUS_SFX
		p.unit_size = 45.0
		p.max_distance = 700.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		pool.append(p)
	if cache.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 7
		cache["boom"] = _noise_hit(r, 0.8, 0.12, 2.0, 260.0)
		cache["boom_big"] = _noise_hit(r, 1.5, 0.09, 1.0, 180.0)
		cache["crash"] = _noise_hit(r, 1.0, 0.25, 3.0, 800.0)
		cache["hit"] = _noise_hit(r, 0.14, 0.5, 18.0, 2600.0)
		cache["whoosh"] = _whoosh(r)
		cache["cannon"] = _noise_hit(r, 0.7, 0.2, 3.5, 700.0)
		cache["moo"] = _moo()
		cache["quake"] = _noise_hit(r, 3.2, 0.05, 0.3, 90.0)
		cache["horn"] = _horn()
		cache["scream"] = _scream()
		cache["no"] = _no()
		_load_files()


const SFX_DIR := "res://assets/sfx/"
const FILES := ["boom", "boom_big", "cannon", "crash", "hit", "moo", "quake", "horn", "voice", "bell"]
## Volume di ogni file rispetto al sintetizzato che sostituisce (i file sono normalizzati al massimo).
const FILE_DB := {"hit": -8.0, "crash": -4.0, "voice": -6.0, "moo": -2.0, "bell": -4.0}


static func _load_files() -> void:
	for n: String in FILES:
		var list: Array = []
		for k in range(1, 10):
			var path := "%s%s_%d.wav" % [SFX_DIR, n, k]
			if not ResourceLoader.exists(path):
				break
			list.append(load(path))
		if not list.is_empty():
			cache[n] = list


## Voci in tutto; le ultime RESERVED restano per i suoni grandi (crolli, corni, terremoti):
## cento soldati che scavano non devono zittire il crollo della torre.
const VOICES := 18
const RESERVED := 4
const BIG := ["boom_big", "horn", "quake", "bell", "crash", "cannon"]
## Quante copie dello stesso suono insieme, e ogni quanto al massimo se ne fa partire uno.
const MAX_SAME := {"hit": 3, "moo": 3, "voice": 3, "boom": 4}
const MIN_GAP := {"hit": 0.06, "moo": 0.25, "voice": 0.2}
var _last: Dictionary = {}


func _free_voice(name_: String) -> AudioStreamPlayer3D:
	var big := name_ in BIG
	var n := pool.size() if big else pool.size() - RESERVED
	var same := 0
	for k in n:
		var p := pool[k]
		if p.playing and p.get_meta("snd", "") == name_:
			same += 1
	if same >= int(MAX_SAME.get(name_, 99)):
		return null
	for k in n:
		var i := (pool_i + k) % n
		if not pool[i].playing:
			pool_i = (i + 1) % n
			return pool[i]
	if not big:
		return null  # tutto occupato: un colpo in meno non se ne accorge nessuno
	var p := pool[pool_i % n]  # un suono grande ruba la voce più vecchia
	pool_i = (pool_i + 1) % n
	return p


func play(name_: String, at: Vector3, vol_db := 0.0, pitch_var := 0.12) -> void:
	if not cache.has(name_):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name_, -99.0)) < float(MIN_GAP.get(name_, 0.0)):
		return
	var p := _free_voice(name_)
	if p == null:
		return
	_last[name_] = now
	p.set_meta("snd", name_)
	var st: Variant = cache[name_]
	if st is Array:
		p.stream = (st as Array)[randi() % (st as Array).size()]
		vol_db += float(FILE_DB.get(name_, 0.0))
	else:
		p.stream = st
	p.global_position = at
	p.volume_db = minf(vol_db, 3.0)  # tetto ai suoni più forti: il limitatore del Master fa il resto
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


## Si sente uguale ovunque sia la telecamera: chi vola via non si allontana dall'orecchio.
func play_flat(name_: String, vol_db := 0.0) -> void:
	if not cache.has(name_):
		return
	var p := AudioStreamPlayer.new()
	p.bus = Settings.BUS_SFX
	var st: Variant = cache[name_]
	if st is Array:
		p.stream = (st as Array)[randi() % (st as Array).size()]
		vol_db += float(FILE_DB.get(name_, 0.0))
	else:
		p.stream = st
	p.volume_db = vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## «No»: due note di legno che scendono, piano. Per un clic che non si può fare.
static func _no() -> AudioStreamWAV:
	var n := int(0.22 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 330.0 if t < 0.1 else 247.0
		var local := fmod(t, 0.1) if t < 0.1 else t - 0.1
		out[i] = (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-local * 30.0) * 0.5
	return _to_stream(out)


## L'urlo di chi vola: una voce rauca che sale, trema e si perde in lontananza.
static func _scream() -> AudioStreamWAV:
	const DUR := 4.8
	var n := int(DUR * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / DUR
		var f := lerpf(330.0, 720.0, minf(k * 2.4, 1.0)) * (1.0 + 0.045 * sin(t * 38.0))
		phase += f / RATE
		var saw := fposmod(phase, 1.0) * 2.0 - 1.0
		var v := 0.45 * saw + 0.3 * sin(phase * TAU * 2.0) + 0.22 * sin(phase * TAU * 3.0)
		out[i] = v * minf(t * 14.0, 1.0) * pow(1.0 - k, 0.6) * 0.55
	return _to_stream(out)


static func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s


## Rumore filtrato passa-basso con decadimento esponenziale: esplosioni e colpi.
static func _noise_hit(r: RandomNumberGenerator, dur: float, attack_mix: float, decay: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var a := clampf(TAU * cutoff / RATE, 0.0, 1.0)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * decay) * (1.0 - t / dur)
		var c := a * (1.0 + 6.0 * exp(-t * 18.0))
		lp += clampf(c, 0.0, 1.0) * (r.randf_range(-1, 1) - lp)
		var thump := sin(TAU * 55.0 * t * exp(-t * 2.0)) * exp(-t * 7.0) * 0.7
		out[i] = (lp * 1.6 + thump + r.randf_range(-1, 1) * attack_mix * exp(-t * 40.0)) * env
	return _to_stream(out)


static func _whoosh(r: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(0.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp += 0.12 * (r.randf_range(-1, 1) - lp)
		out[i] = lp * sin(t * PI) * 1.4 + sin(TAU * 90.0 * t * 0.5) * exp(-t * 16.0) * 0.5
	return _to_stream(out)


static func _moo() -> AudioStreamWAV:
	var n := int(1.1 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := 135.0 + 45.0 * sin(t * PI) + 3.0 * sin(t * 55.0)
		ph += f / RATE
		var saw := 2.0 * fmod(ph, 1.0) - 1.0
		var form := saw * 0.6 + sin(TAU * ph * 2.0) * 0.25 + sin(TAU * ph * 3.0) * 0.15
		out[i] = form * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.7, t) * 0.7
	return _to_stream(out)


static func _horn() -> AudioStreamWAV:
	var n := int(1.4 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [261.6, 329.6, 392.0, 523.2]
	for i in n:
		var t := float(i) / RATE
		var idx := mini(int(t / 0.26), 3)
		var f: float = notes[idx]
		var local := t - idx * 0.26
		var s := 0.0
		for h in range(1, 6):
			s += sin(TAU * f * h * t) / h
		var env := minf(local * 25.0, 1.0) * (exp(-local * 1.2) if idx == 3 else 0.9)
		out[i] = s * env * 0.35
	return _to_stream(out)
