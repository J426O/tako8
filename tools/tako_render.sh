#!/bin/bash
#
# tako_render.sh – eine TAKO-8-Animation im Terminal abspielen und als GIF
#                  zum schnellen Anschauen speichern
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.0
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
#   ./tools/tako_render.sh --pruefen             alle .txt auf Fehler prüfen
#   ./tools/tako_render.sh --hilfe               Hilfe anzeigen (auch -h)
#   <name> ist der Ordnername, z. B. beam_me_up, oder der Pfad zur .txt.
#
# Rückgabewert:
#   0    fertig, mit q beendet oder Hilfe angezeigt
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
#   animations/<name>/<name>.txt   die Animation
#   animations/<name>/<name>.gif   die Vorschau, wird hier erzeugt
#   FORMAT.md                      Aufbau der .txt
#
# Änderungen in 1.0:
#   - erste Version: Abspielen im Terminal, GIF über ImageMagick, Prüfen
#     aller Animationsdateien

# Nicht jede Hilfsvariable wird überall genutzt, deshalb keine Warnung
# für ungenutzte Variablen
# shellcheck disable=SC2034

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
GEDAEMPFT=$'\e[2m'
RESET=$'\e[0m'

# Scriptordner, Projektordner und eigener Dateiname
SCRIPT_ORDNER="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJEKT_ORDNER="$(cd -- "$SCRIPT_ORDNER/.." && pwd -P)"
SCRIPT_NAME="$(basename -- "${BASH_SOURCE[0]}")"
ANIM_ORDNER="$PROJEKT_ORDNER/animations"

# Grundfarben aller Animationen, Zeichen 0 bis c (0 = leer)
declare -A GRUNDFARBE=(
    [1]=8308FF [2]=FF0883 [3]=0D1926 [4]=B4E1FD [5]=000000 [6]=FF8308
    [7]=08FF83 [8]=0883FF [9]=83FF08 [a]=FF8E1E [b]=424242 [c]=363636
)

# Größe eines Pixels im GIF in Bildpunkten
GIF_PIXEL=8

# Hintergrund im GIF, etwa wie ein dunkles Terminal
GIF_HINTERGRUND="#101820"

# Schrift für Zeichen im GIF, z. B. die binäre Scanline
GIF_SCHRIFT="DejaVu-Sans-Mono-Bold"

# Daten der gelesenen Animation
A_NAME=""
A_BREITE=0
declare -A FARBE=()
F_MS=()
F_ZEILEN=()
F_TEXT=()

# ---------------------------------------------------------------
# Abschnitt 2: Hilfsfunktionen
# ---------------------------------------------------------------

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
    echo "  --pruefen               alle Animationsdateien auf Fehler prüfen"
    echo "  --hilfe                 Diese Hilfe anzeigen"
    echo
    echo "<name> ist der Ordnername unter animations, z. B. beam_me_up, oder"
    echo "der Pfad zur .txt. Beim Abspielen: Enter noch einmal, q beenden."
}

# Fehlermeldung ausgeben
# Aufruf:   fehler "Text"
fehler() {
    printf '%s%s%s\n' "$ROT" "$1" "$RESET" >&2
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

# Animationsdatei lesen und prüfen
# Aufruf:   datei_lesen <pfad>
# Ergebnis: A_NAME, A_BREITE, FARBE, F_MS, F_ZEILEN, F_TEXT;
#           Rückgabewert 1 = Fehler in der Datei, Meldung schon ausgegeben
datei_lesen() {
    local datei=$1 zeile nr=0 i=-1 rest wort zeichen hex zahl
    local -a pixel=()
    A_NAME=""
    A_BREITE=0
    FARBE=()
    F_MS=()
    F_ZEILEN=()
    F_TEXT=()
    for zeichen in "${!GRUNDFARBE[@]}"; do
        FARBE[$zeichen]=${GRUNDFARBE[$zeichen]}
    done

    while IFS= read -r zeile || [ -n "$zeile" ]; do
        nr=$((nr + 1))
        zeile=${zeile%$'\r'}
        # Pixelzeilen eines Bildes einsammeln
        if (( i >= 0 )) && (( ${#pixel[@]} < 8 )) && [ -z "${F_ZEILEN[i]}" ]; then
            if [[ ! $zeile =~ ^[0-9a-z]+$ ]]; then
                fehler "$datei, Zeile $nr: Pixelzeile erwartet, gefunden: $zeile"
                return 1
            fi
            if (( ${#zeile} != A_BREITE )); then
                fehler "$datei, Zeile $nr: Pixelzeile ist ${#zeile} lang, width ist $A_BREITE"
                return 1
            fi
            pixel+=("$zeile")
            if (( ${#pixel[@]} == 8 )); then
                F_ZEILEN[i]="${pixel[*]}"
                pixel=()
            fi
            continue
        fi
        [[ -z ${zeile//[[:space:]]/} || $zeile == \#* ]] && continue
        read -r wort rest <<< "$zeile"
        case $wort in
            name)  A_NAME=$rest ;;
            width)
                if [[ ! $rest =~ ^[0-9]+$ ]] || (( rest < 1 || rest > 200 )); then
                    fehler "$datei, Zeile $nr: width muss eine Zahl von 1 bis 200 sein"
                    return 1
                fi
                A_BREITE=$rest ;;
            source) ;;
            color)
                read -r zeichen hex <<< "$rest"
                if [[ ! $zeichen =~ ^[d-z]$ || ! $hex =~ ^#[0-9A-Fa-f]{6}$ ]]; then
                    fehler "$datei, Zeile $nr: erwartet color <d bis z> #RRGGBB"
                    return 1
                fi
                FARBE[$zeichen]=${hex#\#} ;;
            frame)
                if (( A_BREITE == 0 )); then
                    fehler "$datei, Zeile $nr: width fehlt vor dem ersten frame"
                    return 1
                fi
                if (( i >= 0 )) && [ -z "${F_ZEILEN[i]}" ]; then
                    fehler "$datei, Zeile $nr: das Bild davor hat keine 8 Pixelzeilen"
                    return 1
                fi
                if [[ $rest =~ ^([0-9]+)[[:space:]]*=[[:space:]]*([0-9]+)$ ]]; then
                    zahl=${BASH_REMATCH[2]}
                    if (( zahl < 1 || zahl > i + 1 )); then
                        fehler "$datei, Zeile $nr: Bild $zahl gibt es noch nicht"
                        return 1
                    fi
                    i=$((i + 1))
                    F_MS[i]=${BASH_REMATCH[1]}
                    F_ZEILEN[i]=${F_ZEILEN[zahl-1]}
                    F_TEXT[i]=${F_TEXT[zahl-1]}
                elif [[ $rest =~ ^[0-9]+$ ]]; then
                    i=$((i + 1))
                    F_MS[i]=$rest
                    F_ZEILEN[i]=""
                    F_TEXT[i]=""
                    pixel=()
                else
                    fehler "$datei, Zeile $nr: erwartet frame <ms> oder frame <ms> = <nr>"
                    return 1
                fi ;;
            text)
                if (( i < 0 )) || [[ ! $rest =~ ^([0-9]+)\ ([0-3])\ ([0-9a-z])\ (.+)$ ]]; then
                    fehler "$datei, Zeile $nr: erwartet text <spalte> <zeile 0-3> <farbe> <zeichen>"
                    return 1
                fi
                F_TEXT[i]+="$rest"$'\n' ;;
            *)
                fehler "$datei, Zeile $nr: unbekannte Zeile: $zeile"
                return 1 ;;
        esac
    done < "$datei"

    if (( i < 0 )); then
        fehler "$datei: keine Bilder gefunden"
        return 1
    fi
    if [ -z "${F_ZEILEN[i]}" ]; then
        fehler "$datei: das letzte Bild hat keine 8 Pixelzeilen"
        return 1
    fi
    # Jedes Farbzeichen muss eine Farbe haben
    local alle="${F_ZEILEN[*]}"
    alle=${alle//[ 0]/}
    while [ -n "$alle" ]; do
        zeichen=${alle:0:1}
        if [ -z "${FARBE[$zeichen]}" ]; then
            fehler "$datei: Farbe $zeichen wird benutzt, aber nicht mit color festgelegt"
            return 1
        fi
        alle=${alle//$zeichen/}
    done
    [ -z "$A_NAME" ] && A_NAME=$(basename -- "$datei" .txt)
    return 0
}

# ---------------------------------------------------------------
# Abschnitt 3: Abspielen im Terminal
# ---------------------------------------------------------------

# Ein Bild in vier Terminalzeilen mit Halbblöcken umwandeln
# Aufruf:   bild_bauen <index>
# Ergebnis: BILD_ZEILEN (4 Zeilen mit Farbcodes)
bild_bauen() {
    local n=$1 y x o u h zelle zeile cx cy fz text k
    local -a reihe zellen
    read -ra reihe <<< "${F_ZEILEN[n]}"
    BILD_ZEILEN=()
    for ((y = 0; y < 4; y++)); do
        zellen=()
        for ((x = 0; x < A_BREITE; x++)); do
            o=${reihe[y*2]:x:1}
            u=${reihe[y*2+1]:x:1}
            if [ "$o" = 0 ] && [ "$u" = 0 ]; then
                zelle="$RESET "
            elif [ "$o" = 0 ]; then
                h=${FARBE[$u]}
                zelle="$RESET"$'\e[38;2;'"$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))m▄"
            elif [ "$u" = 0 ]; then
                h=${FARBE[$o]}
                zelle="$RESET"$'\e[38;2;'"$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))m▀"
            else
                h=${FARBE[$o]}
                zelle="$RESET"$'\e[38;2;'"$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))m"
                h=${FARBE[$u]}
                zelle+=$'\e[48;2;'"$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))m▀"
            fi
            zellen+=("$zelle")
        done
        BILD_ZEILEN+=("$(printf '%s' "${zellen[@]}")")
        # Zeichen über dem Bild in dieser Terminalzeile
        if [ -n "${F_TEXT[n]}" ]; then
            while read -r cx cy fz text; do
                [ -z "$cx" ] && continue
                (( cy != y )) && continue
                h=${FARBE[$fz]}
                for ((k = 0; k < ${#text}; k++)); do
                    (( cx + k < A_BREITE )) || break
                    zellen[cx+k]="$RESET"$'\e[38;2;'"$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))m${text:k:1}"
                done
                BILD_ZEILEN[y]="$(printf '%s' "${zellen[@]}")"
            done <<< "${F_TEXT[n]}"
        fi
    done
}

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
                if [ "$c" = 0 ]; then h=$hg; else h=${FARBE[$c]}; fi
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
                h=${FARBE[$fz]}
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
NAME=""
for parameter in "$@"; do
    case $parameter in
        --hilfe|-h) hilfe_zeigen; exit 0 ;;
        --nur-abspielen) AKTION=abspielen ;;
        --nur-gif) AKTION=gif ;;
        --alle) AKTION=alle ;;
        --pruefen) AKTION=pruefen ;;
        -*)
            fehler "Unbekannter Parameter: $parameter"
            echo
            hilfe_zeigen
            exit 1 ;;
        *) NAME=$parameter ;;
    esac
done

case $AKTION in
    alle|pruefen)
        [ "$AKTION" = alle ] && { imagemagick_finden || exit 1; }
        fehlerzahl=0
        anzahl=0
        for datei in "$ANIM_ORDNER"/*/*.txt; do
            [ -f "$datei" ] || continue
            anzahl=$((anzahl + 1))
            if [ "$AKTION" = alle ]; then
                gif_zu_datei "$datei" || fehlerzahl=$((fehlerzahl + 1))
            elif datei_lesen "$datei"; then
                printf '  %s✔%s %s %s%d Bilder%s\n' "$GRUEN" "$RESET" "${datei#"$ANIM_ORDNER"/}" "$GEDAEMPFT" "${#F_MS[@]}" "$RESET"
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
    abspielen || exit $?
    terminal_zurueck
    trap - EXIT
fi
if [ "$AKTION" != abspielen ]; then
    printf '%s✔%s GIF geschrieben: %s\n' "$GRUEN" "$RESET" "${ANIM_DATEI%.txt}.gif"
fi
exit 0
