#!/bin/bash
#
# tako_common.sh – gemeinsamer Code der TAKO-8-Werkzeuge: Animationsdatei
#                  lesen und ein Bild in Terminalzeilen umwandeln
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.2
# Datum:    2026-12-17
#
# Beschreibung:
#   Wird von tako_render.sh und tako_playground.sh mit source eingebunden
#   und nicht selbst gestartet. Den Aufbau der Animationsdatei beschreibt
#   FORMAT.md im Hauptordner.
#
#   Umriss und Körper, die Farben 1 und 2, folgen dem Farbschema aus
#   ui.sh der Script-Sammlung: ui.sh schreibt sie als UI_TAKO_UMRISS
#   und UI_TAKO_KOERPER in ui.txt. Ohne Schema oder ohne ui.txt gelten
#   TAKOs eigene Farben Violett und Pink. Die GIF-Vorschau bleibt immer
#   in TAKOs eigenen Farben (TAKO_EIGEN_UMRISS, TAKO_EIGEN_KOERPER).
#
# Dateien:
#   tools/tako_common.sh   dieser gemeinsame Code
#   ../ui.txt              Einstellungen von ui.sh, wenn das Projekt im
#                          Ordner collection liegt; ein anderer Ort über
#                          TAKO_UI_DATEI, nur gelesen
#
# Änderungen in 1.2:
#   - neu: Umriss und Körper in den Farben des Farbschemas aus ui.sh,
#     gelesen aus ui.txt; ohne Schema TAKOs eigene Farben
#
# Änderungen in 1.1:
#   - neu: anchor, kind und mirror in der Animationsdatei, Spiegeln für
#     TAKO rechts, Prüfen von Anfang und Ende, Bild als Ausschnitt bauen
#
# Ältere Änderungen: siehe tako8_changelog.txt

# Die Daten werden von den Scripts gelesen, die diese Datei einbinden
# shellcheck disable=SC2034

# Farben für Meldungen, falls das einbindende Script sie nicht setzt
ROT=${ROT:-$'\e[1;31m'}
RESET=${RESET:-$'\e[0m'}

# TAKOs eigene Farben für Umriss und Körper, auch für die GIF-Vorschau
TAKO_EIGEN_UMRISS=8308FF
TAKO_EIGEN_KOERPER=FF0883

# Grundfarben aller Animationen, Zeichen 0 bis c (0 = leer); 1 und 2
# ersetzt tako_farbschema aus dem Farbschema von ui.sh
declare -A GRUNDFARBE=(
    [1]=$TAKO_EIGEN_UMRISS [2]=$TAKO_EIGEN_KOERPER [3]=0D1926 [4]=B4E1FD
    [5]=000000 [6]=FF8308 [7]=08FF83 [8]=0883FF [9]=83FF08 [a]=FF8E1E
    [b]=424242 [c]=363636
)

# Umriss und Körper aus dem Farbschema von ui.sh übernehmen. ui.txt
# liegt im Ordner collection, das Projekt in collection/tako8; ein
# anderer Ort über TAKO_UI_DATEI. Hat ein Script ui.sh schon
# eingebunden, gilt dessen UI_DATEI. Leere oder ungültige Werte lassen
# TAKOs eigene Farben stehen
# Aufruf:   tako_farbschema
# Ergebnis: GRUNDFARBE[1] und GRUNDFARBE[2]; TAKO_SCHEMA 1 = übernommen
tako_farbschema() {
    local datei schluessel wert umriss="" koerper=""
    datei=${TAKO_UI_DATEI:-${UI_DATEI:-"$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)/ui.txt"}}
    TAKO_SCHEMA=0
    [ -r "$datei" ] || return 0
    while IFS='=' read -r schluessel wert; do
        wert=${wert%\"}; wert=${wert#\"}
        case $schluessel in
            UI_TAKO_UMRISS)  umriss=$wert ;;
            UI_TAKO_KOERPER) koerper=$wert ;;
        esac
    done < "$datei"
    [[ $umriss =~ ^[0-9A-Fa-f]{6}$ && $koerper =~ ^[0-9A-Fa-f]{6}$ ]] || return 0
    GRUNDFARBE[1]=${umriss^^}
    GRUNDFARBE[2]=${koerper^^}
    TAKO_SCHEMA=1
}
tako_farbschema

# Ruhebild Ready, gezeichnet für TAKO links mit Blick nach rechts; jede
# Animation beginnt und endet damit, siehe FORMAT.md
READY_BILD=(0011111100 0112222110 1222222221 1243224321 1222222221 0122222210 1121221211 1201201021)

# Daten der gelesenen Animation: Name, Breite, Spalte des Körpers, Art
# (normal, switch, exit, entrance) und ob rechts gespiegelt wird
A_NAME=""
A_BREITE=0
A_ANKER=0
A_ART=normal
A_SPIEGELN=ja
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
# Ergebnis: A_NAME, A_BREITE, A_ANKER, A_ART, A_SPIEGELN, FARBE, F_MS,
#           F_ZEILEN, F_TEXT; Rückgabewert 1 = Fehler in der Datei, Meldung
#           schon ausgegeben
datei_lesen() {
    local datei=$1 zeile nr=0 i=-1 rest wort zeichen hex zahl
    local -a pixel=()
    A_NAME=""
    A_BREITE=0
    A_ANKER=0
    A_ART=normal
    A_SPIEGELN=ja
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
            anchor)
                if [[ ! $rest =~ ^[0-9]+$ ]]; then
                    fehler "$datei, Zeile $nr: anchor muss eine Zahl sein"
                    return 1
                fi
                A_ANKER=$rest ;;
            kind)
                case $rest in
                    normal|switch|exit|entrance) A_ART=$rest ;;
                    *)
                        fehler "$datei, Zeile $nr: kind ist normal, switch, exit oder entrance"
                        return 1 ;;
                esac ;;
            mirror)
                case $rest in
                    yes) A_SPIEGELN=ja ;;
                    no) A_SPIEGELN=nein ;;
                    *)
                        fehler "$datei, Zeile $nr: mirror ist yes oder no"
                        return 1 ;;
                esac ;;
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
    if (( A_ANKER + 10 > A_BREITE )); then
        fehler "$datei: anchor $A_ANKER passt nicht in width $A_BREITE"
        return 1
    fi
    [ -z "$A_NAME" ] && A_NAME=$(basename -- "$datei" .txt)
    return 0
}

# Alle Bilder der gelesenen Animation spiegeln, für TAKO rechts mit Blick
# nach links. Zeichen über dem Bild bleiben lesbar, nur ihre Stelle wird
# gespiegelt.
# Aufruf:   bilder_spiegeln
bilder_spiegeln() {
    local n zeile cx cy fz text neu
    local -a reihe
    for ((n = 0; n < ${#F_MS[@]}; n++)); do
        read -ra reihe <<< "${F_ZEILEN[n]}"
        F_ZEILEN[n]=$(printf '%s\n' "${reihe[@]}" | rev | tr '\n' ' ')
        F_ZEILEN[n]=${F_ZEILEN[n]% }
        if [ -n "${F_TEXT[n]}" ]; then
            neu=""
            while read -r cx cy fz text; do
                [ -z "$cx" ] && continue
                neu+="$((A_BREITE - cx - ${#text})) $cy $fz $text"$'\n'
            done <<< "${F_TEXT[n]}"
            F_TEXT[n]=$neu
        fi
    done
    A_ANKER=$((A_BREITE - A_ANKER - 10))
}

# Suchen, ob ein Bild genau das Ruhebild zeigt und sonst nichts
# Aufruf:   ruhe_finden <index> [gespiegelt]
# Ergebnis: RUHE_SPALTE (Spalte des Körpers, -1 = kein Ruhebild,
#           -2 = Bild ist leer)
ruhe_finden() {
    local n=$1 gespiegelt=${2:-0} c y r ok
    local -a reihe vorlage
    read -ra reihe <<< "${F_ZEILEN[n]}"
    RUHE_SPALTE=-1
    if [[ "${reihe[*]}" =~ ^[0\ ]+$ ]] && [ -z "${F_TEXT[n]}" ]; then
        RUHE_SPALTE=-2
        return
    fi
    vorlage=("${READY_BILD[@]}")
    if (( gespiegelt )); then
        mapfile -t vorlage < <(printf '%s\n' "${READY_BILD[@]}" | rev)
    fi
    [ -n "${F_TEXT[n]}" ] && return
    for ((c = 0; c + 10 <= A_BREITE; c++)); do
        ok=1
        for ((y = 0; y < 8; y++)); do
            r=${reihe[y]}
            if [ "${r:c:10}" != "${vorlage[y]}" ] || [[ ! ${r:0:c}${r:c+10} =~ ^0*$ ]]; then
                ok=0
                break
            fi
        done
        if (( ok )); then
            RUHE_SPALTE=$c
            return
        fi
    done
}

# Prüfen, ob Anfang und Ende zur Art der Animation passen
# Aufruf:   anfang_ende_pruefen
# Ergebnis: WARNUNGEN (Liste kurzer Sätze, leer = in Ordnung)
anfang_ende_pruefen() {
    local letztes=$(( ${#F_MS[@]} - 1 ))
    WARNUNGEN=()
    ruhe_finden 0
    case $A_ART in
        entrance)
            (( RUHE_SPALTE != -2 )) && WARNUNGEN+=("Anfang ist nicht leer, ein Auftritt beginnt leer") ;;
        *)
            if (( RUHE_SPALTE == -1 || RUHE_SPALTE == -2 )); then
                WARNUNGEN+=("Anfang ist nicht Ready")
            elif (( RUHE_SPALTE != A_ANKER )); then
                WARNUNGEN+=("Anfang: Ready steht in Spalte $RUHE_SPALTE, anchor ist $A_ANKER")
            fi ;;
    esac
    case $A_ART in
        exit)
            ruhe_finden "$letztes"
            (( RUHE_SPALTE != -2 )) && WARNUNGEN+=("Ende ist nicht leer, ein Abgang endet leer") ;;
        switch)
            ruhe_finden "$letztes" 1
            (( RUHE_SPALTE < 0 )) && WARNUNGEN+=("Ende ist nicht das gespiegelte Ready der anderen Seite") ;;
        *)
            ruhe_finden "$letztes"
            if (( RUHE_SPALTE == -1 || RUHE_SPALTE == -2 )); then
                WARNUNGEN+=("Ende ist nicht Ready")
            elif (( RUHE_SPALTE != A_ANKER )); then
                WARNUNGEN+=("Ende: Ready steht in Spalte $RUHE_SPALTE statt $A_ANKER")
            fi ;;
    esac
}

# Ein Bild in vier Terminalzeilen mit Halbblöcken umwandeln, auf Wunsch
# nur einen Ausschnitt der Spalten
# Aufruf:   bild_bauen <index> [von] [bis]
# Ergebnis: BILD_ZEILEN (4 Zeilen mit Farbcodes)
bild_bauen() {
    local n=$1 von=${2:-0} bis=${3:-$A_BREITE} y x o u h zelle zeile cx cy fz text k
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
        BILD_ZEILEN+=("$(printf '%s' "${zellen[@]:von:bis-von}")")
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
                BILD_ZEILEN[y]="$(printf '%s' "${zellen[@]:von:bis-von}")"
            done <<< "${F_TEXT[n]}"
        fi
    done
}
