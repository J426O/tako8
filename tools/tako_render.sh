#!/bin/bash
#
# tako_render.sh – eine TAKO-8-Animation im Terminal abspielen und als GIF
#                  zum schnellen Anschauen speichern
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.4
# Datum:    2026-12-17
#
# Beschreibung:
#   Liest die Animationsdatei animations/<name>/<name>.txt, spielt sie im
#   Terminal so ab, wie TAKO später in den Scripts erscheint, und schreibt
#   daneben eine GIF-Datei als Vorschau. Das GIF ist nur zum Anschauen;
#   die einzige Quelle ist die .txt. Den Aufbau der .txt beschreibt
#   FORMAT.md im Hauptordner.
#
# Eingaben beim Abspielen:
#   Enter spielt die Animation noch einmal ab, q beendet.
#
# Aufruf:
#   ./tools/tako_render.sh <name>                abspielen und GIF erzeugen
#   ./tools/tako_render.sh --nur-abspielen <name> nur abspielen
#   ./tools/tako_render.sh --nur-gif <name>      nur das GIF erzeugen
#   ./tools/tako_render.sh --alle                alle GIFs neu erzeugen
#   ./tools/tako_render.sh --pruefen             alle .txt auf Fehler prüfen,
#                                                dazu Hinweise zu Anfang und Ende
#   ./tools/tako_render.sh --rechts <name>       abspielen als TAKO rechts
#   ./tools/tako_render.sh --bilder <name> …     Bilder fertig gezeichnet
#                                                ausgeben, für andere Scripts
#   ./tools/tako_render.sh --hilfe               Hilfe anzeigen (auch -h)
#   <name> ist der Ordnername, z. B. beam_me_up, oder der Pfad zur .txt.
#
# Rückgabewert:
#   0    fertig, mit q beendet oder Hilfe angezeigt; bei --bilder auch,
#        wenn einzelne Animationen fehlen oder fehlerhaft sind
#   1    unbekannter Parameter, Datei fehlt oder ist fehlerhaft,
#        ImageMagick fehlt, Start als root
#   130  mit Ctrl+C abgebrochen
#
# Voraussetzungen:
#   Bash ab 4.2, ein Terminal mit Truecolor wie kitty; für das GIF
#   ImageMagick (convert oder magick), zu installieren mit
#   sudo apt install imagemagick.
#
# Dateien:
#   tools/tako_render.sh           dieses Script
#   tools/tako_common.sh           gemeinsamer Code, liegt daneben
#   animations/<name>/<name>.txt   die Animation
#   animations/<name>/<name>.gif   die Vorschau, wird hier erzeugt
#   FORMAT.md                      Aufbau der .txt
#
# Ausgabe von --bilder, eine Zeile je Eintrag, Teile mit Tab getrennt:
#   F <ms>      ein Bild und wie lange es steht; die ersten vier Zeilen
#               Z danach gehören zu ihm, das erste Bild ist die
#               Ruhe-Pose mit 0
#   Z <zeile>   eine Terminalzeile des Bildes aus halben Blöcken ▀▄ in
#               Truecolor, 10 Zeichen breit bei TAKO in Normalgröße
#   A <name>    Beginn einer Animation, danach ihre Bilder
#   Fehlende oder fehlerhafte Animationen fehlen in der Ausgabe, die
#   Meldung geht auf die Fehlerausgabe.
#
# Änderungen in 1.4:
#   - im Terminal und mit --bilder Umriss und Körper in den Farben des
#     Farbschemas aus ui.sh, das GIF bleibt in TAKOs eigenen Farben
#   - Fehler behoben: VERSION im Code stand noch auf 1.2, der Kopf auf
#     1.3
#
# Änderungen in 1.3:
#   - neu: --bilder gibt die Ruhe-Pose und die Bilder der genannten
#     Animationen fertig gezeichnet aus, für TAKO im Startmenü von
#     collection_starter.sh
#
# Ältere Änderungen: siehe tako8_changelog.txt

# Nicht jede Hilfsvariable wird überall genutzt, deshalb keine Warnung
# für ungenutzte Variablen
# shellcheck disable=SC2034

# ---------------------------------------------------------------
# Abschnitt 1: Einstellungen
# ---------------------------------------------------------------

# Version des Scripts
VERSION="1.4"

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

# Größe eines Pixels im GIF in Bildpunkten
GIF_PIXEL=8

# Hintergrund im GIF, etwa wie ein dunkles Terminal
GIF_HINTERGRUND="#101820"

# Schrift für Zeichen im GIF, z. B. die binäre Scanline
GIF_SCHRIFT="DejaVu-Sans-Mono-Bold"

# ---------------------------------------------------------------
# Abschnitt 2: Hilfsfunktionen
# ---------------------------------------------------------------

# Gemeinsamer Code: Grundfarben, Animationsdatei lesen, Bild bauen
# shellcheck source-path=SCRIPTDIR source=tako_common.sh
source "$SCRIPT_ORDNER/tako_common.sh"

# Hilfe anzeigen
# Aufruf:   hilfe_zeigen
hilfe_zeigen() {
    echo "$SCRIPT_NAME $VERSION"
    echo "Aufruf: ./tools/$SCRIPT_NAME [Option] <name>"
    echo
    echo "  <name>                  abspielen und GIF erzeugen"
    echo "  --nur-abspielen <name>  nur im Terminal abspielen"
    echo "  --nur-gif <name>        nur das GIF erzeugen"
    echo "  --alle                  alle GIFs neu erzeugen"
    echo "  --pruefen               alle Animationsdateien auf Fehler prüfen,"
    echo "                          dazu Hinweise zu Anfang und Ende"
    echo "  --rechts                beim Abspielen TAKO rechts, gespiegelt"
    echo "  --bilder <name> …       Ruhe-Pose und Bilder fertig gezeichnet"
    echo "                          ausgeben, für andere Scripts"
    echo "  --hilfe                 Diese Hilfe anzeigen"
    echo
    echo "<name> ist der Ordnername unter animations, z. B. beam_me_up, oder"
    echo "der Pfad zur .txt. Beim Abspielen: Enter noch einmal, q beenden."
}

# Datei einer Animation zu einem Namen oder Pfad suchen
# Aufruf:   datei_finden <name|pfad>
# Ergebnis: ANIM_DATEI; Rückgabewert 1 = nicht gefunden
datei_finden() {
    local name=$1
    name=${name%/}
    if [ -f "$name" ]; then
        ANIM_DATEI=$name
        return 0
    fi
    name=${name##*/}
    name=${name%.txt}
    if [ -f "$ANIM_ORDNER/$name/$name.txt" ]; then
        ANIM_DATEI="$ANIM_ORDNER/$name/$name.txt"
        return 0
    fi
    fehler "Animation nicht gefunden: $1"
    echo "Ordnernamen stehen unter animations, z. B. beam_me_up." >&2
    return 1
}

# ---------------------------------------------------------------
# Abschnitt 3: Abspielen im Terminal
# ---------------------------------------------------------------

# Terminal wiederherstellen
# Aufruf:   terminal_zurueck
terminal_zurueck() {
    [ -n "$ALTES_STTY" ] && stty "$ALTES_STTY" 2>/dev/null
    printf '\e[0m\e[?25h\e[?1049l'
}

# Die gelesene Animation im Terminal abspielen
# Aufruf:   abspielen
abspielen() {
    local n anzahl=${#F_MS[@]} spalten zeilen taste ms warte
    local -a bilder=()
    if [ ! -t 0 ] || [ ! -t 1 ]; then
        fehler "Zum Abspielen wird ein Terminal gebraucht."
        return 1
    fi
    read -r zeilen spalten < <(stty size 2>/dev/null)
    zeilen=${zeilen:-0}
    spalten=${spalten:-0}
    if (( spalten < A_BREITE + 4 || zeilen < 10 )); then
        fehler "Das Fenster ist zu klein: gebraucht $((A_BREITE + 4))c×10c, da sind ${spalten}c×${zeilen}c."
        return 1
    fi
    # Alle Bilder vorher bauen, damit das Abspielen nicht ruckelt
    for ((n = 0; n < anzahl; n++)); do
        bild_bauen "$n"
        bilder[n]=$(printf '\e[%d;3H%s\e[0m' 4 "${BILD_ZEILEN[0]}" 5 "${BILD_ZEILEN[1]}" 6 "${BILD_ZEILEN[2]}" 7 "${BILD_ZEILEN[3]}")
    done
    ALTES_STTY=$(stty -g)
    stty -echo
    trap 'terminal_zurueck' EXIT
    trap 'exit 130' INT
    printf '\e[?1049h\e[?25l\e[2J'
    while true; do
        for ((n = 0; n < anzahl; n++)); do
            ms=${F_MS[n]}
            printf '\e[1;3H\e[2KTAKO-8 · %s' "$A_NAME"
            printf '\e[2;3H\e[2K%sBild %d von %d · %d ms%s' "$GEDAEMPFT" $((n + 1)) "$anzahl" "$ms" "$RESET"
            printf '%s' "${bilder[n]}"
            printf -v warte '%d.%03d' $((ms / 1000)) $((ms % 1000))
            if IFS= read -rsn1 -t "$warte" taste; then
                case $taste in
                    q|Q) return 0 ;;
                    '') n=-1; printf '\e[2J' ;;
                esac
            fi
        done
        printf '\e[9;3H\e[2K%s↵ noch einmal   Q beenden%s' "$GEDAEMPFT" "$RESET"
        while IFS= read -rsn1 taste; do
            case $taste in
                q|Q) return 0 ;;
                '') break ;;
            esac
        done
        printf '\e[2J'
    done
}

# ---------------------------------------------------------------
# Abschnitt 4: GIF erzeugen
# ---------------------------------------------------------------

# Passenden Befehl von ImageMagick finden
# Aufruf:   imagemagick_finden
# Ergebnis: IM_BEFEHL; Rückgabewert 1 = nicht installiert
imagemagick_finden() {
    if command -v magick >/dev/null 2>&1; then
        IM_BEFEHL=(magick)
    elif command -v convert >/dev/null 2>&1; then
        IM_BEFEHL=(convert)
    else
        fehler "ImageMagick fehlt, das GIF kann nicht erzeugt werden."
        echo "Installieren mit: sudo apt install imagemagick" >&2
        return 1
    fi
    if ! "${IM_BEFEHL[@]}" -list font 2>/dev/null | grep -q "Font: $GIF_SCHRIFT\$"; then
        GIF_SCHRIFT="DejaVu-Sans-Mono"
    fi
    return 0
}

# Aus der gelesenen Animation ein GIF schreiben
# Aufruf:   gif_schreiben <ziel.gif>
# Rückgabewert: 0 = geschrieben
gif_schreiben() {
    local ziel=$1 tmp n y x c h breite=$((A_BREITE + 2)) cx cy fz text k
    local px=$GIF_PIXEL hg=${GIF_HINTERGRUND#\#}
    local -a reihe argumente=() zeichnen
    local ppm
    tmp=$(mktemp -d) || return 1
    for ((n = 0; n < ${#F_MS[@]}; n++)); do
        read -ra reihe <<< "${F_ZEILEN[n]}"
        ppm="P3"$'\n'"$breite 10"$'\n'"255"$'\n'
        for ((y = -1; y <= 8; y++)); do
            for ((x = -1; x <= A_BREITE; x++)); do
                c=0
                (( y >= 0 && y < 8 && x >= 0 && x < A_BREITE )) && c=${reihe[y]:x:1}
                # das GIF immer in TAKOs eigenen Farben, nicht im
                # Farbschema von ui.sh
                case $c in
                    0) h=$hg ;;
                    1) h=$TAKO_EIGEN_UMRISS ;;
                    2) h=$TAKO_EIGEN_KOERPER ;;
                    *) h=${FARBE[$c]} ;;
                esac
                ppm+="$((16#${h:0:2})) $((16#${h:2:2})) $((16#${h:4:2})) "
            done
            ppm+=$'\n'
        done
        printf '%s' "$ppm" > "$tmp/$n.ppm"
        # Zeichen über dem Bild: eine Terminalzelle ist 1 Pixel breit
        # und 2 Pixel hoch, der Hintergrund der Zelle wird leer
        zeichnen=()
        if [ -n "${F_TEXT[n]}" ]; then
            while read -r cx cy fz text; do
                [ -z "$cx" ] && continue
                case $fz in
                    1) h=$TAKO_EIGEN_UMRISS ;;
                    2) h=$TAKO_EIGEN_KOERPER ;;
                    *) h=${FARBE[$fz]} ;;
                esac
                for ((k = 0; k < ${#text}; k++)); do
                    (( cx + k < A_BREITE )) || break
                    zeichnen+=(-fill "$GIF_HINTERGRUND" -draw "rectangle $(((cx + k + 1) * px)),$(((cy * 2 + 1) * px)) $(((cx + k + 2) * px - 1)),$(((cy * 2 + 3) * px - 1))")
                    zeichnen+=(-fill "#$h" -annotate "+$(((cx + k + 1) * px))+$(((cy * 2 + 1) * px + px / 4))" "${text:k:1}")
                done
            done <<< "${F_TEXT[n]}"
        fi
        if ! "${IM_BEFEHL[@]}" "$tmp/$n.ppm" -scale "$((px * 100))%" \
                -font "$GIF_SCHRIFT" -pointsize $((px * 2)) -gravity NorthWest \
                "${zeichnen[@]}" "$tmp/$n.png" 2>"$tmp/fehler.txt"; then
            fehler "ImageMagick ist fehlgeschlagen: $(head -n 1 "$tmp/fehler.txt")"
            rm -rf "$tmp"
            return 1
        fi
        argumente+=(-delay "$(( (F_MS[n] + 5) / 10 ))" "$tmp/$n.png")
    done
    if ! "${IM_BEFEHL[@]}" "${argumente[@]}" -loop 0 -layers Optimize "$ziel" 2>"$tmp/fehler.txt"; then
        fehler "Das GIF ließ sich nicht schreiben: $(head -n 1 "$tmp/fehler.txt")"
        rm -rf "$tmp"
        return 1
    fi
    rm -rf "$tmp"
    return 0
}

# GIF zu einer Animationsdatei erzeugen und melden
# Aufruf:   gif_zu_datei <pfad.txt>
gif_zu_datei() {
    local datei=$1 ziel=${1%.txt}.gif
    datei_lesen "$datei" || return 1
    if gif_schreiben "$ziel"; then
        printf '  %s✔%s %s\n' "$GRUEN" "$RESET" "${ziel#"$PROJEKT_ORDNER"/}"
        return 0
    fi
    return 1
}

# ---------------------------------------------------------------
# Abschnitt 5: Start
# ---------------------------------------------------------------

if [ "$EUID" -eq 0 ]; then
    fehler "Das Script als normaler Benutzer starten, nicht als root."
    exit 1
fi

AKTION=beides
SEITE=links
NAME=""
NAMEN=()
for parameter in "$@"; do
    case $parameter in
        --hilfe|-h) hilfe_zeigen; exit 0 ;;
        --nur-abspielen) AKTION=abspielen ;;
        --nur-gif) AKTION=gif ;;
        --alle) AKTION=alle ;;
        --pruefen) AKTION=pruefen ;;
        --rechts) SEITE=rechts ;;
        --bilder) AKTION=bilder ;;
        -*)
            fehler "Unbekannter Parameter: $parameter"
            echo
            hilfe_zeigen
            exit 1 ;;
        *) NAME=$parameter NAMEN+=("$parameter") ;;
    esac
done

# Bilder fertig gezeichnet ausgeben, Format siehe Kopf: zuerst die
# Ruhe-Pose, dann je Animation ihre Bilder
if [ "$AKTION" = bilder ]; then
    A_BREITE=10 F_ZEILEN=("${READY_BILD[*]}") F_TEXT=("")
    for zeichen in "${!GRUNDFARBE[@]}"; do
        FARBE["$zeichen"]=${GRUNDFARBE["$zeichen"]}
    done
    bild_bauen 0
    printf 'F\t0\n'
    printf 'Z\t%s\n' "${BILD_ZEILEN[@]}"
    for name in "${NAMEN[@]}"; do
        datei_finden "$name" 2>/dev/null || continue
        datei_lesen "$ANIM_DATEI" || continue
        printf 'A\t%s\n' "${name##*/}"
        for nr in "${!F_ZEILEN[@]}"; do
            bild_bauen "$nr"
            printf 'F\t%s\n' "${F_MS[nr]}"
            printf 'Z\t%s\n' "${BILD_ZEILEN[@]}"
        done
    done
    exit 0
fi

case $AKTION in
    alle|pruefen)
        [ "$AKTION" = alle ] && { imagemagick_finden || exit 1; }
        fehlerzahl=0
        hinweiszahl=0
        anzahl=0
        for datei in "$ANIM_ORDNER"/*/*.txt; do
            [ -f "$datei" ] || continue
            anzahl=$((anzahl + 1))
            if [ "$AKTION" = alle ]; then
                gif_zu_datei "$datei" || fehlerzahl=$((fehlerzahl + 1))
            elif datei_lesen "$datei"; then
                printf '  %s✔%s %s %s%d Bilder%s\n' "$GRUEN" "$RESET" "${datei#"$ANIM_ORDNER"/}" "$GEDAEMPFT" "${#F_MS[@]}" "$RESET"
                anfang_ende_pruefen
                for warnung in "${WARNUNGEN[@]}"; do
                    printf '      %s▲ %s%s\n' "$GELB" "$warnung" "$RESET"
                done
                (( ${#WARNUNGEN[@]} )) && hinweiszahl=$((hinweiszahl + 1))
            else
                fehlerzahl=$((fehlerzahl + 1))
            fi
        done
        echo
        if (( fehlerzahl )); then
            fehler "$fehlerzahl von $anzahl Animationen mit Fehlern."
            exit 1
        fi
        echo "Alle $anzahl Animationen in Ordnung."
        if (( hinweiszahl )); then
            printf '%s%d davon beginnen oder enden nicht so, wie es ihre Art verlangt.%s\n' "$GELB" "$hinweiszahl" "$RESET"
        fi
        exit 0 ;;
esac

if [ -z "$NAME" ]; then
    hilfe_zeigen
    exit 1
fi
datei_finden "$NAME" || exit 1
datei_lesen "$ANIM_DATEI" || exit 1

if [ "$AKTION" != abspielen ]; then
    imagemagick_finden || exit 1
    gif_schreiben "${ANIM_DATEI%.txt}.gif" || exit 1
fi
if [ "$AKTION" != gif ]; then
    # TAKO rechts: gespiegelt oder aus einer eigenen Datei <name>_right.txt
    if [ "$SEITE" = rechts ]; then
        if [ "$A_SPIEGELN" = nein ]; then
            if [ -f "${ANIM_DATEI%.txt}_right.txt" ]; then
                datei_lesen "${ANIM_DATEI%.txt}_right.txt" || exit 1
            fi
        else
            bilder_spiegeln
        fi
    fi
    abspielen || exit $?
    terminal_zurueck
    trap - EXIT
fi
if [ "$AKTION" != abspielen ]; then
    printf '%s✔%s GIF geschrieben: %s\n' "$GRUEN" "$RESET" "${ANIM_DATEI%.txt}.gif"
fi
exit 0
