# Desktop-Widget für Spotify

Ein kleines Windows-Widget mit Playlists, Songliste und Steuerung, in 58 Stilen. Privates Projekt, nicht von Spotify und nicht mit Spotify verbunden.

> **Hinweis:** Das ganze Projekt ist „vibecoded“, der Code wurde also komplett mit KI (Claude) erstellt. Benutzung auf eigene Gefahr: Ich übernehme keine Haftung für Schäden, Datenverlust oder andere Folgen, soweit das gesetzlich zulässig ist.

## Installieren
1. Unter [Releases](../../releases/latest) die Datei `Spotify-Widget-Windows.zip` herunterladen.
2. Rechtsklick auf das ZIP > **Eigenschaften** > **Zulassen**, dann entpacken.
3. `Spotify Widget.exe` starten und den Schritten im Einstellungsfenster folgen.

Zum Einrichten braucht man eine eigene Spotify-App (Spotify Premium nötig) oder die Client ID eines Freundes, der das Konto in seinem Dashboard freigeschaltet hat.

## Ton

Stile mit Schein (Aura und einige Uhren) und die Visualizer bewegen sich zur Musik. Dafür misst das Widget, wie laut der PC gerade spielt, also auch Spiele oder Discord. Aufgenommen, gespeichert oder verschickt wird nichts, und das Mikrofon bleibt aus. Abschalten kannst du das unter Aussehen mit „Auf Musik reagieren“, die Visualizer auf ihrer eigenen Seite.

## Songtext

Auf Wunsch zeigt das Widget den Songtext Wort für Wort auf dem Desktop. Er ist am Anfang aus. Die Texte liegen nicht in diesem Projekt, sondern kommen von der freien Datenbank [LRCLIB](https://lrclib.net). Ist die Funktion eingeschaltet, gehen dafür Titel, Künstler und Songlänge dorthin. Gespeichert werden die Texte nicht. Die Rechte an den Texten liegen bei den jeweiligen Inhabern.

## Visualizer

17 Lichter und Formen, die frei auf dem Desktop schweben, ebenfalls am Anfang aus. Sie können die Grafikkarte stärker auslasten. Dagegen hilft „Sparsam zeichnen“.

## Updates
Das Widget meldet neue Versionen selbst. Installiert wird erst auf Klick.

## Rechte
Alle Rechte vorbehalten. Das Widget darf kostenlos privat benutzt werden. Den Code oder Teile davon zu kopieren, zu verändern, weiterzugeben oder in eigenen Projekten zu verwenden ist ohne Erlaubnis nicht gestattet. Davon ausgenommen sind Bestandteile anderer wie Electron und die Schriften, für sie gelten deren eigene Lizenzen.

Alle mitgelieferten Schriften (Figtree, Doto, Bricolage Grotesque, Nunito, Space Grotesk, JetBrains Mono, Oswald, Playfair Display, Lora und Caveat) stehen unter der SIL Open Font License, siehe `src/ui/fonts`.
