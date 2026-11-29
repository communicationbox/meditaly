class_name Updater
extends Node
## Aggiornamenti senza rifare la build: il gioco scarica dall'ultimo Release su GitHub solo il pacchetto
## dei contenuti (.pck: script, scene, suoni) e lo mette in user://aggiornamenti; al riavvio la scena
## di avvio (boot.gd) lo carica sopra quello dell'app prima di aprire il gioco. Il motore resta quello
## installato: se un Release vuole un Godot diverso, il gioco invita a scaricare la versione completa
## invece di caricare un pacchetto incompatibile.
##
## Perché riavviare e non caricarlo a gioco aperto: gli script già caricati resterebbero quelli vecchi.
## Cambi a project.godot o a export_presets.cfg invece non passano col pacchetto: lì serve --completa.
##
## Il Release lo prepara tools/pubblica_aggiornamento.sh; il suo `aggiornamento.json` è:
##   {"build": 4, "engine": "4.7.1", "note": "…",
##    "pck": {"macOS": {"url": "…", "sha256": "…"}, "Windows": {"url": "…", "sha256": "…"}},
##    "completa": {"tag": "b4", "url": "https://github.com/…/releases/tag/b4"}}
## «completa» è l'ultimo Release con le build intere: quello giusto per «Scarica», anche quando
## l'ultimo Release porta solo i pacchetti.
##
## Accanto c'è `aggiornamento.json.sig`: la firma RSA/SHA-256 dei byte esatti del manifesto, fatta con
## la chiave privata che sta solo sul computer di chi pubblica (~/.config/meditaly). Senza firma
## valida il manifesto non conta niente: chi controllasse il Release o la rete potrebbe sennò
## indicare un pacchetto suo con il suo sha256.
##
## Dopo il controllo dello sha256 scrive accanto al pacchetto un `.ok` con lo sha256: boot.gd carica
## solo pacchetti con il loro `.ok` e lo stesso sha256 (vedi boot.gd per la sentinella anti-caduta).

const DIR := "user://aggiornamenti"
const MANIFEST := "aggiornamento.json"
## stessi nomi di boot.gd: quello gira nella versione dell'app, non si possono cambiare
const SENTINEL := DIR + "/avvio.prova"
const REJECTED := DIR + "/scartati.txt"
## un pacchetto è ~20 MB: oltre questo è sicuramente sbagliato, non si riempie il disco
const MAX_PCK_BYTES := 200 * 1024 * 1024
const MAX_MANIFEST_BYTES := 64 * 1024
## la chiave pubblica di tools/pubblica_aggiornamento.sh (la privata non è nel repo)
const PUBLIC_KEY := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAkEUKtVdGX/nqLRyOkdWs
HoL3iz/yDOyd2i0kY+mtRRRdoPYsvyk4Fwf1kLz+uYFVibJl+rK4SbAXZ/EiTCg9
RztPqwHwsAETzqwsKCbHxls8qvtwxeB5FRFWUgv+lao0fWlI9rj8iEJCRtB6G9uD
Qm59BA4sotb4ESX8WdvXHzLu24Enwc1qqkxvdr7zpJtM4wkmhsH/q3XliP+hBRQX
a47wiVxC6+YPuZDttlk7tjTcboJBxFc1hpOmaVdbmvSm2UzfduzcvBdbXQNp18qC
f9DCHVOQq9d45mw3zDhzCGCnz/QGB7Clzr39I8hiTjxGzZ/5G5h0CRx4+zoHKILE
jVSWXHJi2eepgzZ0WNZaqA4K8ZkPVO4R2rfNqm6csCoCV7G/fAi8C5vnCNaiNsMs
z/5PNP9wHKMUAc7Zkuw8vSPZ3sJwnoEnhF0wkSCrqE1QdIeF9Kwf+U9ohRJ/Xy2e
k2pqOeZu6nocUvxewOVUmNPJmVIeegZhxTa8U0gofXEnAgMBAAE=
-----END PUBLIC KEY-----
"""

## pronto un pacchetto nuovo: basta riavviare
signal update_ready(build: int, note: String)
## il Release nuovo chiede un motore diverso: serve la versione completa
signal full_needed(build: int, page: String)

## "" (fermo), checking, uptodate, failed, rejected (firma non valida), broken (pacchetto già caduto),
## downloading, ready, full, restarting: lo legge il riquadro del menu
var status := ""
## della versione trovata: build, note, page
var info := {}
var auto_restart := false
## per i test: se valido si chiama questo al posto di riavviare davvero
var restart_hook := Callable()
var manifest_url := "https://github.com/%s/releases/latest/download/%s" % [Version.REPO, MANIFEST]
## per i test: chiave e tetto del download
var public_key := PUBLIC_KEY
var max_pck_bytes := MAX_PCK_BYTES
var _http: HTTPRequest


## Solo nelle versioni esportate (non dall'editor né nei test).
static func enabled() -> bool:
	return OS.has_feature("template")


static func engine_version() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d" % [v.major, v.minor, v.patch]


static func pck_path(build: int) -> String:
	return "%s/meditaly-b%d.pck" % [DIR, build]


## Il menu è pronto: l'avvio con il pacchetto caricato è andato, boot.gd può riprovarlo la prossima volta.
static func mark_ok() -> void:
	if FileAccess.file_exists(SENTINEL):
		DirAccess.remove_absolute(SENTINEL)


## La firma (RSA, SHA-256, PKCS#1 v1.5 come `openssl dgst -sha256 -sign`) di `data` è di questa chiave?
static func verify(data: PackedByteArray, sig: PackedByteArray, pem: String) -> bool:
	if data.is_empty() or sig.is_empty():
		return false
	var key := CryptoKey.new()
	if key.load_from_string(pem, true) != OK:
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), sig, key)


static func _rejected(sha: String) -> bool:
	return FileAccess.file_exists(REJECTED) and sha in FileAccess.get_file_as_string(REJECTED).split("\n", false)


## Il pacchetto scaricato più recente, se è più nuovo di questa versione; "" altrimenti.
## Cancella quelli più vecchi (quello che sta girando resta).
static func newest_downloaded() -> String:
	var best := 0
	var d := DirAccess.open(DIR)
	if d == null:
		return ""
	for f in d.get_files():
		var m := RegEx.create_from_string("^meditaly-b(\\d+)\\.pck$").search(f)
		if m == null:
			if f.ends_with(".part") or (f.ends_with(".pck.ok") and not d.file_exists(f.trim_suffix(".ok"))):
				d.remove(f)
			continue
		var b := m.get_string(1).to_int()
		if b < Version.build():
			d.remove(f)
			d.remove(f + ".ok")
		elif b > best and d.file_exists(f + ".ok"):
			best = b
	return pck_path(best) if best > Version.build() else ""


## Riavvia subito il gioco: la nuova istanza parte con il pacchetto scaricato.
func restart() -> void:
	status = "restarting"
	if restart_hook.is_valid():
		restart_hook.call()
		return
	if OS.create_instance(PackedStringArray()) > 0:
		get_tree().quit()
	else:
		status = "ready"  # non è ripartito: resta il pulsante, si può chiudere e riaprire a mano


func _ready() -> void:
	if enabled():
		newest_downloaded()  # fa pulizia dei pacchetti superati
		check()


## Quanto è stato scaricato del pacchetto, da 0 a 1 (0 se non si sa).
func progress() -> float:
	if status != "downloading" or not is_instance_valid(_http) or _http.get_body_size() <= 0:
		return 0.0
	return clampf(float(_http.get_downloaded_bytes()) / _http.get_body_size(), 0.0, 1.0)


## Controlla l'ultimo Release e, se c'è un pacchetto nuovo, lo scarica. Con `manual` (il pulsante
## «Cerca aggiornamenti») appena è pronto il gioco si riavvia da solo; al controllo d'avvio no.
func check(manual := false) -> void:
	if status in ["checking", "downloading", "restarting"]:
		auto_restart = auto_restart or manual
		return
	auto_restart = manual
	status = "checking"
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	_http.body_size_limit = MAX_MANIFEST_BYTES
	add_child(_http)
	var body := await _fetch(manifest_url)
	var sig := PackedByteArray()
	if not body.is_empty():
		sig = await _fetch(manifest_url + ".sig")
	var m: Variant = null
	if body.is_empty():
		status = "failed"  # niente rete o niente Release: si gioca con quello che c'è
	elif not verify(body, sig, public_key):
		status = "rejected"
		push_warning("Aggiornamento ignorato: %s senza firma valida" % manifest_url)
	else:
		m = JSON.parse_string(body.get_string_from_utf8())
		if m is Dictionary:
			await _handle(m)
		else:
			status = "failed"
	_http.queue_free()
	if status == "ready" and auto_restart:
		restart()


## Il corpo di una risposta 200, vuoto se è andata male.
func _fetch(url: String) -> PackedByteArray:
	if _http.request(url) != OK:
		return PackedByteArray()
	var r: Array = await _http.request_completed
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()


## Dove si scarica il gioco intero: l'ultimo Release con le build, non l'ultimo in assoluto.
static func full_page(m: Dictionary) -> String:
	var c: Variant = m.get("completa")
	var url := str(c.get("url", "")) if c is Dictionary else ""
	if url.begins_with("https://github.com/%s/releases/" % Version.REPO):
		return url
	return "https://github.com/%s/releases/latest" % Version.REPO


func _handle(m: Dictionary) -> void:
	var build := int(m.get("build", 0))
	if build <= Version.build():
		status = "uptodate"
		return
	info = {"build": build, "note": str(m.get("note", "")), "page": full_page(m)}
	var entry: Variant = (m.get("pck", {}) as Dictionary).get(OS.get_name())
	if str(m.get("engine", "")) != engine_version() or not entry is Dictionary:
		status = "full"
		full_needed.emit(build, info.page)
		return
	var sha := str(entry.get("sha256", "")).to_lower()
	if sha.length() != 64:
		status = "failed"
		return
	if _rejected(sha):
		status = "broken"  # questo pacchetto ha già fatto cadere il gioco qui: si aspetta il prossimo
		push_warning("Aggiornamento b%d non riscaricato: aveva fatto cadere il gioco" % build)
		return
	var dest := pck_path(build)
	if not (FileAccess.file_exists(dest) and FileAccess.get_sha256(dest) == sha):
		DirAccess.make_dir_recursive_absolute(DIR)
		DirAccess.remove_absolute(dest + ".ok")
		var part := dest + ".part"
		status = "downloading"
		_http.download_file = part
		_http.timeout = 600.0
		_http.body_size_limit = max_pck_bytes
		var ok := _http.request(str(entry.get("url", ""))) == OK
		if ok:
			var r: Array = await _http.request_completed
			ok = r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 and FileAccess.get_sha256(part) == sha
		_http.download_file = ""
		_http.body_size_limit = MAX_MANIFEST_BYTES
		if not ok:
			DirAccess.remove_absolute(part)  # scaricato a metà, troppo grande o diverso dal Release: si riprova
			status = "failed"
			return
		DirAccess.remove_absolute(dest)  # su Windows rename non sovrascrive
		if DirAccess.rename_absolute(part, dest) != OK:
			DirAccess.remove_absolute(part)
			status = "failed"
			return
	# solo ora boot.gd può caricarlo: firma del manifesto e sha256 del file sono stati controllati
	var okf := FileAccess.open(dest + ".ok", FileAccess.WRITE)
	if okf == null:
		status = "failed"
		return
	okf.store_string(sha)
	okf.close()
	status = "ready"
	update_ready.emit(build, info.note)
