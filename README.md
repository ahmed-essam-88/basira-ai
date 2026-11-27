# BASIRA AI - بصيرة

*Your World, Without Limits.*

A free, offline-first Android assistant for blind and visually impaired people (Flutter). Arabic (Egyptian/MSA) and English, voice-first, large touch targets, TalkBack friendly.

**Safety:** BASIRA does not replace a white cane or guide dog. It does not detect obstacles, does not tell you when to cross a road, does not diagnose or prescribe, and does not verify that banknotes are genuine. GPS, compass and camera results are estimates. **It has not been tested with blind users yet**, so it must not be called fully accessible.

## Everything here is free
No paid APIs, no keys, no credit card, no accounts, no backend of ours. On-device: Android TTS and speech recognition, Google ML Kit (object detection, image labeling, OCR, barcode, translation), SQLite, SharedPreferences. Free public services (online only, and optional): OpenStreetMap Nominatim and Overpass, routing.openstreetmap.de (walking routes), Open Food Facts, Open-Meteo, Aladhan, open.er-api.com. Dependencies: see `pubspec.yaml` (all open source packages from pub.dev).

## Status of each part of the master prompt
Legend: **works** = implemented, built by CI, not yet tested on real devices by blind users. **limited** = works with stated limits. **not done** = not implemented, reason given.

| Area | Status | Notes |
|---|---|---|
| Voice assistant (Arabic/English commands, repeat, stop, speed, volume, pitch) | works | Uses the phone's Google speech service; offline only if the language pack is installed. Android does not allow unrestricted always-listening, so you press the big mic button. |
| Accessibility (labels, large targets, high contrast, haptics, text size, spoken errors) | works | Needs testing with TalkBack and blind users. |
| Scene description | limited | Photo based (system camera), not live video. ML Kit labels + object boxes -> position (left/right/front, near/far by size). Arabic names via a built-in dictionary plus ML Kit offline translation (downloads once). |
| Find an object ("where are my keys") | limited | Photo based, only for objects ML Kit can label. |
| Colours | works | Centre of the photo, named in Arabic/English. |
| Text reading (OCR) | limited | English, digits, dates: ML Kit. Arabic: Tesseract `ara` model bundled in the app (offline), button marked experimental; accuracy on phone photos is unknown until tested, handwriting and decorative fonts will fail. |
| Reading centre (history, paragraph navigation, resume position, speed) | works | Camera/gallery/pasted text, and TXT, EPUB, DOCX and PDF files (PDFs that are only scanned images have no text: photograph them instead). |
| Barcode/QR + product info | limited | ML Kit scans; product lookup from Open Food Facts (coverage in Egypt is partial, needs internet). |
| Banknotes | limited | Guess from printed digits only; never authenticates. Coins: not done. |
| Medicine box | limited | Reads package text and dates, safety disclaimer, medicine list + alarm via the phone clock. No dosing, no diagnosis. |
| Navigation | limited | Say "take me to X": the app finds X (saved places first, then OpenStreetMap), says the distance, then speaks live walking guidance: which way to turn to face the route (phone compass), turn cues before each corner, heading corrections, distance left, arrival, and recalculation when you leave the route (over 45 m away). Also where am I, nearest pharmacy/hospital/etc., saved places, location share by SMS you confirm. Needs internet for search and routing, GPS can be 10-30 m off in dense streets, the compass needs the phone flat and steady. No obstacle detection and no street-crossing guidance. Public transport: not done (no reliable free data). |
| Emergency | works | Opens the dialer with 123 / 122 / 180 (Egypt) and your contacts; you press call. Location share by SMS you confirm. No silent calling. |
| Phone control and other apps | limited | Flashlight, alarm, timer, settings shortcuts, calls/SMS via system screens (you confirm), web search. Open WhatsApp, Facebook, Messenger, YouTube, Telegram, Instagram, TikTok, Gmail, Maps, Chrome, Spotify, Anghami by voice (if installed). WhatsApp: prepares the message, **you choose the contact and press send**. Optional services you switch on yourself in Android settings: notification reading (reads app, title, text of new notifications since switch-on) and accessibility (reads the current screen aloud, back/home/scroll, presses a named button). The app refuses to press send, pay, delete or confirm. Android does not allow silent sending or acting in other apps without these services, and apps that block accessibility (banking, some secure screens) return no text. Not tested on a real phone yet. |
| Notes, tasks, shopping list, diary, "where I put things" | works | Local SQLite. |
| Weather, prayer times (Egyptian General Authority of Survey), exchange rates | works | Online only. |
| Calculator, unit converter, money totals/change | works | Offline. |
| Sound awareness (doorbell, knock, siren, smoke/fire alarm, car horn, baby cry, phone ring, dog, glass) | limited | YAMNet on device (TensorFlow Lite), mic only, no audio leaves the phone. Works only while its screen is open (no background service), can be wrong or miss sounds, not a safety monitor. |
| Offline model manager | limited | Screen lists the bundled models (ML Kit, Tesseract Arabic, YAMNet) and downloads or deletes the Arabic translation model. Whisper, Vosk and Piper are not included (size, device power); the phone's own speech service is used. |
| Offline speech recognition (Vosk) | not done | Checked: Vosk is Apache 2.0, but the only MSA Arabic model that fits is 318 MB (broadcast Arabic, no Egyptian dialect), the smallest Arabic one (158 MB) is Tunisian, and the Flutter plugin has not been updated for 3 years. Not shipped; the phone's Google speech service is used (offline if its Arabic pack is installed). |
| Entertainment | works | Jokes, riddles, proverbs (built in, offline); music and Quran through a YouTube search. |
| Learning | limited | Braille trainers: unified Arabic Braille letters (checked against https://en.wikipedia.org/wiki/Arabic_Braille) and English grade 1; cell and numbers lessons, TalkBack gesture lesson, voice usage lesson. Contractions, vowel marks and a full curriculum: not done. Indoor beacons: not done. |

## Navigation safety behaviour
Before guidance starts the app speaks that it is approximate, has no obstacle or street-crossing guidance, does not replace a cane, guide dog or companion, and is untested with blind users (`limitsLine()` in `lib/screens/nav_screen.dart`). Directions pause with a spoken message when GPS accuracy is worse than 50 m or the fix is older than 15 s, when no fix arrives for 25 s, when location or permission is lost, and compass cues are withheld when the compass is silent. Say "stop" via the mic button on the guidance screen or press Stop guidance to end it. Guidance runs only while the app is open.

## Build
CI (`.github/workflows/build.yml`) builds a release APK on every `v*` tag and attaches it to the GitHub Release. Locally: `flutter pub get && flutter build apk --release`. The APK is signed with the debug key (fine for sideloading).

## Install
Download `basira-ai-vX.Y.Z.apk` from Releases, allow installs from this source, install. Grant camera, microphone and location when asked (each is explained in the app and only used for the feature you press).

## Privacy
Everything is stored on the device. Photos are processed on the device and are not uploaded. Online lookups (maps, weather, product, rates) send only the query/coordinates needed. Settings -> "Delete all my data" wipes notes, lists and contacts.

## Tests
See `docs/TESTING.md`.
