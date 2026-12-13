# Planxes installieren (Windows + Sideloadly, kostenlos)

## Einmalig einrichten
1. **Sideloadly** von https://sideloadly.io herunterladen (Windows 64-bit) und installieren.
   iTunes und iCloud (Web-Versionen, nicht Microsoft Store) sind bereits installiert.
2. **iPhone per USB** anschließen, entsperren, „Diesem Computer vertrauen“ → Vertrauen.
3. **Entwicklermodus** am iPhone: Einstellungen → Datenschutz & Sicherheit → Entwicklermodus → an → Neustart → bestätigen.
   (Der Schalter erscheint evtl. erst nach dem ersten Sideload-Versuch.)
4. **WLAN-Sync** für automatische Verlängerung: iTunes öffnen → iPhone-Symbol → Übersicht → „Mit diesem iPhone über WLAN synchronisieren“ → Anwenden.

## Empfohlen: Impactor (kostenlos, Open Source, läuft im normalen Konto)
Installiert: `C:\Program Files\PlumeImpactor\plumeimpactor.exe` (Version 2.7.3 von github.com/claration/impactor –
**nicht** per winget, das liefert die veraltete 2.6.1).
1. Impactor öffnen, mit der Apple-ID anmelden (immer dieselbe).
2. `Documents\Planxes\IPA\Planxes.ipa` ins Fenster ziehen, Bundle-ID nicht ändern, installieren.
3. Meldung „Application Group … is not available“ beim **ersten** Mal: einfach erneut installieren
   (Impactor legt die Gruppe für App und Widget gleichzeitig an; beim zweiten Versuch existiert sie schon).

## Alternative: Sideloadly
**Sideloadly funktioniert auf diesem PC nur im Windows-Administrator-Konto** (lokale Anisette braucht dort die iTunes/iCloud-Komponenten).
Die aktuelle IPA liegt deshalb immer zusätzlich in `C:\Users\Public\Planxes\Planxes.ipa` (für alle Konten erreichbar).

1. Im Administrator-Konto Sideloadly öffnen.
2. `C:\Users\Public\Planxes\Planxes.ipa` in das Fenster ziehen.
3. Apple-ID eingeben (immer **dieselbe** Apple-ID verwenden, sonst gehen Daten verloren).
4. Unter „Advanced options“: **Bundle-ID NICHT ändern**, „Remove extensions“ **aus** lassen, **Automatic app refresh an**.
5. **Start** drücken, ggf. Apple-ID-Passwort / Bestätigungscode eingeben.
6. Am iPhone: Einstellungen → Allgemein → VPN & Geräteverwaltung → deine Apple-ID → **Vertrauen**.

Updates: neue IPA genauso installieren – sie überschreibt die alte, Daten bleiben erhalten
(gleiche Apple-ID + gleiche Bundle-ID `com.planxes.app`).

## Gültigkeit
Mit kostenloser Apple-ID läuft die Signatur **7 Tage**. Sideloadly verlängert automatisch, wenn der PC an ist und
das iPhone per USB oder im selben WLAN (Bildschirm an) erkannt wird. Planxes zeigt das Ablaufdatum selbst an.
Der Sideloadly-Dienst läuft nur, solange das Administrator-Konto angemeldet ist: zum Wechseln **„Benutzer wechseln“**
statt „Abmelden“ benutzen, dann läuft er im Hintergrund weiter (nach einem PC-Neustart einmal im Admin-Konto anmelden).

## Durchstich-Test (Checkliste)
In der App jede Karte antippen und Ergebnis notieren:
- [ ] Signatur und Ablaufdatum: Datum + Berechtigungsliste (Screenshot)
- [ ] Pausentimer 90 s: Starten → Sperrbildschirm + Dynamic Island zeigen Countdown → Signal nach 90 s
- [ ] Mitteilung: Testen → App schließen → Signal nach 10 s
- [ ] Apple Health: Testen → Berechtigung erteilen → grüner Haken?
- [ ] App Group: Testen → grüner Haken?
- [ ] Backup-Ordner: Ordner in iCloud Drive wählen → Datei in der Dateien-App sichtbar?
- [ ] Vibration: spürbar?
- [ ] Kurzbefehl: Kurzbefehle-App → „Pausentimer starten“ (Planxes) → startet Timer?
- [ ] Datenerhalt: IPA erneut per Sideloadly installieren → „Starts gespeichert“ zählt weiter?
- [ ] Backup-Ordner nach Neustart: „Erneut schreiben“ → funktioniert?
