# Data Leak

- Status: freigegeben
- Im Terminal geprüft: noch nicht
- Quelle: Data Leak Entwurf 02
- Freigegebene Fassung: Entwurf 02

## Entscheidungen

Rechtsblick; abgeschnittene rechte Pixel korrigiert; Bewegungsfläche 11 Spalten Feedback: freigabe.

## Umzug

Am 2026-12-17 aus der oben genannten Quelle Bild für Bild übertragen.
Bitte einmal mit `./tools/tako_render.sh data_leak` im Terminal ansehen und in catalog.txt bei kitty `ok` eintragen, wenn es stimmt.

Am 2026-12-17 nachgebessert: Der Schnitt der Schleife lag falsch. Jetzt beginnt und endet die Animation wieder mit dem Ruhebild in seiner vollen Dauer.
Am 2026-12-17 vereinheitlicht: Die schwarzen Pupillen haben jetzt die Pupillenfarbe 3 wie Ready.
