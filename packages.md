# Päckchen

Arbeitsliste für die freigegebenen Animationen. Ein Päckchen ist genau eine
Animation. Für jedes Päckchen bekommt die KI nur:

- `animations/<ordner>/<ordner>.txt`
- `animations/<ordner>/notes.md`
- `RULES.md` und `FORMAT.md`

Am einfachsten: `./tools/tako_package.sh --alle` packt alle Animationen ohne
Häkchen in ein Archiv mit Unterpäckchen, die Aufträge stehen in der
`notes.md` jeder Animation. Diese Liste ist die Übersicht dazu.

Ablauf je Päckchen:

1. Dateien hochladen, dazu den Auftrag aus der Tabelle.
2. Die zurückgegebene `.txt` mit `./tools/tako_package.sh --zurueck <datei>`
   übernehmen.
3. `./tools/tako_playground.sh`: ansehen, die Zeile „Anfang/Ende“ muss ✔ zeigen.
4. Passt es: mit O abnehmen, in diesem Dokument das Päckchen abhaken und
   `./tools/tako_save.sh "<Name> überarbeitet"`.

Alle Päckchen haben dasselbe Ziel: Die Animation beginnt und endet mit Ready,
TAKO schaut nach rechts. Der übrige Ablauf bleibt, wie er freigegeben ist.

## A – kleine Korrekturen

| Nr | Animation   | Ordner        | Auftrag |
|----|-------------|---------------|---------|
| [ ] 1 | Bad Encounter | `bad_encounter` | Erstes Bild auf Ready setzen: im Moment schaut ein Auge nach links. |
| [ ] 2 | Beam Me Up    | `beam_me_up`    | Letztes Bild auf Ready mit Blick nach rechts setzen; im Moment endet es mit Blick nach links. |
| [ ] 3 | Hover         | `hover`         | Am Ende zurück zu Ready: das letzte Bild hat die Beine noch in Bewegung. |
| [ ] 4 | Fidget        | `fidget`        | Am Ende zurück zu Ready: TAKO steht zuletzt eine Pixelreihe tiefer. |
| [ ] 5 | Overclock     | `overclock`     | Am Ende die Sonnenbrille absetzen wie in Seriously, Entwurf 04, und mit Ready enden. |
| [ ] 6 | Scanning      | `scanning`      | Wie Overclock: am Ende Brille absetzen und mit Ready enden. |

## B – Blick nach rechts drehen

Diese Animationen wurden mit Blick nach links gezeichnet. Der ganze Ablauf
soll mit Blick nach rechts laufen, ohne sonst etwas zu ändern.

| Nr | Animation   | Ordner        | Auftrag |
|----|-------------|---------------|---------|
| [ ] 7  | Yawn        | `yawn`        | Blick nach rechts, Anfang und Ende Ready. |
| [ ] 8  | Bubblegum   | `bubblegum`   | Blick nach rechts, Anfang und Ende Ready. |
| [ ] 9  | Camouflage  | `camouflage`  | Blick nach rechts, Anfang und Ende Ready. |
| [ ] 10 | Impatient   | `impatient`   | Blick nach rechts, Anfang Ready, am Ende aus der eingesunkenen Haltung zurück zu Ready. |

## C – Gegenstände im Bild

| Nr | Animation   | Ordner        | Auftrag |
|----|-------------|---------------|---------|
| [ ] 11 | Coin Spin   | `coin_spin`   | Die Münze steht schon im ersten und noch im letzten Bild: sie soll in der Animation auftauchen und wieder verschwinden, Anfang und Ende nur Ready. |
| [ ] 12 | Bottle Hide | `bottle_hide` | Die Flasche steht schon im ersten und noch im letzten Bild: sie soll auftauchen und verschwinden; am Ende Blick nach rechts statt links. |

## D – erst entscheiden, dann bauen

Diese Päckchen brauchen zuerst eine Entscheidung von Jango. Die Entscheidung
kommt in die `notes.md` der Animation, erst dann geht das Päckchen an die KI.

| Nr | Animation       | Frage |
|----|-----------------|-------|
| [ ] 13 | Walk            | TAKO läuft nach rechts und bleibt dort stehen. Seitenwechsel (`kind switch`, endet als TAKO rechts) oder Rückweg zum Anfang? |
| [ ] 14 | Walk Backlook   | Wie Walk; dazu beginnt sie mit Blick nach links. |
| [ ] 15 | Squeeze Through | Beginnt schon mit dem Hindernis und endet 14 Spalten weiter. Seitenwechsel, Rückweg oder Abgang? |
| [ ] 16 | Portal          | Beginnt mit dem Portal und Blick nach links, endet woanders. Seitenwechsel, Abgang mit passendem Auftritt oder Rückweg? |
| [ ] 17 | Swim Left       | Ist durch das Spiegeln von Swim Right überflüssig. Streichen? |
| [ ] 18 | Squish und Streamline | Beide 9,4 s lang, die Hälfte der Bilder gleich. Zusammenlegen? |

## Später

- Auftritt zu Nebula: TAKO erscheint aus der Tintenwolke, als `kind entrance`.
- Auftritt zu Swim Right: TAKO schwimmt herein.
- Die 7 Animationen mit Status `ueberarbeiten` und die Entwürfe Mitosis und
  Outbreak.
