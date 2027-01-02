# PetPocket 🐾

PetPocket is a Flutter mobile application for pet owners who want to keep all of
their pets' care information organized in one place. Pet owners often track
vaccinations, medications, vet visits, and daily care routines across paper
booklets, notes, and photo galleries, which makes important dates easy to miss.

With PetPocket, users can create a separate profile for each of their pets and:

- Keep health records such as vaccinations, vet visits, medications, and parasite
  treatments, and fill a record from a photo of a document (on-device text recognition)
- Track weight changes over time with a chart
- Set one-time or daily reminders that arrive as phone notifications
- Manage a shopping list of supplies for each pet
- Keep a photo album for each pet
- Find nearby veterinarians and pet shops on Google Maps

The app is available in English and Turkish, with light and dark themes, and runs on
Android and iOS. PetPocket is a record-keeping and reminder tool; it does not provide
medical advice.

## Group Details

**CS310 Mobile Application Development – Fall 2026**
**Group:** 44

| Name | Student ID |
|------|------------|
| Ayça Ceylin Oktay | 35315 |
| Betül Merey | 33963 |

**Step 1 Coordinator:** Betül Merey

**Step 2 Coordinator:** Ayça Ceylin Oktay

**Step 3 Coordinator:** Betül Merey

**Step 5 Coordinator:** Ayça Ceylin Oktay

## Tech Stack

- Flutter 3.47.5 (stable channel), Dart 3.13.4
- Firebase Authentication (email and password)
- Cloud Firestore
- Provider (state management)
- SharedPreferences (saved settings)
- flutter_local_notifications + timezone (reminder notifications)
- google_mlkit_text_recognition (reading text from photos)
- image_picker, url_launcher

## Step 3 – Data Integration

All data now comes from Firebase. The sample data from Step 2 was removed. Each
user signs in with email and password, and their data is saved in Cloud Firestore,
so it stays after the app is restarted and is the same on every device.

### Architecture

```
Firestore  →  Service (lib/services)  →  Model.fromMap (lib/models)  →  Provider (lib/providers)  →  Screen
```

- **Models** (`lib/models/`) have `toMap()` / `fromMap()` for Firestore and are null-safe.
- **Services** (`lib/services/`) are the only classes that talk to Firebase. Widgets
  never call Firebase directly.
- **Providers** (`lib/providers/`) hold the shared state (pets, reminders, supplies,
  weights, health records, photos, settings, signed-in user) and listen to Firestore
  streams, so screens update automatically when the data changes.
- Screens use `setState` only for local state, such as a form that is being saved.

### Firestore structure

Every user's data is stored under their own user id:

```
users/{uid}/
  pets/{petId}
  reminders/{reminderId}        (petId)
  healthRecords/{recordId}      (petId)
  weights/{entryId}             (petId)
  supplies/{itemId}             (petId)
  photos/{photoId}              (petId)
```

Records that belong to a pet store its `petId`. When a pet is deleted, all of its
records are deleted in the same batch.

Photos (pet profile photos and the photo album) are resized, compressed and stored
in Firestore as base64 text, so they show on every device without Cloud Storage.

### Security rules

Each user can read and write only their own data:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### Firebase setup

No setup is needed to run the app. The Firebase configuration files are in the
repository, so the app connects to our Firebase project (`petpocket-group44`):

- `android/app/google-services.json` (Android)
- `lib/firebase_options.dart` (Android and iOS)

These files only contain the public client configuration of the Firebase project.
No private keys or service account files are committed.

A test account is given in the PDF report. You can also create a new account with
**Sign up** in the app (the email address must be verified with the link that is
sent to it).

<details>
<summary>Optional: using your own Firebase project</summary>

1. Create a Firebase project and add an Android app (package
   `com.example.cs310_project`) and an iOS app (bundle id
   `com.cs310group44.petpocket`).
2. Replace `android/app/google-services.json` and the values in
   `lib/firebase_options.dart` (or run `flutterfire configure`).
3. In the Firebase console, enable **Authentication → Email/Password**.
4. Create a **Cloud Firestore** database and publish the security rules above.

</details>

## Step 5 – Persistence, Offline Use, Testing and Release

### Saved on the device (SharedPreferences)

| What | Where in the code |
|------|-------------------|
| Language, appearance (Light / Dark / System), notifications switch | `lib/providers/settings_provider.dart` |
| Last open tab and the active pet, saved per user | `lib/services/last_selection_service.dart` |
| An unfinished reminder form, saved per user | `lib/services/reminder_draft_service.dart` |

If a saved value is missing, has the wrong type or is not an allowed value, it is
ignored and the default is used, so broken saved data cannot crash the app.

### Offline use

- **Offline cache:** Firestore's offline cache is turned on in `lib/main.dart`
  (100 MB), so the last loaded data is shown without internet.
- **Offline banner:** when the data comes only from the cache, a banner says
  *"You're offline. Showing saved data. Changes will sync when you're back
  online."* (`lib/providers/sync_status_provider.dart`, shown on every screen
  from `MaterialApp.builder`).
- **Saving offline:** if the server does not answer within 3 seconds, the change is
  kept on the phone and the app shows *"Saved on this device. It will sync when you
  are online."* instead of loading forever (`lib/utils/offline_write.dart`). Firestore
  sends the change when the phone is online again.
- **After sign out:** every user's data is read only from `users/{uid}`. On sign out
  the providers clear their data, and the saved active pet and reminder draft of that
  user are removed, so the next user cannot see them.
- All persistence and caching code is in services, providers and `lib/utils`, not in
  widgets.

### Tests

The tests use in-memory fake services (`test/helpers/`), so they do not need
Firebase or internet.

| Folder | What is tested |
|--------|----------------|
| `test/models/` | `toMap` / `fromMap`, safe defaults for broken data, pet age |
| `test/providers/` | Providers with fake services: loading, saving, errors, offline saving, sign out, email verification, offline banner |
| `test/services/` | SharedPreferences persistence (last tab, active pet, reminder draft), text recognition parsing |
| `test/utils/` | Offline save helper |
| `test/widgets/`, `test/screens/` | Widget tests: empty state, sign-in form, verify email screen |

Persistence is tested in `settings_provider_test.dart`,
`last_selection_service_test.dart` and `reminder_draft_service_test.dart`.

### Fixed bugs

All bugs are GitHub Issues with the `bug` label, and each one is closed by the
commit or pull request that fixes it:
[closed bug issues](https://github.com/betlm/cs310-project/issues?q=is%3Aissue+label%3Abug+is%3Aclosed).

### Release

The Android release APK is on the
[v1.0 release](https://github.com/betlm/cs310-project/releases/tag/v1.0) page.
The APK is not committed to the repository.

## How to Run

### Requirements

- Flutter 3.47.5 (stable) and Dart 3.13.4
- Android Studio with an Android emulator, or a Mac with Xcode for iPhone
- An internet connection (Firebase and Google Maps)

### Install the release APK (Android)

1. Download `app-release.apk` from the
   [v1.0 release](https://github.com/betlm/cs310-project/releases/tag/v1.0).
2. Open the file on an Android phone or drag it onto a running emulator.
3. If Android asks, allow installing apps from this source. Play Protect may say the
   app is not recognized, because it is not from the Play Store; choose
   **Install anyway**.

### Android emulator

1. Clone the repository and open the project folder:
   ```bash
   git clone https://github.com/betlm/cs310-project.git
   cd cs310-project
   ```
2. Install the packages:
   ```bash
   flutter pub get
   ```
3. Start an Android emulator (Android Studio → Device Manager → ▶) and check that
   Flutter can see it:
   ```bash
   flutter devices
   ```
4. Run the app:
   ```bash
   flutter run
   ```
   If more than one device is listed, use `flutter run -d <device-id>`.

The app was tested on the Pixel 9, Pixel 6 Pro and Small Phone emulators.

### iPhone (real device)

The app was tested on an iPhone 14 Pro Max with iOS 26.6.2 and Xcode 27.2.
The minimum iOS version is 15.5 (needed by the text recognition package).

1. Run `flutter pub get`, then open `ios/Runner.xcworkspace` in Xcode.
2. In **Runner → Signing & Capabilities**, choose your own **Team** (a free Apple ID
   works). If Xcode says the bundle id is not available, change the bundle id
   locally (for example add `.yourname` at the end); Firebase still works.
3. Connect the iPhone, tap **Trust**, and turn on **Settings → Privacy & Security →
   Developer Mode**.
4. Run:
   ```bash
   flutter run --release -d <device-id>
   ```
5. The first time, allow the developer in **Settings → General → VPN & Device
   Management**, then open the app.

### Checking the code and running the tests

```bash
flutter analyze
flutter test
```

To run one test file:

```bash
flutter test test/providers/settings_provider_test.dart
```

## Notes

- **Session:** the user stays signed in after the app is restarted. Signing out
  returns to the Welcome screen and the back button cannot reopen the app.
- **Email verification:** after signing up, the app shows a "Verify your email"
  screen until the link in the email is clicked. The email can be sent again from
  that screen.
- **Settings:** language, theme (Light / Dark / System) and the notifications switch
  are saved with SharedPreferences.
- **Notifications:** the app asks for notification permission after sign in. On
  Android it may also open the "Alarms & reminders" settings once, so reminders
  arrive at the exact minute.
- **Map:** the map button on Home opens Google Maps with a search for nearby vets or
  pet shops. The app itself does not ask for location permission.
- **Text recognition:** "Fill from photo" in the health record form reads the text on
  the phone; no data is sent to a server. It is available on Android only (see Known
  Bugs).

## Known Bugs and Limitations

- **Text recognition on iPhone:** the "Fill from photo" button is hidden on iOS,
  because the text recognition model files are not included in the iOS build and
  the app crashed there. It works on Android.
- **Reminders on another phone:** reminders are saved in Firestore, but notifications
  are scheduled on the phone. A reminder added on one phone starts notifying on
  another phone only after the app is opened there.
- **Photos:** photos are resized and compressed so each one fits in a Firestore
  document (1 MB limit), so their quality is lower than the original.
- **Offline:** signing in and signing up need internet. Changes saved offline are
  lost if the app is deleted before the phone goes online again.
- **Release APK:** the APK is signed with the debug key, so Android shows a Play
  Protect warning when it is installed.
