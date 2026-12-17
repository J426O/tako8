#!/bin/bash
#
# tako_package.sh – Päckchen für eine KI wie ChatGPT schnüren und ihre
#                   Ergebnisse wieder an die richtige Stelle legen
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.0
# Datum:    2026-12-17
#
# Beschreibung:
#   --alle packt alle Animationen, die im Terminal noch nicht geprüft sind,
#   in ein ZIP-Archiv: je Animation ein Unterordner mit der .txt, der
#   notes.md und einer TASK.md mit genau einem Auftrag, dazu RULES.md,
#   FORMAT.md und eine Anleitung. Das Archiv entsteht jedes Mal frisch aus
#   dem aktuellen Stand und landet in den Downloads, nicht im Projekt.
#   --zurueck legt eine fertige .txt an die Stelle der Animation, prüft sie
#   und sagt, ob Anfang und Ende jetzt stimmen.
#
# Woher der Auftrag kommt, in dieser Reihenfolge:
#   1. Abschnitt "## Auftrag" in notes.md
#   2. Abschnitt "## Was noch zu tun ist" in notes.md
#   3. Abschnitt "## Offene Frage" in notes.md: die KI fragt erst Jango
#   4. sonst: erst nichts ändern, ansehen und Jango fragen
#
# Aufruf:
#   ./tools/tako_package.sh --alle               Archiv aller ungeprüften
#   ./tools/tako_package.sh --zurueck <datei>    fertige .txt übernehmen
#   ./tools/tako_package.sh --hilfe              Hilfe anzeigen (auch -h)
#
# Rückgabewert:
#   0    Archiv geschrieben, Datei übernommen oder Hilfe angezeigt
#   1    unbekannter Parameter, Datei fehlt oder ist fehlerhaft, nichts zu
#        packen, Start als root
#
# Voraussetzungen:
#   Bash ab 4.2; zip oder python3 für das Archiv.
#
# Dateien:
#   tools/tako_package.sh    dieses Script
#   tools/tako_common.sh     gemeinsamer Code, liegt daneben
#   catalog.txt              welche Animationen geprüft sind
#   packages.md              Reihenfolge der Päckchen
#
# Änderungen in 1.0:
#   - erste Version: Archiv mit Unterpäckchen für alle ungeprüften
#     Animationen, Übernahme einer fertigen .txt mit Prüfung

# Backticks in den geschriebenen Texten sind Markdown, keine Befehle,
# deshalb kein Hinweis dazu
# shellcheck disable=SC2016

# ---------------------------------------------------------------
# Abschnitt 1: Einstellungen
# ---------------------------------------------------------------

# Version des Scripts
VERSION="1.0"

# Zeichenzählung in UTF-8
export LC_CTYPE=C.UTF-8

# Farben für eigene Meldungen
ROT=$'\e[1;31m'
GRUEN=$'\e[32m'
GELB=$'\e[33m'
GEDAEMPFT=$'\e[2m'
RESET=$'\e[0m'

# Scriptordner, Projektordner und eigener Dateiname
SCRIPT_ORDNER="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJEKT_ORDNER="$(cd -- "$SCRIPT_ORDNER/.." && pwd -P)"
SCRIPT_NAME="$(basename -- "${BASH_SOURCE[0]}")"
ANIM_ORDNER="$PROJEKT_ORDNER/animations"
KATALOG="$PROJEKT_ORDNER/catalog.txt"
PAKETE="$PROJEKT_ORDNER/packages.md"

# ---------------------------------------------------------------
# Abschnitt 2: Hilfsfunktionen
# ---------------------------------------------------------------

# Gemeinsamer Code: Animationsdatei lesen, Anfang und Ende prüfen
# shellcheck source-path=SCRIPTDIR source=tako_common.sh
source "$SCRIPT_ORDNER/tako_common.sh"

# Hilfe anzeigen
# Aufruf:   hilfe_zeigen
hilfe_zeigen() {
    echo "$SCRIPT_NAME $VERSION"
    echo "Aufruf: ./tools/$SCRIPT_NAME --alle | --zurueck <datei.txt> | --hilfe"
    echo
    echo "  --alle              alle Animationen ohne Häkchen als ZIP mit"
    echo "                      Unterpäckchen in die Downloads legen"
    echo "  --zurueck <datei>   eine fertige .txt an ihre Stelle legen und prüfen"
    echo "  --hilfe             Diese Hilfe anzeigen"
}

# Leerzeichen vorne und hinten entfernen
# Aufruf:   trimmen "Text"
# Ergebnis: GETRIMMT
trimmen() {
    GETRIMMT=$1
    GETRIMMT=${GETRIMMT#"${GETRIMMT%%[![:space:]]*}"}
    GETRIMMT=${GETRIMMT%"${GETRIMMT##*[![:space:]]}"}
}

# Ordner, in den das Archiv kommt: der Downloads-Ordner des Benutzers
# Aufruf:   ziel_ordner
# Ergebnis: ZIEL
ziel_ordner() {
    ZIEL=""
    command -v xdg-user-dir >/dev/null 2>&1 && ZIEL=$(xdg-user-dir DOWNLOAD 2>/dev/null)
    [ -d "$ZIEL" ] || ZIEL="$HOME/Downloads"
    [ -d "$ZIEL" ] || ZIEL="$HOME"
}

# Einen Abschnitt "## Überschrift" aus einer notes.md lesen
# Aufruf:   abschnitt_lesen <datei> "Überschrift"
# Ergebnis: ABSCHNITT (Text ohne Überschrift, leer = nicht vorhanden)
abschnitt_lesen() {
    local zeile drin=0
    ABSCHNITT=""
    [ -f "$1" ] || return
    while IFS= read -r zeile; do
        if (( drin )); then
            [[ $zeile == "## "* ]] && break
            ABSCHNITT+="$zeile"$'\n'
        elif [ "$zeile" = "## $2" ]; then
            drin=1
        fi
    done < "$1"
    trimmen "$ABSCHNITT"
    ABSCHNITT=$GETRIMMT
}

# Katalog lesen: Ordner, Name, Status und Prüfung im Terminal
# Aufruf:   katalog_lesen
# Ergebnis: K_ORDNER, K_NAME, K_STATUS, K_KITTY
katalog_lesen() {
    local zeile ordner name status kitty rest
    K_ORDNER=(); K_NAME=(); K_STATUS=(); K_KITTY=()
    while IFS= read -r zeile || [ -n "$zeile" ]; do
        [[ -z ${zeile//[[:space:]]/} || $zeile == \#* ]] && continue
        IFS='|' read -r ordner name status kitty rest <<< "$zeile"
        trimmen "$ordner"; K_ORDNER+=("$GETRIMMT")
        trimmen "$name"; K_NAME+=("$GETRIMMT")
        trimmen "$status"; K_STATUS+=("$GETRIMMT")
        trimmen "$kitty"; K_KITTY+=("$GETRIMMT")
    done < "$KATALOG"
}

# Auftrag für eine Animation zusammenstellen
# Aufruf:   auftrag_bauen <index im Katalog>
# Ergebnis: AUFTRAG_ART (auftrag, frage, ansehen), AUFTRAG_TEXT
auftrag_bauen() {
    local i=$1 notes="$ANIM_ORDNER/${K_ORDNER[$1]}/notes.md"
    abschnitt_lesen "$notes" "Auftrag"
    if [ -n "$ABSCHNITT" ]; then
        AUFTRAG_ART=auftrag; AUFTRAG_TEXT=$ABSCHNITT; return
    fi
    abschnitt_lesen "$notes" "Was noch zu tun ist"
    if [ -n "$ABSCHNITT" ]; then
        AUFTRAG_ART=auftrag; AUFTRAG_TEXT=$ABSCHNITT; return
    fi
    abschnitt_lesen "$notes" "Offene Frage"
    if [ -n "$ABSCHNITT" ]; then
        AUFTRAG_ART=frage; AUFTRAG_TEXT=$ABSCHNITT; return
    fi
    AUFTRAG_ART=ansehen
    AUFTRAG_TEXT=""
    [ "${K_STATUS[i]}" = entwurf ] && AUFTRAG_TEXT="Die Animation ist ein Entwurf und noch nicht freigegeben."
}

# TASK.md für ein Unterpäckchen schreiben
# Aufruf:   task_schreiben <index im Katalog> <nummer> <ziel.md>
task_schreiben() {
    local i=$1 nr=$2 ziel=$3 ordner=${K_ORDNER[$1]} warnung
    {
        printf '# Päckchen %s – %s\n\n' "$nr" "${K_NAME[i]}"
        printf 'Bearbeite nur dieses Unterpäckchen, keine andere Animation. Es gelten\n'
        printf 'RULES.md und FORMAT.md aus dem Hauptordner des Archivs.\n\n'
        printf -- '- Datei: `%s.txt`\n' "$ordner"
        printf -- '- Status: %s\n\n' "${K_STATUS[i]}"
        case $AUFTRAG_ART in
            auftrag)
                printf '## Auftrag\n\n%s\n\n' "$AUFTRAG_TEXT"
                printf 'Der übrige Ablauf bleibt, wie er ist.\n\n' ;;
            frage)
                printf '## Erst fragen, dann bauen\n\n'
                printf 'Ändere noch nichts. Stelle Jango diese Frage und warte auf seine Antwort:\n\n'
                printf '> %s\n\n' "$AUFTRAG_TEXT"
                printf 'Erst nach seiner Antwort die Animation ändern.\n\n' ;;
            ansehen)
                printf '## Erst ansehen, nichts ändern\n\n'
                [ -n "$AUFTRAG_TEXT" ] && printf '%s\n\n' "$AUFTRAG_TEXT"
                printf 'Für diese Animation gibt es noch keinen Auftrag. Ändere nichts.\n'
                printf 'Sieh dir die Animation gegen RULES.md an und nenne Jango in\n'
                printf 'höchstens 5 Sätzen, was dir auffällt. Frage ihn, was er ändern\n'
                printf 'möchte. Erst nach seiner Antwort ändern.\n\n' ;;
        esac
        if datei_lesen "$ANIM_ORDNER/$ordner/$ordner.txt" 2>/dev/null; then
            anfang_ende_pruefen
            if (( ${#WARNUNGEN[@]} )); then
                printf '## Hinweise aus der Prüfung\n\n'
                for warnung in "${WARNUNGEN[@]}"; do
                    printf -- '- %s\n' "$warnung"
                done
                printf '\n'
            fi
        fi
        printf '## Zurückgeben\n\n'
        printf '1. Nur die geänderte `%s.txt`, vollständig, als Datei.\n' "$ordner"
        printf '2. Darunter höchstens 5 Zeilen: was geändert wurde.\n'
        printf '3. Einen Vorschlag für einen Absatz in `notes.md`, als Text zum Kopieren.\n\n'
        printf 'Kein ZIP, keine weiteren Dateien.\n'
    } > "$ziel"
}

# Anleitung im Hauptordner des Archivs
# Aufruf:   anleitung_schreiben <ziel.md> <anzahl>
anleitung_schreiben() {
    cat > "$1" <<EOF
# TAKO-8 – Päckchen vom $(printf '%(%Y-%m-%d)T' -1)

Dieses Archiv enthält $2 Unterpäckchen, je eine Animation. Für alle gelten
RULES.md und FORMAT.md in diesem Ordner.

## Für die KI

- Bearbeite immer nur **ein** Unterpäckchen pro Runde, und nur das, das
  Jango nennt, zum Beispiel "Mach jetzt nur 01_bad_encounter".
- Lies dafür die TASK.md in diesem Unterordner. Sie sagt, ob du ändern,
  erst fragen oder nur ansehen sollst.
- Gib nur die geänderte .txt zurück, wie es in TASK.md steht.
- Ändere nie eine andere Animation und lege keine neuen Dateien an.

## Für Jango

1. Archiv hochladen und der KI sagen: "Mach jetzt nur 01_…".
2. Die zurückgegebene .txt herunterladen.
3. \`./tools/tako_package.sh --zurueck <datei.txt>\`
4. \`./tools/tako_playground.sh\`: ansehen, mit O abnehmen.
5. \`./tools/tako_save.sh "<Name> überarbeitet"\`
EOF
}

# Archiv aus einem Ordner schreiben, mit zip oder python3
# Aufruf:   archiv_schreiben <quellordner> <ziel.zip>
archiv_schreiben() {
    local quelle=$1 ziel=$2 name
    name=$(basename -- "$quelle")
    rm -f "$ziel"
    if command -v zip >/dev/null 2>&1; then
        (cd "$(dirname -- "$quelle")" && zip -qr "$ziel" "$name")
    elif command -v python3 >/dev/null 2>&1; then
        (cd "$(dirname -- "$quelle")" && python3 -m zipfile -c "$ziel" "$name")
    else
        fehler "Weder zip noch python3 gefunden. Installieren mit: sudo apt install zip"
        return 1
    fi
}

# ---------------------------------------------------------------
# Abschnitt 3: Archiv aller ungeprüften Animationen
# ---------------------------------------------------------------

# Aufruf:   alle_packen
alle_packen() {
    local i ordner nr=0 nr2 art tmp wurzel datum zip_datei
    local -a reihe=() auftrag=() ueber=() frage=() rest=()
    katalog_lesen
    # Ungeprüfte Animationen nach Art des Auftrags sortieren
    for ((i = 0; i < ${#K_ORDNER[@]}; i++)); do
        [ "${K_KITTY[i]}" = ok ] && continue
        [ -f "$ANIM_ORDNER/${K_ORDNER[i]}/${K_ORDNER[i]}.txt" ] || continue
        auftrag_bauen "$i"
        abschnitt_lesen "$ANIM_ORDNER/${K_ORDNER[i]}/notes.md" "Auftrag"
        if [ -n "$ABSCHNITT" ]; then
            auftrag+=("$i")
        elif [ "$AUFTRAG_ART" = auftrag ]; then
            ueber+=("$i")
        elif [ "$AUFTRAG_ART" = frage ]; then
            frage+=("$i")
        else
            rest+=("$i")
        fi
    done
    # Aufträge in der Reihenfolge von packages.md
    if [ -f "$PAKETE" ]; then
        while read -r ordner; do
            for i in "${auftrag[@]}"; do
                [ "${K_ORDNER[i]}" = "$ordner" ] && reihe+=("$i")
            done
        done < <(grep -o '`[a-z0-9_]*`' "$PAKETE" | tr -d '`')
    fi
    for i in "${auftrag[@]}"; do
        [[ " ${reihe[*]} " == *" $i "* ]] || reihe+=("$i")
    done
    reihe+=("${ueber[@]}" "${frage[@]}" "${rest[@]}")
    if (( ${#reihe[@]} == 0 )); then
        echo "Alle Animationen sind im Terminal geprüft, nichts zu packen."
        return 0
    fi

    printf -v datum '%(%Y-%m-%d)T' -1
    tmp=$(mktemp -d) || return 1
    wurzel="$tmp/tako8_packages_$datum"
    mkdir -p "$wurzel"
    cp "$PROJEKT_ORDNER/RULES.md" "$PROJEKT_ORDNER/FORMAT.md" "$wurzel/"
    for i in "${reihe[@]}"; do
        nr=$((nr + 1))
        printf -v nr2 '%02d' "$nr"
        ordner=${K_ORDNER[i]}
        mkdir -p "$wurzel/${nr2}_$ordner"
        cp "$ANIM_ORDNER/$ordner/$ordner.txt" "$wurzel/${nr2}_$ordner/"
        [ -f "$ANIM_ORDNER/$ordner/notes.md" ] && cp "$ANIM_ORDNER/$ordner/notes.md" "$wurzel/${nr2}_$ordner/"
        auftrag_bauen "$i"
        task_schreiben "$i" "$nr2" "$wurzel/${nr2}_$ordner/TASK.md"
        case $AUFTRAG_ART in
            auftrag) art="Auftrag" ;;
            frage)   art="erst fragen" ;;
            *)       art="nur ansehen" ;;
        esac
        printf '  %s %-24s %s%s%s\n' "$nr2" "$ordner" "$GEDAEMPFT" "$art" "$RESET"
    done
    anleitung_schreiben "$wurzel/README.md" "$nr"
    ziel_ordner
    zip_datei="$ZIEL/tako8_packages_$datum.zip"
    if ! archiv_schreiben "$wurzel" "$zip_datei"; then
        rm -rf "$tmp"
        return 1
    fi
    rm -rf "$tmp"
    echo
    printf '%s✔%s %d Unterpäckchen in %s\n' "$GRUEN" "$RESET" "$nr" "$zip_datei"
    return 0
}

# ---------------------------------------------------------------
# Abschnitt 4: Fertige Datei übernehmen
# ---------------------------------------------------------------

# Aufruf:   datei_uebernehmen <datei.txt>
datei_uebernehmen() {
    local datei=$1 ordner name i ziel inhalt warnung
    if [ ! -f "$datei" ]; then
        fehler "Datei nicht gefunden: $datei"
        return 1
    fi
    if ! datei_lesen "$datei"; then
        fehler "Die Datei hat Fehler und wurde nicht übernommen."
        return 1
    fi
    # Zugehörige Animation über den Namen in der Datei finden
    katalog_lesen
    ordner=""
    for ((i = 0; i < ${#K_ORDNER[@]}; i++)); do
        [ "${K_NAME[i]}" = "$A_NAME" ] && ordner=${K_ORDNER[i]}
    done
    if [ -z "$ordner" ]; then
        name=$(basename -- "$datei" .txt)
        name=${name%%[ (]*}
        [ -d "$ANIM_ORDNER/$name" ] && ordner=$name
    fi
    if [ -z "$ordner" ]; then
        fehler "Keine Animation zu \"$A_NAME\" im Katalog gefunden, nichts übernommen."
        return 1
    fi
    ziel="$ANIM_ORDNER/$ordner/$ordner.txt"
    if cmp -s "$datei" "$ziel"; then
        echo "Die Datei ist gleich wie $ordner/$ordner.txt, nichts verändert."
        return 0
    fi
    cat "$datei" > "$ziel"
    printf '%s✔%s übernommen: animations/%s/%s.txt %s%d Bilder%s\n' "$GRUEN" "$RESET" "$ordner" "$ordner" "$GEDAEMPFT" "${#F_MS[@]}" "$RESET"
    anfang_ende_pruefen
    if (( ${#WARNUNGEN[@]} )); then
        for warnung in "${WARNUNGEN[@]}"; do
            printf '  %s▲ %s%s\n' "$GELB" "$warnung" "$RESET"
        done
    else
        printf '  %s✔%s Anfang und Ende passen.\n' "$GRUEN" "$RESET"
    fi
    # Geändert: im Katalog wieder als ungeprüft führen
    if grep -q "^$ordner .*| ok    |" "$KATALOG"; then
        inhalt=$(sed "s/^\($ordner .*\)| ok    |/\1| offen |/" "$KATALOG")
        printf '%s\n' "$inhalt" > "$KATALOG"
        sed -i "s/^- Im Terminal geprüft: .*/- Im Terminal geprüft: noch nicht/" "$ANIM_ORDNER/$ordner/notes.md"
    fi
    echo
    echo "Jetzt im Playground ansehen: ./tools/tako_playground.sh"
    return 0
}

# ---------------------------------------------------------------
# Abschnitt 5: Start
# ---------------------------------------------------------------

if [ "$EUID" -eq 0 ]; then
    fehler "Das Script als normaler Benutzer starten, nicht als root."
    exit 1
fi

case ${1:-} in
    --hilfe|-h) hilfe_zeigen; exit 0 ;;
    --alle) alle_packen; exit $? ;;
    --zurueck)
        if [ -z "${2:-}" ]; then
            fehler "Nach --zurueck fehlt die Datei."
            exit 1
        fi
        datei_uebernehmen "$2"; exit $? ;;
    *)
        [ -n "${1:-}" ] && fehler "Unbekannter Parameter: $1"
        echo
        hilfe_zeigen
        exit 1 ;;
esac
