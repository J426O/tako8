#!/bin/bash
#
# tako_save.sh – den Stand des TAKO-8-Projekts prüfen, in Git speichern und
#                nach GitHub hochladen
#
# Autoren:  J426O, Claude (Anthropic) Opus 5.5
# Version:  1.0
# Datum:    2026-12-17
#
# Beschreibung:
#   Prüft alle Animationsdateien, erzeugt fehlende oder veraltete GIFs neu,
#   zeigt, was sich geändert hat, und speichert den Stand nach einer
#   Rückfrage mit einer kurzen Notiz in Git. Danach wird er nach GitHub
#   hochgeladen. So braucht es keine Git-Befehle von Hand.
#
# Eingaben:
#   Ist keine Notiz angegeben, fragt das Script danach. Die Rückfrage
#   [Y/n] wird mit einer Taste beantwortet, Enter wählt Ja.
#
# Aufruf:
#   ./tools/tako_save.sh "Notiz"   prüfen, speichern und hochladen
#   ./tools/tako_save.sh           wie oben, fragt nach der Notiz
#   ./tools/tako_save.sh --stand   nur zeigen, was geändert ist, und die
#                                  letzten gespeicherten Stände
#   ./tools/tako_save.sh --holen   den neuesten Stand von GitHub holen
#   ./tools/tako_save.sh --hilfe   Hilfe anzeigen (auch -h)
#
# Rückgabewert:
#   0    gespeichert, nichts zu tun, Stand gezeigt oder Hilfe angezeigt
#   1    unbekannter Parameter, Fehler in einer Animation, Git fehlt oder
#        das Speichern oder Hochladen ist fehlgeschlagen
#   130  mit Ctrl+C abgebrochen
#
# Voraussetzungen:
#   Bash ab 4.2, git; das Projekt ist ein mit git clone geholter Ordner.
#   Für die GIFs ImageMagick, siehe tako_render.sh.
#
# Dateien:
#   tools/tako_save.sh     dieses Script
#   tools/tako_render.sh   prüft die Animationen und erzeugt die GIFs
#
# Änderungen in 1.0:
#   - erste Version: Prüfen, GIFs aktualisieren, Speichern mit Notiz,
#     Hochladen, Stand zeigen und neuesten Stand holen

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
RENDER="$SCRIPT_ORDNER/tako_render.sh"

# ---------------------------------------------------------------
# Abschnitt 2: Hilfsfunktionen
# ---------------------------------------------------------------

# Hilfe anzeigen
# Aufruf:   hilfe_zeigen
hilfe_zeigen() {
    echo "$SCRIPT_NAME $VERSION"
    echo "Aufruf: ./tools/$SCRIPT_NAME [\"Notiz\" | --stand | --holen | --hilfe]"
    echo
    echo "  \"Notiz\"    prüfen, GIFs aktualisieren, speichern und hochladen"
    echo "  ohne       wie oben, fragt nach der Notiz"
    echo "  --stand    zeigen, was geändert ist, und die letzten Stände"
    echo "  --holen    den neuesten Stand von GitHub holen"
    echo "  --hilfe    Diese Hilfe anzeigen"
    echo
    echo "Beispiel: ./tools/$SCRIPT_NAME \"Beam Me Up freigegeben\""
}

# Fehlermeldung ausgeben
# Aufruf:   fehler "Text"
fehler() {
    printf '%s%s%s\n' "$ROT" "$1" "$RESET" >&2
}

# Rückfrage mit einer Taste, Standard Ja
# Aufruf:   frage_ja "Frage"
# Ergebnis: Rückgabewert 0 = Ja
frage_ja() {
    local taste
    printf '%s [Y/n] ' "$1"
    IFS= read -rsn1 taste
    echo
    [[ -z $taste || $taste == [yY] ]]
}

# Geänderte Dateien kurz auflisten
# Aufruf:   aenderungen_zeigen
aenderungen_zeigen() {
    git -C "$PROJEKT_ORDNER" status --short | sed 's/^/    /'
}

# ---------------------------------------------------------------
# Abschnitt 3: Parameter und Voraussetzungen prüfen
# ---------------------------------------------------------------

if [ "$EUID" -eq 0 ]; then
    fehler "Das Script als normaler Benutzer starten, nicht als root."
    exit 1
fi

AKTION=speichern
NOTIZ=""
for parameter in "$@"; do
    case $parameter in
        --hilfe|-h) hilfe_zeigen; exit 0 ;;
        --stand) AKTION=stand ;;
        --holen) AKTION=holen ;;
        -*)
            fehler "Unbekannter Parameter: $parameter"
            echo
            hilfe_zeigen
            exit 1 ;;
        *) NOTIZ=$parameter ;;
    esac
done

if ! command -v git >/dev/null 2>&1; then
    fehler "git fehlt. Installieren mit: sudo apt install git"
    exit 1
fi
if ! git -C "$PROJEKT_ORDNER" rev-parse --git-dir >/dev/null 2>&1; then
    fehler "$PROJEKT_ORDNER ist kein Git-Ordner."
    echo "Das Projekt einmal mit git clone holen, siehe README.md." >&2
    exit 1
fi
trap 'echo; exit 130' INT

# ---------------------------------------------------------------
# Abschnitt 4: Stand zeigen und holen
# ---------------------------------------------------------------

if [ "$AKTION" = stand ]; then
    echo "Geändert seit dem letzten Speichern:"
    if [ -z "$(git -C "$PROJEKT_ORDNER" status --short)" ]; then
        printf '    %snichts%s\n' "$GEDAEMPFT" "$RESET"
    else
        aenderungen_zeigen
    fi
    echo
    echo "Zuletzt gespeichert:"
    git -C "$PROJEKT_ORDNER" log -10 --format='    %ad  %s' --date=format:'%Y-%m-%d %H:%M' 2>/dev/null \
        || printf '    %snoch nichts%s\n' "$GEDAEMPFT" "$RESET"
    exit 0
fi

if [ "$AKTION" = holen ]; then
    if [ -n "$(git -C "$PROJEKT_ORDNER" status --short)" ]; then
        fehler "Es gibt ungespeicherte Änderungen. Erst speichern, dann holen."
        aenderungen_zeigen
        exit 1
    fi
    if git -C "$PROJEKT_ORDNER" pull --ff-only; then
        printf '%s✔%s Neuester Stand geholt.\n' "$GRUEN" "$RESET"
        exit 0
    fi
    fehler "Holen ist fehlgeschlagen."
    exit 1
fi

# ---------------------------------------------------------------
# Abschnitt 5: Prüfen, GIFs aktualisieren, speichern und hochladen
# ---------------------------------------------------------------

echo "Animationen prüfen …"
if ! "$RENDER" --pruefen >/dev/null; then
    "$RENDER" --pruefen | grep -v '✔'
    fehler "Erst die Fehler beheben, dann speichern."
    exit 1
fi

# GIFs erzeugen, wo die .txt neuer ist als das GIF oder das GIF fehlt
neu=0
for datei in "$PROJEKT_ORDNER"/animations/*/*.txt; do
    [ -f "$datei" ] || continue
    gif=${datei%.txt}.gif
    if [ ! -f "$gif" ] || [ "$datei" -nt "$gif" ]; then
        "$RENDER" --nur-gif "$datei" >/dev/null || exit 1
        printf '  %s✔%s GIF neu: %s\n' "$GRUEN" "$RESET" "${gif#"$PROJEKT_ORDNER"/}"
        neu=$((neu + 1))
    fi
done
(( neu == 0 )) && printf '  %sAlle GIFs sind aktuell.%s\n' "$GEDAEMPFT" "$RESET"
echo

if [ -z "$(git -C "$PROJEKT_ORDNER" status --short)" ]; then
    # Gespeichert, aber vielleicht noch nicht hochgeladen
    offen=$(git -C "$PROJEKT_ORDNER" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)
    if (( offen > 0 )); then
        if git -C "$PROJEKT_ORDNER" push -q; then
            printf '%s✔%s %d gespeicherte Stände nach GitHub hochgeladen.\n' "$GRUEN" "$RESET" "$offen"
            exit 0
        fi
        fehler "Hochladen ist fehlgeschlagen."
        exit 1
    fi
    echo "Nichts zu speichern, alles ist schon gespeichert."
    exit 0
fi

echo "Geändert:"
aenderungen_zeigen
echo

if [ -z "$NOTIZ" ]; then
    printf 'Kurze Notiz, z. B. "Beam Me Up freigegeben":\n    '
    read -e -r NOTIZ || exit 0
    if [ -z "${NOTIZ//[[:space:]]/}" ]; then
        echo "Abgebrochen."
        exit 0
    fi
fi

if ! frage_ja "Mit der Notiz \"$NOTIZ\" speichern und hochladen?"; then
    echo "Nichts verändert."
    exit 0
fi

git -C "$PROJEKT_ORDNER" add -A
if ! git -C "$PROJEKT_ORDNER" commit -q -m "$NOTIZ"; then
    fehler "Speichern ist fehlgeschlagen."
    exit 1
fi
printf '%s✔%s Gespeichert.\n' "$GRUEN" "$RESET"

if git -C "$PROJEKT_ORDNER" push -q 2>/dev/null || git -C "$PROJEKT_ORDNER" push -q -u origin HEAD; then
    printf '%s✔%s Nach GitHub hochgeladen.\n' "$GRUEN" "$RESET"
    exit 0
fi
printf '%sHochladen ist fehlgeschlagen, der Stand ist aber auf diesem Rechner gespeichert.%s\n' "$GELB" "$RESET"
echo "Später einfach noch einmal ./tools/$SCRIPT_NAME aufrufen."
exit 1
