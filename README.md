# Beast Mode — Social Fitness Tracker

**Mobile App Development (CSC 4360) — Project 02**  
**Team:** Clarence Li and Seul An Kim  
**Repository:** https://github.com/clarenceli00/project02-MAD

## Overview

Beast Mode is a Flutter and Firebase fitness-tracking application that combines personal workout records with a social Feed, challenges, progress visualization, and guided next-workout suggestions. Users can log exercises and sets, review and correct previous workouts, share selected information, and track their progress over time.

**Privacy is a core design goal:** workout history and personal photos are private by default. Users decide what information to publish to the Feed. The app also provides a way to hide another author's posts from a user's own Feed.

## Features

### Authentication and profile
- Email/password registration, sign-in, sign-out, and password reset using Firebase Authentication.
- Google sign-in for the web version.
- Firestore-backed profiles with display name, bio, goals, preferred weight unit (lb/kg), and profile visibility.
- Profile photos stored in Firebase Storage and retained after refreshing or restarting the app. Owners can replace or delete their photos.

### Workout Log
- Create and edit workouts with a date, duration, exercises, sets, repetitions, and weights.
- Attach exercise photos using the device gallery; Android also supports camera capture.
- Store workouts in Cloud Firestore and photos in Firebase Storage.
- Track workout revisions, including edits, soft deletion, and restoration.
- Synchronize saved records across app sessions.

### Social Feed
- Create posts with captions, selected workout details, and optional photos.
- Choose **Everyone** or **Only Me** visibility for a post.
- Like and comment on accessible posts, and delete one's own posts.
- Hide posts by another author and unhide them later. Hidden-author preferences are saved privately in Firestore.
- Load additional posts using cursor-based pagination and a **Load more posts** button.

**Note:** Hiding an author filters the viewer's Feed; it is not reciprocal account blocking and does not prevent that author from viewing public posts.

### Challenges and progress
- Create and join date-bounded workout challenges.
- Submit eligible workouts toward workout-count or total-minutes goals.
- Prevent duplicate credit for the same workout using Firestore transactions and security rules.
- View progress by week, including workout count, minutes, sets, and training volume across 4-, 8-, or 12-week periods.
- Show explanatory messages when history is missing or the sample is too small.

### Next Workout
- Receive conservative, **rules-based** workout suggestions from previous workout history and selected goals (consistency, strength, or endurance).
- Review suggestions and explicitly choose whether to use a draft; suggestions do not silently change workout records.
- Enable or disable suggestions through Firebase Remote Config using `enable_next_workout_suggestions`.

### Additional Firebase integrations
- **Cloud Functions:** `updateWorkoutStatistics` maintains workout summary totals; `recordFeedActivity` records newly shared Feed posts.
- **Firebase Cloud Messaging (Android):** notification handling and navigation to supported destinations such as Feed or Challenges. Android FCM was tested separately from the local Firebase emulators.
- **Firebase Analytics:** event logging is implemented for selected workouts, Feed actions, and Next Workout interactions. Delivery to the Analytics dashboard was **not independently verified** during the final testing period.

## Technology stack

| Layer | Technology |
| --- | --- |
| User interface | Flutter, Dart, Material Design |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| Photo storage | Firebase Storage |
| Server-side processing | Firebase Cloud Functions (JavaScript / Node.js) |
| Notifications | Firebase Cloud Messaging (Android) |
| Feature control and events | Firebase Remote Config, Firebase Analytics |
| Local integration testing | Firebase Emulator Suite |
| Collaboration | Git and GitHub (`main`, `frontend`, and `backend` branches) |

## Project organization

```text
lib/
  main.dart
  app/                        # App navigation and coordination
  features/
    auth/                     # Registration, login, password reset
    profile/                  # Profile details and profile photo
    workouts/                 # Logging, editing, Firestore, revisions
    photos/                   # Photo selection and Storage operations
    feed/                     # Posts, likes, comments, visibility, pagination
    challenges/               # Challenge creation, joins, submissions
    progress/                 # Workout statistics and charts
    next_workout/             # Rules-based suggestions and Remote Config
  services/                   # Notification handling
functions/index.js            # Firebase Cloud Functions
firestore.rules               # Firestore access rules
storage.rules                 # Firebase Storage access rules
firebase.json                 # Emulator configuration
pubspec.yaml                  # Flutter dependencies
screenshots/                  # Submission screenshots
```

## Running the app locally

### Prerequisites
- Flutter SDK and Dart (compatible with the version specified in `pubspec.yaml`)
- Google Chrome for web testing, or an Android emulator/device
- Node.js, npm, Firebase CLI, and FlutterFire CLI
- Access to Firebase project **`project02-59899`**

### 1. Clone and install dependencies

```bash
git clone https://github.com/clarenceli00/project02-MAD.git
cd project02-MAD
flutter pub get
cd functions && npm install && cd ..
```

The project contains generated platform-specific Firebase configuration. If `lib/firebase_options.dart` is missing from a fresh checkout, regenerate it with access to the configured Firebase project:

```bash
flutterfire configure --project=project02-59899 --platforms=android,web
```

### 2. Start Firebase emulators — Terminal 1

```bash
firebase login
firebase emulators:start --only auth,firestore,storage,functions
```

| Service | Local endpoint |
| --- | --- |
| Authentication | `127.0.0.1:9099` |
| Firestore | `127.0.0.1:8080` |
| Storage | `127.0.0.1:9199` |
| Functions | `127.0.0.1:5001` |
| Emulator dashboard | http://127.0.0.1:4000 |

### 3. Start Beast Mode — Terminal 2

**Chrome (recommended for local testing):**

```bash
flutter run -d chrome --dart-define=USE_FIREBASE_EMULATORS=true
```

**Android emulator:**

```bash
flutter run -d android --dart-define=USE_FIREBASE_EMULATORS=true
```

If `android` is not a recognized device ID, run `flutter devices` and use the displayed Android device ID with `-d` instead.

The application uses `127.0.0.1` for Chrome on the development computer and `10.0.2.2` for the Android emulator. Both routes point to the locally running Firebase services. The `USE_FIREBASE_EMULATORS=true` flag is required for local Auth, Firestore, and Storage testing.

**Important:** Emulator accounts and files are separate from production Firebase data. Emulator data may be lost when services stop unless it is exported. Remote Config and Analytics do not automatically use the Auth/Firestore/Storage emulators.

## Data storage and access control

| Resource | Storage location | Access model |
| --- | --- | --- |
| User profile | `users/{uid}` | Owner-only profile record access |
| Workout and revisions | `users/{uid}/workouts/{workoutId}` and `revisions` | Owner-only |
| Workout photos | `workout_photos/{uid}/{workoutId}/...` | Owner-only |
| Profile photos | `profile_photos/{uid}/avatar.png` | Owner-only |
| Feed posts | `posts/{postId}` | Public-to-signed-in users or author-only, based on audience |
| Feed photos | `post_photos/{uid}/{postId}/image.png` | Owner or authorized readers of public posts |
| Hidden authors | `users/{uid}/hiddenFeedAuthors/{authorUid}` | Owner-only |
| Challenges | `challenges/{challengeId}` with membership/submission subcollections | Signed-in access and rule-validated participation |

Security rules are maintained in `firestore.rules` and `storage.rules`. Local rule changes are tested using the emulators; they are **not automatically deployed to production**.

## Testing and verification

The following checks were carried out during development:

| Area | Verification |
| --- | --- |
| Static analysis | `dart analyze lib` returned **No issues found!** during development; rerun after final edits |
| Authentication | Registration/sign-in and profile behavior tested with local Firebase services |
| Workouts | Saving, revision history, and synchronization checked |
| Storage | Workout/post photos uploaded and loaded; profile photos persisted after refresh, replacement, and deletion |
| Feed privacy | Two-account checks for **Only Me** and **Everyone** posts and shared photos |
| Challenges | Progress persisted after refresh; duplicate submissions rejected |
| Cloud Functions | Local workout-statistics and Feed-activity triggers tested |
| Android notifications | FCM notification handling and navigation tested |
| Remote Config | Next Workout enable/disable behavior tested |
| Analytics | Event logging implemented; dashboard delivery verification skipped |

**Pagination and hidden-user filtering:** Implemented in the Feed, with a load-more control and persistent hidden-user records. These are client-side presentation features and do not constitute account-wide blocking. Additional pages are fetched on demand rather than continuously streamed.

## Screenshots

Place the final screenshots in `screenshots/` using these names. The links below will display after the images are added to the repository.

| Screen | Evidence |
| --- | --- |
| Authentication | [Login / Register](screenshots/01-auth.png) |
| Feed | [Posts and photos](screenshots/02-feed.png) |
| Workout log | [Saved workout and exercise](screenshots/03-workout.png) |
| Challenges | [Challenge progress](screenshots/04-challenges.png) |
| Progress | [Workout chart](screenshots/05-progress.png) |
| Profile | [Saved profile photo](screenshots/06-profile.png) |
| Next Workout | [Recommendation screen](screenshots/07-next-workout.png) |
| Firebase Emulator Suite | [Local database and storage](screenshots/08-firebase.png) |

## Building an Android APK

To create an Android release APK:

```bash
flutter build apk --release --target-platform android-arm64
```

Expected output file:

```text
build/app/outputs/flutter-apk/app-release.apk
```

**Production warning:** The command above does not enable emulators. A production-connected APK requires appropriate production Firebase settings, published security rules, and any applicable billing configuration. For a locally connected test build, pass `--dart-define=USE_FIREBASE_EMULATORS=true` and run the local emulators from the development computer. A completed APK build has not yet been verified in this README.

## Team contributions

| Team member | Primary responsibilities |
| --- | --- |
| Clarence Li | Flutter UI, navigation, wireframes, usability, accessibility, and frontend integration |
| Seul An Kim | Firebase Authentication, Firestore and Storage integration, data models, security rules, backend validation, and integration tests |

Both team members collaborated on integration, troubleshooting, and final verification. Work was coordinated through GitHub branches and commits.

## Current limitations

- The Firebase Emulator Suite is the primary environment used for integrated testing; production Firestore and Storage rules were not deployed as part of this local test workflow.
- Firebase Analytics event delivery was not confirmed in DebugView.
- Google sign-in is implemented for the web version; Android Google sign-in is not configured.
- Hidden-author filtering is **not** reciprocal user blocking.
- Profile photos are private to their owners, even when a profile's visibility setting is public.

## Repository

https://github.com/clarenceli00/project02-MAD
