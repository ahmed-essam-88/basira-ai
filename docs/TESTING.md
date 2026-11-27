# Testing

Automated (CI): `flutter analyze`, `flutter test` (calculator, Arabic text normalisation), release build.

Manual checklist, to be done on real phones, ideally with blind users (not done yet; do not claim full accessibility before this):
1. TalkBack on: every screen reachable by swipe, every control has a spoken label, focus order is logical.
2. Voice-only: from the home screen say "what time is it", "battery", "add milk to the shopping list", "nearest pharmacy".
3. Egyptian Arabic recognition with the phone's Google speech language pack, online and offline.
4. OCR: English labels, digits, expiry dates. (Arabic OCR is not available.)
5. Camera: description, find object, colours, barcode on a known product.
6. Navigation: location announcements outdoors, route to a nearby place, arrival announcement. Always with a cane or companion.
7. Emergency: each button opens the dialer with the right number (do not press call during tests).
8. Permissions: deny and re-allow camera, microphone, location; the app must speak a clear message and not crash.
9. Low-end device and no internet.
