# Signal Lost

- Status: freigegeben
- Im Terminal geprüft: noch nicht
- Quelle: Signal Lost Entwurf 02
- Freigegebene Fassung: Entwurf 02

## Entscheidungen

Hauptblickrichtung rechts, Scanline und Timing wie Entwurf 01. Freigegeben am 2026-12-16.

## Umzug

Am 2026-12-17 aus der oben genannten Quelle Bild für Bild übertragen.
Bitte einmal mit `./tools/tako_render.sh signal_lost` im Terminal ansehen und in catalog.txt bei kitty `ok` eintragen, wenn es stimmt.

Am 2026-12-17 nachgebessert: Der Schnitt der Schleife lag falsch. Jetzt beginnt und endet die Animation wieder mit dem Ruhebild in seiner vollen Dauer.
Am 2026-12-17 vereinheitlicht: Die schwarzen Pupillen haben jetzt die Pupillenfarbe 3 wie Ready.
