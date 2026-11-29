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
# Run the Android/iOS app
flutter run

# Run automated tests
flutter test
```

## React Web App and Android Download

The website is the React + TypeScript app in `web/`; Firebase Hosting serves its production build.
The interactive public gift flow is the Flutter web app served from `/mountain/`.
The dashboard mountain is rendered as a Three.js WebGL scene, combining the bundled
glTF character/environment models with procedurally modeled snow and presents rather
than displaying a flat background image.

```bash
cd web
npm install
npm run dev
npm run build
```

Before deploying web changes, rebuild the Flutter gift flow and then the React site:

```powershell
powershell -ExecutionPolicy Bypass -File tool\build_flutter_web.ps1
cd web
npm run build
cd ..
firebase deploy --only hosting
```

Shared mountain links use `/mountain/#/m/<slug>` so visitors open the gift-sending
experience directly. Legacy `/m/<slug>` links redirect there.

Build a signed Android APK with `flutter build apk --release`. The resulting file is
`build/app/outputs/flutter-apk/app-release.apk`. The website links to
`downloads/gift-mountain.apk` in the public GitHub repository because Firebase Hosting's
Spark plan does not allow executable APK uploads.

Android release signing uses a local keystore and `android/key.properties`. Both are
ignored by Git. Keep secure backups of the keystore and its passwords; future app updates
must use the same signing key.

## Connecting Live Firebase

1. Configure your Firebase project with FlutterFire:
   ```bash
   flutterfire configure
   ```
2. Build the public Flutter gift flow and React website, then deploy Firestore rules,
   indexes, and both web experiences:
   ```bash
   powershell -ExecutionPolicy Bypass -File tool\build_flutter_web.ps1
   cd web
   npm run build
   cd ..
   firebase deploy
   ```

Firebase API keys in the Android, iOS, and Flutter client configuration are public client
identifiers, not service-account credentials. Secure access with Firestore Security Rules,
Firebase App Check, and appropriate API-key restrictions.

## Regenerating 3D `.glb` Models

```bash
python tool/generate_glb_assets.py
```
