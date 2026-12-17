# Walk Backlook

- Status: freigegeben
- Im Terminal geprüft: noch nicht
- Quelle: Motion Lab 02

## Umzug

Am 2026-12-17 aus der oben genannten Quelle Bild für Bild übertragen.
Die Bewegung hängt im Original von der Fensterbreite ab; aufgezeichnet wurde sie bei 60 Spalten.
Bitte einmal mit `./tools/tako_render.sh walk_backlook` im Terminal ansehen und in catalog.txt bei kitty `ok` eintragen, wenn es stimmt.

## Offene Frage

TAKO läuft nach rechts und bleibt dort stehen, dabei blickt er zurück; die Animation beginnt mit Blick nach links. Seitenwechsel (`kind switch`, endet als TAKO rechts) oder Rückweg zum Anfang? Und soll sie mit Blick nach rechts beginnen?
