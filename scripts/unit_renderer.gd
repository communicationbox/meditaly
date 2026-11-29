class_name UnitRenderer
extends Node3D
## Disegna centinaia di soldati con MultiMesh; l'animazione è nel vertex shader.

const UNIT_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_lambert;
uniform vec3 team_colors[10];  // 9 casate + i neutrali (Defs.NEUTRAL = 9)
varying vec3 v_col;
void vertex() {
	float part = floor(UV.x * 10.0 + 0.5);
	float pivot = UV.y;
	float phase = INSTANCE_CUSTOM.r;
	float moving = INSTANCE_CUSTOM.g;
	float attack = INSTANCE_CUSTOM.b;
	float info = INSTANCE_CUSTOM.a;
	float drunk = step(10.0, info);
	int team = int(info - 10.0 * drunk + 0.5);
	float t = TIME * 11.0 + phase;
	float ang = 0.0;
	if (part == 1.0) ang = sin(t) * 0.75 * moving;
	else if (part == 2.0) ang = -sin(t) * 0.75 * moving;
	else if (part == 3.0) ang = -sin(t) * 0.5 * moving;
	else if (part == 4.0) ang = sin(t) * 0.5 * moving + attack * (sin(TIME * 12.0 + phase) * 1.0 - 0.7);
	else if (part == 6.0) ang = -attack * max(0.0, sin(TIME * 3.0 + phase)) * 1.5;
	vec3 v = VERTEX;
	if (part == 6.0) { v.z -= 0.35; }
	if (ang != 0.0) {
		float c = cos(ang), s = sin(ang);
		float y = v.y - pivot;
		v.y = pivot + y * c - v.z * s;
		v.z = y * s + v.z * c;
		float ny = NORMAL.y * c - NORMAL.z * s;
		NORMAL.z = NORMAL.y * s + NORMAL.z * c;
		NORMAL.y = ny;
	}
	if (part == 5.0) { v.z += attack * sin(TIME * 7.0 + phase) * 0.8; }
	// parte 8: la bandierina del re, sventolata a destra e sinistra attorno alla spalla
	if (part == 8.0 || part == 9.0) {
		float a8 = (0.25 + 0.75 * attack) * sin(TIME * 9.0 + phase) * 0.55;
		vec2 q = v.xy - vec2(0.5, pivot);
		float c8 = cos(a8), s8 = sin(a8);
		v.xy = vec2(0.5, pivot) + vec2(q.x * c8 - q.y * s8, q.x * s8 + q.y * c8);
		// il panno (parte 9) sbatte in profondità, di più verso la punta
		if (part == 9.0) { v.z += sin(TIME * 14.0 + v.x * 6.0 + phase) * 0.07 * max(v.x - 0.5, 0.0) * 2.0; }
	}
	if (part == 7.0) { v.x += sin(TIME * 5.0 + VERTEX.x * 3.0 + phase) * 0.06 * (VERTEX.x + 1.0); }
	v.y += abs(sin(t)) * 0.09 * moving;
	if (drunk > 0.5) {
		v.x += sin(TIME * 3.0 + phase) * v.y * 0.2;
		v.z += cos(TIME * 2.3 + phase) * v.y * 0.1;
	}
	VERTEX = v;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < 0.5) {
		c *= pow(team_colors[team], vec3(2.2));
	}
	v_col = c;
}
void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
}
"""

const BOAT := Defs.UNIT_TYPES
const MAX_PER := 2000
## Squadre: fanti e balestrieri si vedono in tre, i cavalieri in due. È solo grafica: per vita, danni,
## costo e rete resta un'unità sola. I compagni cadono man mano che la vita scende.
## Posizioni dei compagni rispetto al capofila (x di lato, z in avanti).
const SQUAD := {
	Defs.FANTE: [Vector2(-0.85, -0.75), Vector2(0.85, -0.75)],
	Defs.BALESTRIERE: [Vector2(-0.85, -0.75), Vector2(0.85, -0.75)],
	Defs.CAVALIERE: [Vector2(1.1, -1.5)],
}
## Oltre questa distanza della telecamera i compagni sono più piccoli di un pixel: non si disegnano.
const SQUAD_FAR := 150.0
## In grafica Leggera i compagni spariscono prima.
const SQUAD_FAR_LIGHT := 110.0
## Quota sconosciuta (muro, dirupo) nella cache dei compagni: walk_y restituisce -1000.
const NO_Y := -1000.0
## Rombi: due istanze per soldato.
const PIP_MAX := 1798


## Un gruppo di istanze di una MultiMesh riempito a ogni fotogramma. Il riquadro (custom_aabb
## della MultiMesh) si calcola dalle posizioni scritte: il gruppo fuori dall'inquadratura non si
## disegna (prima il riquadro era grande quanto il mondo) e il RenderingServer non lo ricalcola.
## Le istanze si scrivono una per una e non con un buffer unico: provato, riempire un
## PackedFloat32Array elemento per elemento in GDScript costa 3-4 volte le due chiamate per
## istanza (che in C++ copiano 12 float e segnano la zona da ricaricare sulla scheda).
class Batch:
	var mm: MultiMesh
	var mi: MultiMeshInstance3D
	var colors := false
	var limit := 0
	var n := 0
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	## Quanto sporge il modello dalla sua origine (rotazioni, saltelli, animazioni comprese).
	var margin := 2.0

	func _init(m: MultiMesh, inst: MultiMeshInstance3D, lim: int, mg: float) -> void:
		mm = m
		mi = inst
		colors = m.use_colors
		limit = lim
		margin = mg
		m.instance_count = lim
		m.visible_instance_count = 0

	func begin() -> void:
		n = 0
		lo = Vector3(INF, INF, INF)
		hi = -lo

	## Pieno? (oltre limit le istanze si scartano)
	func full() -> bool:
		return n >= limit

	## C'è posto per altre k istanze?
	func room(k: int) -> bool:
		return n + k <= limit

	func put(b: Basis, o: Vector3, d: Color) -> void:
		mm.set_instance_transform(n, Transform3D(b, o))
		if colors:
			mm.set_instance_color(n, d)
		else:
			mm.set_instance_custom_data(n, d)
		n += 1
		lo = lo.min(o)
		hi = hi.max(o)

	func finish() -> void:
		if n > 0:
			var g := Vector3(margin, margin, margin)
			mm.custom_aabb = AABB(lo - g, hi - lo + g * 2.0)
		mm.visible_instance_count = n


var game: Node
var mm: Array[MultiMesh] = []
var counts: Array[int] = []
var ring_mm: MultiMesh
var bar_mm: MultiMesh
var king_mm: MultiMesh  # un re per castello, sul gabinetto nel mastio
var worker_mm: Array[MultiMesh] = []  # personaggi delle botteghe, uno per tipo di edificio
var pip_mm: MultiMesh  # da lontano: rombo sopra ogni soldato, visibile anche tra gli alberi
var selected: Dictionary = {}
## Balli di vittoria in corso: [centro, casata, fino a quando]. Solo grafica, lato client.
var dances: Array = []
var unit_meshes: Array[ArrayMesh] = []
var unit_material: ShaderMaterial
var _unit_b: Array[Batch] = []
var _king_b: Batch
var _worker_b: Array[Batch] = []
var _ring_b: Batch
var _bar_b: Batch
var _pip_b: Batch
var _squad_far := SQUAD_FAR
## Quote del terreno sotto i compagni di squadra, calcolate solo all'arrivo di uno snapshot
## (10 al secondo) e non a ogni fotogramma: id -> [stamp, x, z, quote al prev..., quote al cur...].
## Fra due snapshot la quota si interpola come la posizione del capofila.
var _mate_y: Dictionary = {}
var _mate_gc := 0
## Passo di ogni soldato (0 fermo, 1 in marcia), che segue il flag dello snapshot in WALK_EASE
## secondi invece di scattare: id -> peso.
var _walk: Dictionary = {}
const WALK_EASE := 0.15
## Senza snapshot da così tanto il mondo è fermo (pausa, sala d'attesa, server che non manda).
const FROZEN_AFTER := 0.35


## Quanto sporge un modello dalla sua origine, con le animazioni dello shader e i saltelli del ballo.
static func _reach(mesh: Mesh, scale_: float = 1.0) -> float:
	var a := mesh.get_aabb()
	var r := maxf(a.position.length(), a.end.length())
	return r * scale_ + 1.5


func setup(g: Node) -> void:
	game = g
	add_to_group("gfx")
	var m := UnitModels.new()
	var meshes: Array[ArrayMesh] = [m.fante(), m.balestriere(), m.cavaliere(), m.ariete(), m.catapulta(), m.bombarda(), m.frate(), m.nonna(), m.menestrello(), m.barca()]
	var sh := Shader.new()
	sh.code = UNIT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var colors := PackedVector3Array()
	for h: Dictionary in Defs.HOUSES:
		var c: Color = h.color
		colors.append(Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("team_colors", colors)
	unit_meshes = meshes
	unit_material = mat
	for mesh in meshes:
		var b := _unit_mm(mesh, MAX_PER, _reach(mesh))
		_unit_b.append(b)
		mm.append(b.mm)
		counts.append(0)
	_king_b = _unit_mm(m.re(), maxi(game.castles.size(), 1), 0.0)
	_king_b.margin = _reach(_king_b.mm.mesh)
	king_mm = _king_b.mm
	for k in Defs.BUILDING_COUNT:
		var wmesh: Mesh = meshes[Defs.FRATE] if k == Defs.B_CHIESA else m.worker(k - 1)
		var wb := _unit_mm(wmesh, Defs.HOUSE_COUNT * Buildings.MAX_PER_HOUSE, _reach(wmesh, WorldGen.CS))
		_worker_b.append(wb)
		worker_mm.append(wb.mm)
	# anelli di selezione e barre vita
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 16
	torus.ring_segments = 4
	_ring_b = _overlay_mm(torus, 800, 3.0)
	ring_mm = _ring_b.mm
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	_bar_b = _overlay_mm(quad, 396, 3.0)
	bar_mm = _bar_b.mm
	var pip := QuadMesh.new()
	pip.size = Vector2(1, 1)
	_pip_b = _overlay_mm(pip, PIP_MAX, 2.0)
	pip_mm = _pip_b.mm
	pip_mm_instance = _pip_b.mi
	var pm := pip_mm_instance.material_override as StandardMaterial3D
	pm.no_depth_test = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.render_priority = 2
	pm.disable_fog = true
	apply_gfx()


var pip_mm_instance: MultiMeshInstance3D


## Soldati, re e personaggi: shader dei soldati, dati propri per animazione e casata.
func _unit_mm(mesh: Mesh, limit: int, reach: float) -> Batch:
	var mu := MultiMesh.new()
	mu.transform_format = MultiMesh.TRANSFORM_3D
	mu.use_custom_data = true
	mu.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mu
	mi.material_override = unit_material
	add_child(mi)
	return Batch.new(mu, mi, limit, reach)


func _overlay_mm(mesh: Mesh, limit: int, reach: float) -> Batch:
	var mu := MultiMesh.new()
	mu.transform_format = MultiMesh.TRANSFORM_3D
	mu.use_colors = true
	mu.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mu
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return Batch.new(mu, mi, limit, reach)


## Qualità grafica (vedi Settings.apply_gfx): in Leggera i soldati non fanno ombra e i compagni
## di squadra spariscono prima.
func apply_gfx() -> void:
	var light := Settings.gfx == Settings.GFX_LIGHT
	var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if light else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for b: Batch in _unit_b:
		b.mi.cast_shadow = cast
	for b: Batch in _worker_b:
		b.mi.cast_shadow = cast
	_king_b.mi.cast_shadow = cast
	_squad_far = SQUAD_FAR_LIGHT if light else SQUAD_FAR


## Quote del terreno sotto i compagni nella posa (p, yaw) di uno snapshot.
func _mate_heights(u: Game.VU, p: Vector3, yaw: float, offs: Array, out: PackedFloat32Array, at: int) -> void:
	var bas := Basis(Vector3.UP, yaw)
	for k in offs.size():
		var o: Vector2 = offs[k]
		var fp := p + bas.x * o.x + bas.z * o.y
		out[at + k] = game.world.walk_y(fp.x, p.y + 0.5, fp.z, true)


## La cache dei compagni di u aggiornata all'ultimo snapshot: [stamp, x, z, prev..., cur...].
func _mates_of(u: Game.VU, offs: Array) -> PackedFloat32Array:
	var n := offs.size()
	var e: PackedFloat32Array = _mate_y.get(u.id, PackedFloat32Array())
	if e.size() == 3 + n * 2 and int(e[0]) == u.stamp:
		return e
	if e.size() == 3 + n * 2 and int(e[0]) == u.stamp - 1 and e[1] == u.prev.x and e[2] == u.prev.z:
		# snapshot successivo: le quote di cur diventano quelle di prev
		for k in n:
			e[3 + k] = e[3 + n + k]
	else:
		e = PackedFloat32Array()
		e.resize(3 + n * 2)
		_mate_heights(u, u.prev, u.prev_yaw, offs, e, 3)
	_mate_heights(u, u.cur, u.yaw, offs, e, 3 + n)
	e[0] = u.stamp
	e[1] = u.cur.x
	e[2] = u.cur.z
	_mate_y[u.id] = e
	return e


func _process(dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var f := clampf((now - game.snap_time) / 0.1, 0.0, 1.0)
	# in pausa lo shader continua a contare il tempo: chi marciava o colpiva resterebbe a
	# camminare sul posto, quindi passo e colpi si spengono finché il mondo è fermo
	var frozen: bool = (game.sim != null and game.sim.paused) or now - game.snap_time > FROZEN_AFTER
	var walk_step := dt / WALK_EASE
	# soldati e rombi sono migliaia: qui le istanze si scrivono senza passare da Batch.put
	# (ogni chiamata in più per istanza si sente); il riquadro si allarga solo sui capofila,
	# i compagni stanno a meno di due metri e il margine li copre
	var nb := _unit_b.size()
	for k in nb:
		counts[k] = 0
	var ulo := PackedVector3Array()
	ulo.resize(nb)
	ulo.fill(Vector3(INF, INF, INF))
	var uhi := PackedVector3Array()
	uhi.resize(nb)
	uhi.fill(-Vector3(INF, INF, INF))
	var pips := 0
	var plo := Vector3(INF, INF, INF)
	var phi := -plo
	_ring_b.begin()
	_bar_b.begin()
	var cam := get_viewport().get_camera_3d()
	var cam_basis := cam.global_transform.basis if cam else Basis.IDENTITY
	# da lontano i soldati sono più piccoli di un pixel: il rombo resta di dimensione costante a schermo
	var cdist: float = game.ctrl.dist if game.get("ctrl") != null else 95.0
	var pip_a := clampf((cdist - 75.0) / 50.0, 0.0, 1.0)
	var pip_s := cdist * 0.0085
	# a rombo pieno il soldato sotto non si vede più: si disegna solo il rombo
	var bodies := pip_a < 1.0
	var squads := bodies and cdist < _squad_far
	var rot := Basis(cam_basis.z, PI * 0.25)
	var pip_bo := rot * Basis(cam_basis.x * 1.35, cam_basis.y * 1.35, cam_basis.z)
	var pip_bi := rot * Basis(cam_basis.x, cam_basis.y, cam_basis.z)
	for u: Game.VU in game.vunits.values():
		var p: Vector3 = u.prev.lerp(u.cur, f)
		var yaw := lerp_angle(u.prev_yaw, u.yaw, f)
		var water := (u.flags & 4) != 0
		var bucket := BOAT if water else u.type
		if bucket >= nb:
			continue
		var c := counts[bucket]
		if c >= MAX_PER:
			continue
		for dn: Array in dances:
			if u.team == int(dn[1]) and now < float(dn[2]) and p.distance_squared_to(dn[0]) < 1600.0:
				# saltelli e giravolte, ognuno col suo tempo
				p.y += absf(sin(now * 7.0 + u.phase * 6.0)) * 0.9
				yaw += sin(now * 3.0 + u.phase * 4.0) * 2.5
		var bas := Basis(Vector3.UP, yaw)
		if (u.flags & 64) != 0:
			bas = bas * Basis(Vector3.RIGHT, 0.45)  # frate addormentato, testa ciondoloni
		if water:
			p.y += sin(now * 1.6 + u.phase) * 0.12
			bas = bas * Basis(Vector3(0, 0, 1), sin(now * 1.1 + u.phase) * 0.07)
		if bodies:
			var want := 1.0 if (u.flags & 1) != 0 and not frozen else 0.0
			var moving := move_toward(float(_walk.get(u.id, want)), want, walk_step)
			_walk[u.id] = moving
			var attack := 1.0 if (u.flags & 2) != 0 and not frozen else 0.0
			var drunk := 10.0 if (u.flags & 8) != 0 else 0.0
			var umm := mm[bucket]
			umm.set_instance_transform(c, Transform3D(bas, p))
			umm.set_instance_custom_data(c, Color(u.phase, moving, attack, float(u.team) + drunk))
			c += 1
			ulo[bucket] = ulo[bucket].min(p)
			uhi[bucket] = uhi[bucket].max(p)
			# i compagni di squadra: niente in barca né sulle mura, e solo dove c'è terreno per stare in piedi
			if squads and not water and (u.flags & 32) == 0 and SQUAD.has(u.type):
				var offs: Array = SQUAD[u.type]
				var no := offs.size()
				var alive := mini(no, ceili(u.hp * (no + 1)) - 1)
				var ys := _mates_of(u, offs) if alive > 0 else PackedFloat32Array()
				for k in alive:
					if c >= MAX_PER:
						break
					var o: Vector2 = offs[k]
					var fp := p + bas.x * o.x + bas.z * o.y
					var y0: float = ys[3 + k]
					var y1: float = ys[3 + no + k]
					var fy := y1 if f >= 0.5 else y0
					if y0 > NO_Y and y1 > NO_Y:
						fy = lerpf(y0, y1, f)
					if absf(fy - p.y) > 1.2:
						continue  # muro, dirupo o porta stretta: il compagno si stringe dietro al capofila
					fp.y = lerpf(fy, p.y, 0.5)
					umm.set_instance_transform(c, Transform3D(bas, fp))
					umm.set_instance_custom_data(c, Color(u.phase + 1.9 * (k + 1), moving, attack, float(u.team) + drunk))
					c += 1
			counts[bucket] = c
		var tcol: Color = Defs.HOUSES[u.team].color
		var mine: bool = u.team == game.my_house
		if pip_a > 0.0 and pips < PIP_MAX and cam:
			var hh2 := 3.0 if u.type < Defs.CAVALIERE else 4.5
			var ps := pip_s * (1.25 if mine else 1.0)
			var at := p + Vector3(0, hh2 + ps, 0)
			# rombo: quadrato ruotato di 45° verso la camera, bordo scuro (dorato per i propri) e interno colorato
			var edge := Color(1.0, 0.85, 0.3) if mine else Color(0.05, 0.04, 0.03)
			edge.a = pip_a
			pip_mm.set_instance_transform(pips, Transform3D(Basis(pip_bo.x * ps, pip_bo.y * ps, pip_bo.z), at))
			pip_mm.set_instance_color(pips, edge)
			var fill := tcol
			fill.a = pip_a
			pip_mm.set_instance_transform(pips + 1, Transform3D(Basis(pip_bi.x * ps, pip_bi.y * ps, pip_bi.z), at + cam_basis.z * 0.05))
			pip_mm.set_instance_color(pips + 1, fill)
			pips += 2
			plo = plo.min(at)
			phi = phi.max(at)
		var is_sel: bool = selected.has(u.id)
		if is_sel and not _ring_b.full():
			var size := 1.5 if u.type < Defs.CAVALIERE else (1.9 if u.type == Defs.CAVALIERE else 2.6)
			var rc := p - bas.z * (0.4 if SQUAD.has(u.type) and (u.flags & 36) == 0 else 0.0)  # al centro della squadra
			_ring_b.put(Basis().scaled(Vector3(size, 0.5, size)), rc + Vector3(0, 0.15, 0), Color(0.4, 1.0, 0.4) if u.team == game.my_house else Color(1, 0.3, 0.3))
		if u.hp < 0.995 and _bar_b.room(2) and cam:
			var hh := 3.3 if u.type < Defs.CAVALIERE else 4.8
			var top := p + Vector3(0, hh, 0)
			var w := 1.3 if u.type < Defs.CAVALIERE else 2.4
			var bg := Basis(cam_basis.x * w, cam_basis.y * 0.17, cam_basis.z)
			_bar_b.put(bg, top, Color(0.05, 0.05, 0.05))
			var fw := w * u.hp
			var fg := Basis(cam_basis.x * fw, cam_basis.y * 0.11, cam_basis.z)
			var offset: Vector3 = -cam_basis.x * (w - fw) * 0.5 + cam_basis.z * 0.02
			_bar_b.put(fg, top + offset, Defs.HOUSES[u.team].color if u.hp > 0.35 else Color(0.9, 0.15, 0.1))
	_draw_kings()
	for k in nb:
		var ub := _unit_b[k]
		if counts[k] > 0:
			var g := Vector3.ONE * (ub.margin + 2.0)
			ub.mm.custom_aabb = AABB(ulo[k] - g, uhi[k] - ulo[k] + g * 2.0)
		ub.mm.visible_instance_count = counts[k]
	if pips > 0:
		var pg := Vector3.ONE * (pip_s * 2.5 + 1.0)
		pip_mm.custom_aabb = AABB(plo - pg, phi - plo + pg * 2.0)
	pip_mm.visible_instance_count = pips
	_ring_b.finish()
	_bar_b.finish()
	# la cache dei compagni perde chi non c'è più (ogni tanto: gli id si riusano)
	_mate_gc += 1
	if _mate_gc >= 300:
		_mate_gc = 0
		for id: int in _mate_y.keys():
			if not game.vunits.has(id):
				_mate_y.erase(id)
		for id: int in _walk.keys():
			if not game.vunits.has(id):
				_walk.erase(id)


## Il re di ogni castello: quando lo colpiscono sventola la Gazzetta, furioso.
func _draw_kings() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var cine_c: int = game.ctrl.cine_castle() if game.ctrl else -1
	_king_b.begin()
	for c: Dictionary in game.castles:
		if _king_b.full():
			break
		var close_up: bool = c.id == cine_c and float(game.ctrl.cine.t) < game.ctrl.CINE_CLOSE
		if game.fx and float(game.fx.king_gone.get(c.id, 0.0)) > now and not close_up:
			continue  # è appena volato via: il gabinetto resta vuoto per un po'
		var o: int = game.castle_owner(c.id)
		var hurt: bool = c.id == cine_c
		if not game.state.is_empty():
			hurt = hurt or float(game.state[0][c.id][1]) > 0.0
		var dir: Vector3 = c.dir
		var bas := Basis(Vector3.UP, atan2(dir.x, dir.z))
		_king_b.put(bas, c.king, Color(float(c.id) * 1.7, 0.0, 1.0 if hurt else 0.0, float(o)))
	_king_b.finish()
	_draw_workers()


## Il personaggio di ogni bottega finita e in piedi, davanti alla porta, sempre un po' indaffarato.
func _draw_workers() -> void:
	for wb: Batch in _worker_b:
		wb.begin()
	for bd: Array in game.buildings():
		var type: int = bd[1]
		if not bool(bd[9]):
			continue
		var wb := _worker_b[type]
		if wb.full():
			continue
		var fr: Array = Buildings.front(Vector2i(bd[3], bd[4]), int(bd[5]), Vector2i(bd[6], bd[7]))
		var face: Vector3 = fr[1]
		# in scala con le botteghe: si capisce chi sono
		wb.put(Basis(Vector3.UP, atan2(face.x, face.z)).scaled(Vector3.ONE * WorldGen.CS), fr[0], Color(float(bd[0]) * 1.3, 0.0, 1.0, float(bd[2])))
	for wb: Batch in _worker_b:
		wb.finish()
