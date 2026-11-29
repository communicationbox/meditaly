extends Node
## Prima scena del gioco: se c'è un aggiornamento scaricato (vedi Updater) lo carica sopra il pacchetto
## dell'app, poi apre il gioco vero (main.tscn). Non deve nominare nessuna classe del gioco né
## caricare altri script: quello che si carica prima del pacchetto resterebbe nella versione vecchia.
##
## Questo file gira sempre nella versione dell'app (il pacchetto arriva dopo): cambia solo con una
## build --completa. Per questo i nomi dei file qui sotto non vanno cambiati: l'Updater dei pacchetti
## nuovi li scrive e li legge uguali.
##
## Cosa carica: solo un meditaly-bN.pck con accanto il suo .ok (lo sha256 scritto dall'Updater dopo
## aver controllato la firma del Release) e con lo sha256 ricalcolato uguale (~70 ms per 20 MB).
## Prima di caricarlo lascia la sentinella "provo bN": la toglie il menu appena è pronto
## (Updater.mark_ok). Se all'avvio dopo è ancora lì, quel pacchetto ha fatto cadere il gioco: si butta
## e si parte con i contenuti dell'app.

const DIR := "user://aggiornamenti"
const SENTINEL := DIR + "/avvio.prova"
## sha256 dei pacchetti che hanno fatto cadere il gioco: l'Updater non li riscarica
const REJECTED := DIR + "/scartati.txt"


func _ready() -> void:
	if OS.has_feature("template"):
		_apply_update()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _apply_update() -> void:
	var mine := FileAccess.get_file_as_string("res://version.txt").strip_edges().to_int()
	var p := choose_pack(mine)
	if p == "":
		return
	if ProjectSettings.load_resource_pack(p, true):
		print("Aggiornamento caricato: %s" % p)
	else:
		_drop(p)  # guasto: si torna alla versione dell'app, l'Updater lo riscarica
		DirAccess.remove_absolute(SENTINEL)
		push_warning("Aggiornamento illeggibile, rimosso: %s" % p)


## Il pacchetto da caricare ("" = contenuti dell'app); se ne sceglie uno lascia la sentinella.
static func choose_pack(mine: int) -> String:
	if FileAccess.file_exists(SENTINEL):
		_reject_crashed()
		return ""  # dopo una caduta si parte sicuri: al prossimo avvio vale il pacchetto successivo
	var d := DirAccess.open(DIR)
	if d == null:
		return ""
	var builds: Array[int] = []
	var re := RegEx.create_from_string("^meditaly-b(\\d+)\\.pck$")
	for f in d.get_files():
		var m := re.search(f)
		if m and m.get_string(1).to_int() > mine:
			builds.append(m.get_string(1).to_int())
	builds.sort()
	builds.reverse()
	for b in builds:
		var p := pack_path(b)
		if not FileAccess.file_exists(p + ".ok"):
			continue  # non verificato dall'Updater: non si carica
		var want := FileAccess.get_file_as_string(p + ".ok").strip_edges().to_lower()
		if want.length() != 64 or FileAccess.get_sha256(p) != want:
			_drop(p)  # cambiato dopo il controllo: non ci si fida
			push_warning("Aggiornamento diverso da quello controllato, rimosso: %s" % p)
			continue
		var s := FileAccess.open(SENTINEL, FileAccess.WRITE)
		if s:
			s.store_string("provo b%d" % b)
			s.close()
		return p
	return ""


static func pack_path(build: int) -> String:
	return "%s/meditaly-b%d.pck" % [DIR, build]


## L'avvio precedente col pacchetto bN non è arrivato al menu: lo si butta e si annota il suo sha256.
static func _reject_crashed() -> void:
	var b := FileAccess.get_file_as_string(SENTINEL).strip_edges().trim_prefix("provo b").to_int()
	DirAccess.remove_absolute(SENTINEL)
	if b <= 0:
		return
	var p := pack_path(b)
	var sha := FileAccess.get_file_as_string(p + ".ok").strip_edges() if FileAccess.file_exists(p + ".ok") else ""
	if sha == "" and FileAccess.file_exists(p):
		sha = FileAccess.get_sha256(p)
	if sha != "":
		var f := FileAccess.open(REJECTED, FileAccess.READ_WRITE if FileAccess.file_exists(REJECTED) else FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_line(sha)
			f.close()
	_drop(p)
	push_warning("L'aggiornamento b%d ha fatto cadere il gioco: lo tolgo e parto con la versione dell'app" % b)


static func _drop(p: String) -> void:
	DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(p + ".ok")
