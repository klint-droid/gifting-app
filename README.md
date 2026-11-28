# Gift Mountain (Flutter + 3D `.glb` + Firebase)

An interactive 3D Christmas social experience built with **Flutter**, binary **glTF 2.0 (`.glb`)** 3D assets, **Firebase Authentication**, and **Cloud Firestore** — implementing the Business Requirements Document in [app.md](app.md).

## Key Features

- **Interactive 3D `.glb` Christmas World**:
  - 35 bundled binary glTF 2.0 (`.glb`) 3D models (`assets/models/`) for characters, modular outfits/hats/accessories, virtual gifts, snowy mountain terrain, pine trees, and cozy cabin.
  - Real-time 3D viewport (`GiftMountain3DScene`) with orbit drag, pinch/scroll zoom, snowfall particles, glowing decorations, character reaction animations, and 3D tap hit-testing on placed gifts.
  - Standalone `<model-viewer>` WebGL `.glb` asset inspection via `model_viewer_plus` alongside native multi-mesh 3D previews.
- **Character & Environment Customization**:
  - 8 stylized cute 3D characters, 10 body color swatches, 5 `.glb` outfits, 6 multi-select `.glb` hats/accessories, facial expressions, and 6 Christmas world themes.
- **Zero-Registration Visitor Gift Sending**:
  - Friends open a personal sharing link (`/m/<slug>`) without creating an account, choose a 3D gift & wrap color, write a holiday message (or send anonymously as Secret Santa), and watch it appear on the mountain without overlapping existing gifts.
- **Gift Opening, Sharing & Moderation**:
  - Animated gift unwrapping & message reveal, archiving/removal, QR code & social link sharing (`qr_flutter` + `share_plus`), message reporting, and an Administrator dashboard for moderation & 3D asset management.
- **Firebase Auth + Cloud Firestore Ready**:
  - Complete `FirestoreGiftMountainRepository`, `firestore.rules`, `firestore.indexes.json`, and `firebase.json`.
  - Automatically falls back to a persisted local demo (`Klint's Gift Mountain`) when Firebase credentials have not been configured yet so the app runs out of the box.

## Running Locally

```bash
# Run on Chrome (Web / PWA)
flutter run -d chrome

# Run automated tests
flutter test
```

## Connecting Live Firebase

1. Configure your Firebase project with FlutterFire:
   ```bash
   flutterfire configure
   ```
   Or pass `--dart-define` credentials:
   ```bash
   flutter run -d chrome \
     --dart-define=FIREBASE_API_KEY=... \
     --dart-define=FIREBASE_APP_ID=... \
     --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
     --dart-define=FIREBASE_PROJECT_ID=...
   ```
2. Deploy Firestore rules, indexes, and web hosting:
   ```bash
   flutter build web
   firebase deploy
   ```

## Regenerating 3D `.glb` Models

```bash
python tool/generate_glb_assets.py
```
