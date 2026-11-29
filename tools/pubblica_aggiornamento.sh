#!/bin/bash
# Pubblica un aggiornamento: chi ha già il gioco lo scarica da solo al prossimo avvio (vedi scripts/updater.gd).
#   tools/pubblica_aggiornamento.sh "Cosa cambia, in una riga"            solo i contenuti (.pck, pochi MB)
#   tools/pubblica_aggiornamento.sh --completa "Cosa cambia, in una riga"  anche le build intere Mac e Windows
# Serve --completa quando cambia la versione di Godot o le impostazioni di esportazione: i giocatori
# con un motore diverso vedono «Scarica» e prendono la build intera dal Release.
# Il manifesto aggiornamento.json è firmato con la chiave privata in $CHIAVE (fuori dal repo, chmod 600):
# il gioco lo accetta solo se la firma torna con la chiave pubblica scritta in scripts/updater.gd.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot 2.app/Contents/MacOS/Godot}"
CHIAVE="${MEDITALY_CHIAVE:-$HOME/.config/meditaly/aggiornamenti_privata.pem}"
FULL=0
if [ "${1:-}" = "--completa" ]; then FULL=1; shift; fi
NOTE="${1:-}"
[ -n "$NOTE" ] || { sed -n 2,6p "$0"; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "Ci sono modifiche non salvate: fai prima il commit."; exit 1; }
REPO=$(sed -nE 's/^const REPO := "(.*)"/\1/p' scripts/version.gd)
OLD=$(tr -d '[:space:]' < version.txt)
NEW=$((OLD + 1))
TAG="b$NEW"

# La chiave privata: senza, i giocatori ignorerebbero il Release. La pubblica è quella dentro updater.gd.
[ -r "$CHIAVE" ] || { echo "Manca la chiave privata per firmare: $CHIAVE"; echo "Va recuperata dal backup (non è nel repo). Se è persa serve una chiave nuova in scripts/updater.gd e una build --completa."; exit 1; }
PUB=$(mktemp)
trap 'rm -f "$PUB"' EXIT
sed -n '/-----BEGIN PUBLIC KEY-----/,/-----END PUBLIC KEY-----/p' scripts/updater.gd | sed 's/^.*-----BEGIN/-----BEGIN/' > "$PUB"
[ "$(openssl pkey -in "$CHIAVE" -pubout 2>/dev/null)" = "$(cat "$PUB")" ] || { echo "La chiave $CHIAVE non corrisponde a quella pubblica in scripts/updater.gd: i giocatori rifiuterebbero l'aggiornamento."; exit 1; }

# I test headless prima di tutto: un aggiornamento rotto arriva a tutti da solo.
if [ -f tests/run_all.sh ]; then
	echo "== Test"
	GODOT="$GODOT" bash tests/run_all.sh || { echo "I test non passano: non pubblico."; exit 1; }
else
	echo "ATTENZIONE: manca tests/run_all.sh, pubblico senza far girare i test."
fi

# «Scarica» deve portare all'ultimo Release con le build intere, non all'ultimo in assoluto.
if [ $FULL = 1 ]; then
	COMPLETA="$TAG"
else
	COMPLETA=$(gh release download --repo "$REPO" --pattern aggiornamento.json --output - 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin).get("completa",{}).get("tag",""))' 2>/dev/null || true)
	# manifesti di prima di questo campo: si cerca il Release più recente con la build Mac intera
	[ -n "$COMPLETA" ] || COMPLETA=$(gh api "repos/$REPO/releases?per_page=100" -q '[.[] | select(.draft|not) | select(any(.assets[]; .name=="Signori_d_Italia_Mac.zip"))][0].tag_name // ""' 2>/dev/null || true)
	[ -n "$COMPLETA" ] || { echo "Non trovo nessun Release con le build intere (serve gh collegato): usa --completa."; exit 1; }
fi
echo "== «Scarica» porterà al Release $COMPLETA"
ENGINE=$("$GODOT" --version | python3 -c 'import sys,re; p=re.findall(r"\d+", sys.stdin.read().split(".stable")[0].split("-")[0]); print(".".join((p+["0","0"])[:3]))')
OUT="build/aggiornamento/$TAG"

echo "$NEW" > version.txt
trap 'git checkout -- version.txt; echo "Interrotto: versione riportata a $OLD."' ERR
rm -rf "$OUT" && mkdir -p "$OUT"

echo "== Versione $NEW (Godot $ENGINE): esporto i pacchetti"
for P in macOS Windows; do
	"$GODOT" --headless --path . --export-pack "$P" "$OUT/meditaly-$TAG-$P.pck" > "$OUT/export-$P.log" 2>&1
	[ -s "$OUT/meditaly-$TAG-$P.pck" ] || { echo "Esportazione $P fallita, vedi $OUT/export-$P.log"; false; }
done

ASSETS=("$OUT/meditaly-$TAG-macOS.pck" "$OUT/meditaly-$TAG-Windows.pck")
if [ $FULL = 1 ]; then
	echo "== Build intere"
	APP="$OUT/mac/Signori d'Italia.app"
	mkdir -p "$OUT/mac" "$OUT/windows"
	"$GODOT" --headless --path . --export-release "macOS" "$APP" > "$OUT/export-mac.log" 2>&1
	EXE=$(ls "$APP/Contents/MacOS/"* | head -1)
	lipo "$EXE" -thin arm64 -output "$EXE.arm64" && mv "$EXE.arm64" "$EXE" && chmod +x "$EXE"
	codesign --force --deep -s - "$APP"
	ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/Signori_d_Italia_Mac.zip"
	# Mac Intel: renderer Mobile (tag intel_mac nel preset) e grafica Leggera di partenza
	IAPP="$OUT/intel/Signori d'Italia.app"
	mkdir -p "$OUT/intel"
	"$GODOT" --headless --path . --export-release "macOS Intel" "$IAPP" > "$OUT/export-intel.log" 2>&1
	IEXE=$(ls "$IAPP/Contents/MacOS/"* | head -1)
	lipo "$IEXE" -thin x86_64 -output "$IEXE.x86" && mv "$IEXE.x86" "$IEXE" && chmod +x "$IEXE"
	codesign --force --deep -s - "$IAPP"
	ditto -c -k --sequesterRsrc --keepParent "$IAPP" "$OUT/Signori_d_Italia_Mac_Intel.zip"
	"$GODOT" --headless --path . --export-release "Windows" "$OUT/windows/Signori d'Italia.exe" > "$OUT/export-win.log" 2>&1
	(cd "$OUT/windows" && zip -qr ../Signori_d_Italia_Windows.zip .)
	ASSETS+=("$OUT/Signori_d_Italia_Mac.zip" "$OUT/Signori_d_Italia_Mac_Intel.zip" "$OUT/Signori_d_Italia_Windows.zip")
fi

python3 - "$OUT" "$TAG" "$NEW" "$ENGINE" "$REPO" "$NOTE" "$COMPLETA" <<'PY'
import hashlib, json, sys
out, tag, build, engine, repo, note, completa = sys.argv[1:]
pck = {}
for p in ("macOS", "Windows"):
    name = f"meditaly-{tag}-{p}.pck"
    sha = hashlib.sha256(open(f"{out}/{name}", "rb").read()).hexdigest()
    pck[p] = {"url": f"https://github.com/{repo}/releases/download/{tag}/{name}", "sha256": sha}
json.dump({"build": int(build), "engine": engine, "note": note, "pck": pck,
           "completa": {"tag": completa, "url": f"https://github.com/{repo}/releases/tag/{completa}"}},
          open(f"{out}/aggiornamento.json", "w"), ensure_ascii=False, indent=1)
PY

# La firma va sui byte esatti del file: dopo non si tocca più.
openssl dgst -sha256 -sign "$CHIAVE" -out "$OUT/aggiornamento.json.sig" "$OUT/aggiornamento.json"
openssl dgst -sha256 -verify "$PUB" -signature "$OUT/aggiornamento.json.sig" "$OUT/aggiornamento.json" > /dev/null \
	|| { echo "La firma appena fatta non si verifica: non pubblico."; false; }

ASSETS+=("$OUT/aggiornamento.json" "$OUT/aggiornamento.json.sig")
# Il comando del Release anche in un file: se qualcosa va storto dopo il commit si rilancia da lì.
RELEASE=(gh release create "$TAG" "${ASSETS[@]}" --repo "$REPO" --title "Versione $NEW" --notes "$NOTE" --latest)
printf '%q ' "${RELEASE[@]}" > "$OUT/riprova_release.sh"
echo >> "$OUT/riprova_release.sh"

echo "== Commit, tag e Release $TAG"
git commit -q -am "Versione $NEW: $NOTE"
trap - ERR
git tag "$TAG"
if ! git push -q origin HEAD "$TAG"; then
	echo
	echo "PUSH FALLITO. Commit e tag $TAG sono solo in locale; il Release non c'è, i giocatori non vedono niente."
	echo "Per riprovare (rete, permessi):"
	echo "  git push origin HEAD $TAG && bash $OUT/riprova_release.sh"
	echo "Per annullare tutto in locale (version.txt torna a $OLD):"
	echo "  git tag -d $TAG && git reset --hard HEAD~1"
	exit 1
fi
if ! "${RELEASE[@]}"; then
	echo
	echo "RELEASE FALLITO. Commit e tag $TAG sono già su GitHub; il Release no (o è a metà)."
	echo "Se su GitHub c'è un Release $TAG incompleto, cancellalo tenendo il tag:"
	echo "  gh release delete $TAG --repo $REPO --yes"
	echo "Poi rifallo con gli stessi file (già firmati):"
	echo "  bash $OUT/riprova_release.sh"
	echo "Non rilanciare questo script: alzerebbe di nuovo la versione."
	exit 1
fi
echo "Pubblicata la versione $NEW: i giocatori la ricevono al prossimo avvio."
