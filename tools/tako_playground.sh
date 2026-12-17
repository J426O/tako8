#!/bin/bash
#
# tako_playground.sh – alle TAKO-8-Animationen im Terminal durchsehen und
#                      im Katalog als im Terminal geprüft abnehmen
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.3
# Datum:    2026-12-17
#
# Beschreibung:
#   Zeigt links alle Animationen aus catalog.txt mit Nummer und Zustand,
#   rechts die markierte Animation auf einer Bühne, darunter Status,
#   Quelle und was noch zu tun ist. Die Animation spielt, sobald sie
#   markiert ist. Mit O wird sie in catalog.txt und notes.md als im
#   Terminal geprüft eingetragen, ein zweites O nimmt das zurück. Den
#   gestalterischen Status ändert das Script nicht.
#
# Eingaben:
#   ↑ ↓ wählen, Bild↑ Bild↓ springen um eine Seite, Nummer tippen und
#   Enter springt zu dieser Animation. Enter ohne Nummer spielt die
#   Animation noch einmal ab. O = im Terminal geprüft an/aus, L = Schleife
#   an/aus, S = TAKO links oder rechts, A = Abstand zum Rand, Q oder
#   Ctrl+D beendet. Ändert sich die Fenstergröße, wird
#   alles neu gezeichnet.
#
# Aufruf:
#   ./tools/tako_playground.sh          Playground starten
#   ./tools/tako_playground.sh --hilfe  Hilfe anzeigen (auch -h)
#
# Rückgabewert:
#   0    mit Q oder Ctrl+D beendet oder Hilfe angezeigt
#   1    unbekannter Parameter, Start als root, kein Terminal oder
#        catalog.txt fehlt
#   130  mit Ctrl+C abgebrochen
#
# Voraussetzungen:
#   Bash ab 4.2, ein Terminal mit Truecolor wie kitty, mindestens 99c×20c.
#
# Dateien:
#   tools/tako_playground.sh       dieses Script
#   tools/tako_common.sh           gemeinsamer Code, liegt daneben
#   catalog.txt                    Liste aller Animationen, Spalte kitty
#                                  wird hier geändert
#   animations/<name>/<name>.txt   die Animationen
#   animations/<name>/notes.md     Zeile "Im Terminal geprüft" wird hier
#                                  geändert
#
# Änderungen in 1.3:
#   - markierte Zeile: nur Nummer und Name invertiert, der Balken ist
#     in jeder Zeile gleich lang und endet ein Leerzeichen vor ▲ und ✔,
#     die in ihrer Farbe bleiben statt als farbige Kästchen
#
# Änderungen in 1.2:
#   - markierte Zeile in der Liste invertiert statt dunkelgrau, sie war
#     kaum zu erkennen
#
# Ältere Änderungen: siehe tako8_changelog.txt

# ---------------------------------------------------------------
# Abschnitt 1: Einstellungen
# ---------------------------------------------------------------

# Version des Scripts
VERSION="1.3"

# Zeichenzählung in UTF-8
export LC_CTYPE=C.UTF-8

# Farben
ROT=$'\e[1;31m'
RESET=$'\e[0m'
GEDAEMPFT=$'\e[38;5;245m'
RAHMEN=$'\e[38;5;240m'
GRUEN=$'\e[32m'
GELB=$'\e[33m'
# Markierte Zeile invertiert, Schrift und Hintergrund getauscht, damit
# sie in jedem Farbschema deutlich zu sehen ist
BALKEN=$'\e[7m'

# Scriptordner, Projektordner und eigener Dateiname
SCRIPT_ORDNER="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJEKT_ORDNER="$(cd -- "$SCRIPT_ORDNER/.." && pwd -P)"
SCRIPT_NAME="$(basename -- "${BASH_SOURCE[0]}")"
KATALOG="$PROJEKT_ORDNER/catalog.txt"
ANIM_ORDNER="$PROJEKT_ORDNER/animations"

# Breite des Kastens mit der Liste, mit Rahmen
LISTE_BREITE=34

# Kleinste Fenstergröße
MIN_SPALTEN=99
MIN_ZEILEN=20

# Katalog: je Animation Ordner, Name, Status, kitty, Quelle, Zeilennummer
K_ORDNER=()
K_NAME=()
K_STATUS=()
K_KITTY=()
K_QUELLE=()
K_ZEILE=()
KAT_ZEILEN=()

# Zustand der Anzeige
MARKE=-1          # markierte Animation, -1 = keine
OBEN=0            # erste sichtbare Zeile der Liste
BILD=0            # aktuelles Bild der Animation auf der Bühne
SPIELT=0          # 1 = Animation läuft
SCHLEIFE=0        # 1 = Animation wiederholen
NUMMER=""         # getippte Nummer
GELADEN=""        # geladene Animation mit Seite, Abstand und Fensterbreite
SEITE=links       # TAKO links mit Blick nach rechts oder rechts gespiegelt
ABSTAND=0         # Abstand des Körpers zum Rand der Bühne, 0 bis 3
AE_WARN=()        # Hinweise zu Anfang und Ende der geladenen Animation
NEU_ZEICHNEN=1
LOESCHEN=1        # 1 = Bildschirm vor dem Zeichnen leeren
B_BILDER=()       # fertige Bilder der Bühne, je 4 Zeilen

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
    echo "Aufruf: ./tools/$SCRIPT_NAME [--hilfe]"
    echo
    echo "  ohne Parameter    Playground starten"
    echo "  --hilfe           Diese Hilfe anzeigen"
    echo
    echo "Alle Animationen durchsehen. Pfeile wählen, die markierte Animation"
    echo "spielt sofort. Enter spielt noch einmal, O trägt sie als im Terminal"
    echo "geprüft ein, L schaltet die Schleife, Q beendet."
}

# Text auf eine Breite kürzen, mit … am Ende
# Aufruf:   kuerzen "Text" <Breite>
# Ergebnis: KURZ
kuerzen() {
    KURZ=$1
    (( ${#KURZ} > $2 )) && KURZ="${KURZ:0:$2-1}…"
}

# Text mit Leerzeichen auf eine Breite auffüllen
# Aufruf:   auffuellen "Text" <Breite>
# Ergebnis: VOLL
auffuellen() {
    local fehlt=$(( $2 - ${#1} ))
    VOLL=$1
    (( fehlt > 0 )) && printf -v VOLL '%s%*s' "$1" "$fehlt" ''
}

# Eine Linie aus einem Zeichen
# Aufruf:   linie_bauen <Zeichen> <Länge>
# Ergebnis: LINIE
linie_bauen() {
    local i
    LINIE=""
    for ((i = 0; i < $2; i++)); do LINIE+=$1; done
}

# Katalog lesen
# Aufruf:   katalog_lesen
# Ergebnis: K_* und KAT_ZEILEN; Rückgabewert 1 = Datei fehlt oder leer
katalog_lesen() {
    local zeile nr=0 ordner name status kitty quelle
    K_ORDNER=(); K_NAME=(); K_STATUS=(); K_KITTY=(); K_QUELLE=(); K_ZEILE=(); KAT_ZEILEN=()
    [ -r "$KATALOG" ] || return 1
    while IFS= read -r zeile || [ -n "$zeile" ]; do
        KAT_ZEILEN+=("$zeile")
        nr=$((nr + 1))
        [[ -z ${zeile//[[:space:]]/} || $zeile == \#* ]] && continue
        IFS='|' read -r ordner name status kitty quelle <<< "$zeile"
        trimmen "$ordner"; ordner=$GETRIMMT
        [ -f "$ANIM_ORDNER/$ordner/$ordner.txt" ] || continue
        K_ORDNER+=("$ordner")
        trimmen "$name"; K_NAME+=("$GETRIMMT")
        trimmen "$status"; K_STATUS+=("$GETRIMMT")
        trimmen "$kitty"; K_KITTY+=("$GETRIMMT")
        trimmen "$quelle"; K_QUELLE+=("$GETRIMMT")
        K_ZEILE+=($((nr - 1)))
    done < "$KATALOG"
    (( ${#K_ORDNER[@]} > 0 ))
}

# Leerzeichen vorne und hinten entfernen
# Aufruf:   trimmen "Text"
# Ergebnis: GETRIMMT
trimmen() {
    GETRIMMT=$1
    GETRIMMT=${GETRIMMT#"${GETRIMMT%%[![:space:]]*}"}
    GETRIMMT=${GETRIMMT%"${GETRIMMT##*[![:space:]]}"}
}

# Eine Datei überschreiben, Rechte und Besitzer bleiben
# Aufruf:   datei_schreiben <pfad> <inhalt>
datei_schreiben() {
    local tmp
    tmp=$(mktemp) || return 1
    printf '%s' "$2" > "$tmp" && cat "$tmp" > "$1"
    rm -f "$tmp"
}

# Abnahme im Terminal für die markierte Animation umschalten: catalog.txt
# Spalte kitty und notes.md Zeile "Im Terminal geprüft"
# Aufruf:   abnahme_umschalten
abnahme_umschalten() {
    local i=$MARKE z alt neu datum inhalt notes text
    (( i < 0 )) && return
    z=${K_ZEILE[i]}
    if [ "${K_KITTY[i]}" = ok ]; then
        alt="| ok    |"; neu="| offen |"; K_KITTY[i]=offen
        text="- Im Terminal geprüft: noch nicht"
    else
        alt="| offen |"; neu="| ok    |"; K_KITTY[i]=ok
        printf -v datum '%(%Y-%m-%d)T' -1
        text="- Im Terminal geprüft: ja, $datum"
    fi
    KAT_ZEILEN[z]=${KAT_ZEILEN[z]/"$alt"/"$neu"}
    inhalt=$(printf '%s\n' "${KAT_ZEILEN[@]}")
    datei_schreiben "$KATALOG" "$inhalt"$'\n'
    notes="$ANIM_ORDNER/${K_ORDNER[i]}/notes.md"
    if [ -f "$notes" ]; then
        inhalt=$(sed "s/^- Im Terminal geprüft: .*/$text/" "$notes")
        datei_schreiben "$notes" "$inhalt"$'\n'
    fi
}

# Erste Zeile unter "Was noch zu tun ist" aus notes.md
# Aufruf:   zu_tun_lesen <ordner>
# Ergebnis: ZU_TUN
zu_tun_lesen() {
    local datei="$ANIM_ORDNER/$1/notes.md" zeile drin=0
    ZU_TUN=""
    [ -f "$datei" ] || return
    while IFS= read -r zeile; do
        if (( drin )); then
            [ -z "$zeile" ] && continue
            [[ $zeile == \#* ]] && break
            ZU_TUN=$zeile
            break
        fi
        [ "$zeile" = "## Was noch zu tun ist" ] && drin=1
    done < "$datei"
}

# ---------------------------------------------------------------
# Abschnitt 3: Anzeige
# ---------------------------------------------------------------

# Animation laden und alle Bilder für die Bühne bauen, je nach Seite
# gespiegelt und so zugeschnitten, dass sie in die Bühne passen
# Aufruf:   animation_laden <ordner>
# Ergebnis: B_BILDER, B_SPALTE (Bildschirmspalte des ersten Zeichens),
#           AE_WARN
animation_laden() {
    local n schluessel="$1:$SEITE:$ABSTAND:$SPALTEN" links rechts sx von bis
    [ "$GELADEN" = "$schluessel" ] && return 0
    GELADEN=$schluessel
    B_BILDER=()
    AE_WARN=()
    if ! datei_lesen "$ANIM_ORDNER/$1/$1.txt" 2>/dev/null; then
        F_MS=()
        return 1
    fi
    anfang_ende_pruefen
    AE_WARN=("${WARNUNGEN[@]}")
    if [ "$SEITE" = rechts ]; then
        if [ "$A_SPIEGELN" = nein ]; then
            if [ -f "$ANIM_ORDNER/$1/$1_right.txt" ]; then
                datei_lesen "$ANIM_ORDNER/$1/$1_right.txt" 2>/dev/null || { F_MS=(); return 1; }
            fi
        else
            bilder_spiegeln
        fi
    fi
    # Innenfläche der Bühne und Lage des Bildes darin
    links=$((LISTE_BREITE + 3))
    rechts=$((SPALTEN - 1))
    if [ "$SEITE" = rechts ]; then
        sx=$((rechts - ABSTAND - A_ANKER - 9))
    else
        sx=$((links + ABSTAND - A_ANKER))
    fi
    von=0
    (( sx < links )) && von=$((links - sx))
    bis=$A_BREITE
    (( sx + bis - 1 > rechts )) && bis=$((rechts - sx + 1))
    (( bis < von )) && bis=$von
    B_SPALTE=$((sx + von))
    for ((n = 0; n < ${#F_MS[@]}; n++)); do
        bild_bauen "$n" "$von" "$bis"
        B_BILDER[n]="${BILD_ZEILEN[0]}"$'\n'"${BILD_ZEILEN[1]}"$'\n'"${BILD_ZEILEN[2]}"$'\n'"${BILD_ZEILEN[3]}"
    done
    return 0
}

# Fenstergröße lesen
# Aufruf:   groesse_lesen
# Ergebnis: SPALTEN, ZEILEN
groesse_lesen() {
    read -r ZEILEN SPALTEN < <(stty size 2>/dev/null)
    ZEILEN=${ZEILEN:-0}
    SPALTEN=${SPALTEN:-0}
}

# Bild "MEHR PLATZ", wenn das Fenster zu klein ist
# Aufruf:   mehr_platz_zeigen
mehr_platz_zeigen() {
    local text="MEHR PLATZ" info="gebraucht ${MIN_SPALTEN}c×${MIN_ZEILEN}c, da sind ${SPALTEN}c×${ZEILEN}c"
    printf '\e[2J\e[%d;%dH%s%s%s' $((ZEILEN / 2)) $(( (SPALTEN - ${#text}) / 2 + 1 )) "$GELB" "$text" "$RESET"
    printf '\e[%d;%dH%s%s%s' $((ZEILEN / 2 + 1)) $(( (SPALTEN - ${#info}) / 2 + 1 )) "$GEDAEMPFT" "$info" "$RESET"
}

# Sichtbare Zeilen der Liste
# Aufruf:   liste_hoehe
# Ergebnis: LH
liste_hoehe() {
    LH=$((ZEILEN - 6))
}

# Liste der Animationen zeichnen
# Aufruf:   liste_zeichnen
liste_zeichnen() {
    local i r innen=$((LISTE_BREITE - 2)) zeile zeichen nummer breite luecke
    liste_hoehe
    (( MARKE >= 0 && MARKE < OBEN )) && OBEN=$MARKE
    (( MARKE >= OBEN + LH )) && OBEN=$((MARKE - LH + 1))
    for ((r = 0; r < LH; r++)); do
        i=$((OBEN + r))
        printf '\e[%d;1H%s│%s' $((4 + r)) "$RAHMEN" "$RESET"
        if (( i < ${#K_ORDNER[@]} )); then
            printf -v nummer '%3d' $((i + 1))
            zeichen=""
            breite=0
            if [ "${K_STATUS[i]}" = ueberarbeiten ]; then
                zeichen+="${GELB}▲${RESET}"; breite=$((breite + 1))
            fi
            if [ "${K_KITTY[i]}" = ok ]; then
                (( breite )) && { zeichen+=" "; breite=$((breite + 1)); }
                zeichen+="${GRUEN}✔${RESET}"; breite=$((breite + 1))
            fi
            # Nummer und Name in fester Breite, dahinter ein Leerzeichen
            # und rechtsbündig ▲ und ✔ in höchstens 3 Zeichen
            kuerzen "${K_NAME[i]}" $((innen - 10))
            auffuellen "$nummer  $KURZ" $((innen - 5))
            printf -v luecke '%*s' $((4 - breite)) ''
            if (( i == MARKE )); then
                # nur Nummer und Name invertiert, ▲ und ✔ bleiben in
                # ihrer Farbe, invertiert wären es farbige Kästchen
                zeile="${BALKEN}${VOLL}${RESET}${luecke}${zeichen} "
            else
                zeile="${VOLL}${luecke}${zeichen} "
            fi
            printf '%s' "$zeile"
        else
            printf '%*s' "$innen" ''
        fi
        printf '%s│%s' "$RAHMEN" "$RESET"
    done
    # Stelle beim Blättern im Boden des Kastens
    if (( ${#K_ORDNER[@]} > LH )); then
        local stelle=" $((OBEN + 1))–$((OBEN + LH < ${#K_ORDNER[@]} ? OBEN + LH : ${#K_ORDNER[@]})) von ${#K_ORDNER[@]} "
        linie_bauen ─ $((innen - ${#stelle} - 2))
        printf '\e[%d;1H%s└%s%s──┘%s' $((4 + LH)) "$RAHMEN" "$LINIE" "$stelle" "$RESET"
    fi
}

# Zeilen unter der Bühne: Status, Quelle, Breite, was zu tun ist
# Aufruf:   info_zeichnen
info_zeichnen() {
    local x=$((LISTE_BREITE + 4)) w=$((SPALTEN - LISTE_BREITE - 5)) r=$((4 + 7)) i=$MARKE
    local status kitty quelle k
    for ((k = 0; k < 8; k++)); do
        printf '\e[%d;%dH%*s' $((r + k)) "$x" "$w" ''
    done
    if (( i < 0 )); then
        printf '\e[%d;%dH%sMit ↑↓ eine Animation wählen oder eine Nummer tippen.%s' "$r" "$x" "$GEDAEMPFT" "$RESET"
        return
    fi
    status=${K_STATUS[i]}
    [ "$status" = ueberarbeiten ] && status="${GELB}überarbeiten${RESET}"
    kitty="${GEDAEMPFT}noch nicht geprüft${RESET}"
    [ "${K_KITTY[i]}" = ok ] && kitty="${GRUEN}✔${RESET} geprüft"
    kuerzen "${K_QUELLE[i]}" $((w - 12))
    quelle=$KURZ
    printf '\e[%d;%dH%sStatus%s      %s' "$r" "$x" "$GEDAEMPFT" "$RESET" "$status"
    printf '\e[%d;%dH%sTerminal%s    %s' $((r + 1)) "$x" "$GEDAEMPFT" "$RESET" "$kitty"
    printf '\e[%d;%dH%sQuelle%s      %s' $((r + 2)) "$x" "$GEDAEMPFT" "$RESET" "$quelle"
    printf '\e[%d;%dH%sGröße%s       %d Spalten, %d Bilder, Art %s' $((r + 3)) "$x" "$GEDAEMPFT" "$RESET" "$A_BREITE" "${#F_MS[@]}" "$A_ART"
    if (( ${#AE_WARN[@]} )); then
        kuerzen "${AE_WARN[*]}" $((w - 14))
        KURZ=${KURZ//Ready /Ready, }
        printf '\e[%d;%dH%sAnfang/Ende%s %s▲ %s%s' $((r + 4)) "$x" "$GEDAEMPFT" "$RESET" "$GELB" "$KURZ" "$RESET"
    else
        printf '\e[%d;%dH%sAnfang/Ende%s %s✔%s wie es die Art verlangt' $((r + 4)) "$x" "$GEDAEMPFT" "$RESET" "$GRUEN" "$RESET"
    fi
    zu_tun_lesen "${K_ORDNER[i]}"
    if [ -n "$ZU_TUN" ]; then
        kuerzen "$ZU_TUN" $((w - 12))
        printf '\e[%d;%dH%sZu tun%s      %s%s%s' $((r + 6)) "$x" "$GEDAEMPFT" "$RESET" "$GELB" "$KURZ" "$RESET"
    fi
}

# Ein Bild der Animation auf die Bühne zeichnen
# Aufruf:   buehne_zeichnen
buehne_zeichnen() {
    local x=$((LISTE_BREITE + 4)) w=$((SPALTEN - LISTE_BREITE - 5)) zeilen ms r
    local -a z
    if (( ${#B_BILDER[@]} == 0 )); then
        printf '\e[5;%dH%sDie Animationsdatei hat Fehler, siehe tako_render.sh --pruefen.%s' "$x" "$ROT" "$RESET"
        return
    fi
    zeilen=${B_BILDER[BILD]}
    mapfile -t z <<< "$zeilen"
    # Innenfläche der vier Zeilen leeren, dann das Bild an seine Stelle
    for r in 0 1 2 3; do
        printf '\e[%d;%dH%*s\e[%d;%dH%s\e[0m' $((5 + r)) $((LISTE_BREITE + 3)) $((SPALTEN - LISTE_BREITE - 3)) '' \
            $((5 + r)) "$B_SPALTE" "${z[r]}"
    done
    ms=${F_MS[BILD]}
    printf '\e[9;%dH%*s\e[9;%dH%sBild %d von %d · %d ms%s' "$x" "$w" '' "$x" "$GEDAEMPFT" $((BILD + 1)) "${#F_MS[@]}" "$ms" "$RESET"
}

# Fußlinie mit Größe und Uhrzeit, darunter die Tasten
# Aufruf:   fuss_zeichnen
fuss_zeichnen() {
    local zeit rechts links tasten schleife="L Schleife an" eingabe seite
    printf -v zeit '%(%H:%M)T' -1
    rechts=" ${SPALTEN}c×${ZEILEN}c ━━ $zeit ━━"
    linie_bauen ━ $((SPALTEN - ${#rechts}))
    printf '\e[%d;1H%s%s%s%s' $((ZEILEN - 1)) "$RAHMEN" "$LINIE" "$rechts" "$RESET"
    (( SCHLEIFE )) && schleife="L Schleife aus"
    seite="S Seite rechts"
    [ "$SEITE" = rechts ] && seite="S Seite links"
    tasten="↵ abspielen   ↑↓ wählen   O geprüft   $seite   A Abstand $ABSTAND   $schleife   Q beenden"
    eingabe=$NUMMER
    links="${GRUEN}${eingabe}${RESET}"
    printf '\e[%d;1H\e[2K%s\e[%d;%dH%s%s%s' "$ZEILEN" "$links" "$ZEILEN" $((SPALTEN - ${#tasten})) "$GEDAEMPFT" "$tasten" "$RESET"
    printf '\e[%d;%dH' "$ZEILEN" $(( ${#eingabe} + 1 ))
}

# Ganze Seite zeichnen
# Aufruf:   seite_zeichnen
seite_zeichnen() {
    local titel="TAKO-8 · Playground $VERSION" stand gepr=0 offen=0 i innen titel_b
    groesse_lesen
    if (( SPALTEN < MIN_SPALTEN || ZEILEN < MIN_ZEILEN )); then
        mehr_platz_zeigen
        LOESCHEN=1
        return 1
    fi
    for ((i = 0; i < ${#K_ORDNER[@]}; i++)); do
        [ "${K_KITTY[i]}" = ok ] && gepr=$((gepr + 1))
        [ "${K_STATUS[i]}" = ueberarbeiten ] && offen=$((offen + 1))
    done
    stand="geprüft $gepr von ${#K_ORDNER[@]} · zu überarbeiten $offen"
    (( LOESCHEN )) && printf '\e[2J'
    LOESCHEN=0
    printf '\e[1;1H\e[2K\e[1;2H%s\e[1;%dH%s%s%s' "$titel" $((SPALTEN - ${#stand})) "$GEDAEMPFT" "$stand" "$RESET"
    # Kasten der Liste
    innen=$((LISTE_BREITE - 2))
    linie_bauen ─ $((innen - 15))
    printf '\e[3;1H%s┌─ Animationen %s─┐%s' "$RAHMEN" "$LINIE" "$RESET"
    liste_hoehe
    linie_bauen ─ "$innen"
    printf '\e[%d;1H%s└%s┘%s' $((4 + LH)) "$RAHMEN" "$LINIE" "$RESET"
    # Kasten der Bühne
    innen=$((SPALTEN - LISTE_BREITE - 3))
    titel_b="Bühne"
    (( MARKE >= 0 )) && titel_b=${K_NAME[MARKE]}
    linie_bauen ─ $((innen - ${#titel_b} - 3))
    printf '\e[3;%dH%s┌─ %s%s%s %s┐%s' $((LISTE_BREITE + 2)) "$RAHMEN" "$RESET" "$titel_b" "$RAHMEN" "$LINIE" "$RESET"
    for ((i = 4; i < 4 + LH; i++)); do
        printf '\e[%d;%dH%s│\e[%d;%dH│%s' "$i" $((LISTE_BREITE + 2)) "$RAHMEN" "$i" "$SPALTEN" "$RESET"
    done
    linie_bauen ─ "$innen"
    printf '\e[%d;%dH%s└%s┘%s' $((4 + LH)) $((LISTE_BREITE + 2)) "$RAHMEN" "$LINIE" "$RESET"
    liste_zeichnen
    buehne_zeichnen
    info_zeichnen
    fuss_zeichnen
    return 0
}

# ---------------------------------------------------------------
# Abschnitt 4: Bedienung
# ---------------------------------------------------------------

# Die gezeigte Animation mit neuer Seite oder neuem Abstand laden und
# von vorne abspielen
# Aufruf:   neu_laden
neu_laden() {
    local ordner=${GELADEN%%:*}
    animation_laden "$ordner"
    BILD=0
    SPIELT=1
}

# Andere Animation markieren und abspielen
# Aufruf:   markieren <index>
markieren() {
    local i=$1 anzahl=${#K_ORDNER[@]}
    (( i < 0 )) && i=0
    (( i >= anzahl )) && i=$((anzahl - 1))
    MARKE=$i
    animation_laden "${K_ORDNER[i]}"
    BILD=0
    SPIELT=1
    NEU_ZEICHNEN=1
}

# Eine Taste lesen, Pfeile und Bild-Tasten als Wort
# Aufruf:   taste_lesen <sekunden>
# Ergebnis: TASTE ("" bei Zeitablauf, "enter", "hoch", "runter",
#           "bild_hoch", "bild_runter", "ende" bei Ctrl+D)
taste_lesen() {
    local t rest code
    TASTE=""
    IFS= read -rsn1 -t "$1" t
    code=$?
    (( code > 128 )) && { TASTE=""; return; }
    (( code != 0 )) && { TASTE=ende; return; }
    case $t in
        '') TASTE=enter ;;
        $'\x04') TASTE=ende ;;
        $'\x7f'|$'\b') TASTE=ruecktaste ;;
        $'\e')
            IFS= read -rsn2 -t 0.02 rest
            case $rest in
                '[A') TASTE=hoch ;;
                '[B') TASTE=runter ;;
                '[5'|'[6')
                    IFS= read -rsn1 -t 0.02 t
                    [ "$rest" = '[5' ] && TASTE=bild_hoch || TASTE=bild_runter ;;
                '') TASTE=esc ;;
                *) TASTE=sonst ;;
            esac ;;
        *) TASTE=$t ;;
    esac
}

# Terminal wiederherstellen
# Aufruf:   terminal_zurueck
terminal_zurueck() {
    [ -n "$ALTES_STTY" ] && stty "$ALTES_STTY" 2>/dev/null
    printf '\e[0m\e[?25h\e[?1049l'
}

# ---------------------------------------------------------------
# Abschnitt 5: Start
# ---------------------------------------------------------------

for parameter in "$@"; do
    case $parameter in
        --hilfe|-h) hilfe_zeigen; exit 0 ;;
        *)
            printf '%sUnbekannter Parameter: %s%s\n\n' "$ROT" "$parameter" "$RESET"
            hilfe_zeigen
            exit 1 ;;
    esac
done

if [ "$EUID" -eq 0 ]; then
    fehler "Das Script als normaler Benutzer starten, nicht als root."
    exit 1
fi
if [ ! -t 0 ] || [ ! -t 1 ]; then
    fehler "Der Playground braucht ein Terminal."
    exit 1
fi
if ! katalog_lesen; then
    fehler "catalog.txt fehlt oder enthält keine Animationen: $KATALOG"
    exit 1
fi

ALTES_STTY=$(stty -g)
stty -echo -icanon
trap 'terminal_zurueck' EXIT
trap 'exit 130' INT
trap 'NEU_ZEICHNEN=1; LOESCHEN=1' WINCH
printf '\e[?1049h\e[?25l'

# Zum Start steht TAKO in Ruhe auf der Bühne, ohne Markierung
for ((i = 0; i < ${#K_ORDNER[@]}; i++)); do
    [ "${K_ORDNER[i]}" = ready ] && { animation_laden ready; SPIELT=1; break; }
done
(( ${#B_BILDER[@]} == 0 )) && animation_laden "${K_ORDNER[0]}"

while true; do
    if (( NEU_ZEICHNEN )); then
        NEU_ZEICHNEN=0
        groesse_lesen
        [ -n "$GELADEN" ] && neu_laden
        if ! seite_zeichnen; then
            taste_lesen 1
            case $TASTE in q|Q|ende) break ;; esac
            NEU_ZEICHNEN=1
            continue
        fi
    fi
    warte=1
    if (( SPIELT && ${#F_MS[@]} )); then
        ms=${F_MS[BILD]}
        printf -v warte '%d.%03d' $((ms / 1000)) $((ms % 1000))
    fi
    taste_lesen "$warte"
    if [ -z "$TASTE" ]; then
        # nächstes Bild
        if (( SPIELT && ${#F_MS[@]} )); then
            if (( BILD + 1 < ${#F_MS[@]} )); then
                BILD=$((BILD + 1))
            elif (( SCHLEIFE || MARKE < 0 )); then
                BILD=0
            else
                SPIELT=0
            fi
            buehne_zeichnen
            fuss_zeichnen
        fi
        continue
    fi
    case $TASTE in
        q|Q|ende) break ;;
        hoch)
            NUMMER=""
            if (( MARKE < 0 )); then markieren $(( ${#K_ORDNER[@]} - 1 )); else markieren $((MARKE - 1)); fi ;;
        runter)
            NUMMER=""
            if (( MARKE < 0 )); then markieren 0; else markieren $((MARKE + 1)); fi ;;
        bild_hoch) liste_hoehe; NUMMER=""; markieren $((MARKE - LH)) ;;
        bild_runter) liste_hoehe; NUMMER=""; markieren $((MARKE < 0 ? LH - 1 : MARKE + LH)) ;;
        enter)
            if [ -n "$NUMMER" ]; then
                if (( 10#$NUMMER >= 1 && 10#$NUMMER <= ${#K_ORDNER[@]} )); then
                    markieren $((10#$NUMMER - 1))
                fi
                NUMMER=""
                NEU_ZEICHNEN=1
            elif (( MARKE >= 0 )); then
                BILD=0; SPIELT=1
                buehne_zeichnen
            fi ;;
        o|O)
            if (( MARKE >= 0 )); then
                abnahme_umschalten
                NEU_ZEICHNEN=1
            fi ;;
        s|S)
            if [ "$SEITE" = links ]; then SEITE=rechts; else SEITE=links; fi
            neu_laden
            NEU_ZEICHNEN=1 ;;
        a|A)
            ABSTAND=$(( (ABSTAND + 1) % 4 ))
            neu_laden
            NEU_ZEICHNEN=1 ;;
        l|L)
            SCHLEIFE=$((1 - SCHLEIFE))
            (( SCHLEIFE )) && SPIELT=1
            fuss_zeichnen ;;
        [0-9])
            (( ${#NUMMER} < 2 )) && NUMMER+=$TASTE
            fuss_zeichnen ;;
        ruecktaste|esc)
            NUMMER=${NUMMER%?}
            [ "$TASTE" = esc ] && NUMMER=""
            fuss_zeichnen ;;
    esac
done

terminal_zurueck
trap - EXIT
exit 0
