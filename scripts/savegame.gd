class_name SaveGame
extends RefCounted
## Salvataggio delle partite contro l'IA in user://partita.sav. Il mondo non si salva voxel per voxel:
## si rigenera dallo stesso seme e si riapplicano tutte le modifiche (crolli, crateri, botteghe).

## var e non const: i test salvano altrove, senza toccare la partita del giocatore.
static var PATH := "user://partita.sav"
## La partita in rete salvata da chi ospita: a parte, per non toccare quella contro l'IA.
static var NET_PATH := "user://partita_rete.sav"
const VERSION := 4  # 4: quattordici castelli (Ferrara al posto di Bologna, Oristano; signorie minori del 1350) e bandiere di raduno; i vecchi salvataggi non combaciano


static func exists(net := false) -> bool:
	return FileAccess.file_exists(NET_PATH if net else PATH)


## Riassunto per il menu: casata e minuti di gioco (vuoto se non c'è o non si legge).
static func summary(net := false) -> Dictionary:
	var d := _read(net)
	if d.is_empty():
		return {}
	return {"house": int(d.house), "minutes": int(float(d.sim.time) / 60.0), "date": String(d.get("date", "")), "players": d.get("players", {})}


## In rete salva solo chi ospita: insieme alla partita, chi comandava quale casata (per nome),
## così chi rientra con lo stesso nome ritrova la sua.
static func save(game: Game) -> bool:
	if game.sim == null or (game.net_multiplayer and not game.is_server):
		return false
	var players := {}
	if game.net_multiplayer:
		for t in Defs.HOUSE_COUNT:
			var h: Dictionary = game.sim.houses[t]
			if not bool(h.ai) and String(h.pname) != "":
				players[String(h.pname)] = t
	var d := {
		"players": players,
		"version": VERSION, "house": game.my_house, "name": game.my_name,
		"date": Time.get_datetime_string_from_system(false, true),
		"edits": game.edit_log.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD),
		"edits_size": game.edit_log.size() * 8,
		"sim": game.sim.save_state(),
	}
	var path := NET_PATH if game.net_multiplayer else PATH
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(d)
	f.close()
	if f.get_error() != OK:
		return false
	return commit(path)


## Scrittura sicura: il file nuovo è già intero in path.tmp; quello vecchio diventa path.bak e il nuovo
## prende il suo posto. Un crash o il disco pieno a metà non lasciano mai senza salvataggio.
static func commit(path: String) -> bool:
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_path + ".bak")
		if DirAccess.rename_absolute(abs_path, abs_path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(abs_path + ".tmp", abs_path) == OK


static func load_data(net := false) -> Dictionary:
	return _read(net)


static func _read(net := false) -> Dictionary:
	var path := NET_PATH if net else PATH
	var d := _read_file(path)
	if d.is_empty():
		d = _read_file(path + ".bak")  # il salvataggio si è rovinato: c'è ancora quello prima
	return d


static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	if typeof(d) != TYPE_DICTIONARY or int((d as Dictionary).get("version", 0)) != VERSION:
		return {}
	var dd := d as Dictionary
	if not (dd.has("sim") and dd.has("edits") and dd.has("house")):
		return {}
	return dd
