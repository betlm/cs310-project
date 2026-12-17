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

A test account is given in the Step 3 PDF. You can also create a new account with
**Sign up** in the app.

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

## How to Run

### Requirements

- Flutter 3.47.5 (stable) and Dart 3.13.4
- Android Studio with an Android emulator, or a Mac with Xcode for iPhone
- An internet connection (Firebase and Google Maps)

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

### Checking the code

```bash
flutter analyze
```

## Notes

- **Session:** the user stays signed in after the app is restarted. Signing out
  returns to the Welcome screen and the back button cannot reopen the app.
- **Settings:** language, theme (Light / Dark / System) and the notifications switch
  are saved with SharedPreferences.
- **Notifications:** the app asks for notification permission after sign in. On
  Android it may also open the "Alarms & reminders" settings once, so reminders
  arrive at the exact minute.
- **Map:** the map button on Home opens Google Maps with a search for nearby vets or
  pet shops. The app itself does not ask for location permission.
- **Text recognition:** "Fill from photo" in the health record form reads the text on
  the phone; no data is sent to a server.
- **Tests:** the widget tests in `test/` are from Step 2 and will be updated in
  Step 4 (testing), because the app now needs Firebase when it starts.
