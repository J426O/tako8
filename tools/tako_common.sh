#!/bin/bash
#
# tako_common.sh – gemeinsamer Code der TAKO-8-Werkzeuge: Animationsdatei
#                  lesen und ein Bild in Terminalzeilen umwandeln
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.0
# Datum:    2026-12-17
#
# Beschreibung:
#   Wird von tako_render.sh und tako_playground.sh mit source eingebunden
#   und nicht selbst gestartet. Den Aufbau der Animationsdatei beschreibt
#   FORMAT.md im Hauptordner.
#
# Dateien:
#   tools/tako_common.sh   dieser gemeinsame Code
#
# Änderungen in 1.0:
#   - erste Version: aus tako_render.sh 1.0 herausgelöst

# Die Daten werden von den Scripts gelesen, die diese Datei einbinden
# shellcheck disable=SC2034

# Farben für Meldungen, falls das einbindende Script sie nicht setzt
ROT=${ROT:-$'\e[1;31m'}
RESET=${RESET:-$'\e[0m'}

# Grundfarben aller Animationen, Zeichen 0 bis c (0 = leer)
declare -A GRUNDFARBE=(
    [1]=8308FF [2]=FF0883 [3]=0D1926 [4]=B4E1FD [5]=000000 [6]=FF8308
    [7]=08FF83 [8]=0883FF [9]=83FF08 [a]=FF8E1E [b]=424242 [c]=363636
)

# Daten der gelesenen Animation
A_NAME=""
A_BREITE=0
declare -A FARBE=()
F_MS=()
F_ZEILEN=()
F_TEXT=()

# Fehlermeldung ausgeben
# Aufruf:   fehler "Text"
fehler() {
    printf '%s%s%s\n' "$ROT" "$1" "$RESET" >&2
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
