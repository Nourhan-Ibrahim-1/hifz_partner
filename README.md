# Hifz Partner

**Memorize the Quran together.** Hifz Partner links two people as memorization partners: one records a recitation, the other listens, marks the mistakes on each ayah, and both see the result in real time. Partners can also chat and make video calls inside the app.

Mobile Programming course project, Faculty of Computer and Information, Alexandria National University.

**Download the APK:** [Latest release](https://github.com/Nourhan-Ibrahim-1/hifz_partner/releases/latest) (Android, arm64)

---

## Features

### Core
- **Authentication:** sign up and log in with email and password (Firebase Auth). The user stays logged in after reopening the app.
- **Quran from a live API:** all 114 surahs from the AlQuran Cloud API, with search by name or number.
- **Surah reader:** ayahs with the Basmala shown as a header, and recitation audio by Mishary Alafasy for every ayah.
- **Error handling:** loading, empty, offline and timeout states, each with a Retry button.
- **Memorization progress:** mark each surah as *Learning* or *Memorized*. Counters update live from Firestore.
- **Partner system:** every user has an invite code. Enter your partner's code to link, or unlink at any time.
- **Recitations:** record a range of ayahs, listen before sending, then upload. The partner sees it instantly.
- **Partner review:** the partner listens, marks mistakes on ayahs (forgot, tashkeel, wrong word) with a note, then finishes the review. The reciter sees the mistakes read-only.

### Bonus
- **Real-time chat** between partners with typing indicator and read receipts (✓✓).
- **Video calling** with WebRTC (`flutter_webrtc`), using Firestore for signaling: incoming call screen, accept or decline, missed after 30 s, mute, camera on/off, switch camera, hang up.
- **Push notifications (FCM)** for new recitations, finished reviews and chat messages, in the foreground and in the background.
- **Advanced Firebase:** custom Firestore security rules, transactions and batched writes, and offline persistence.

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | Flutter, Material 3 |
| State management | Provider (`ChangeNotifier`) |
| Authentication | Firebase Auth |
| Database | Cloud Firestore (real-time `snapshots()`) |
| Notifications | Firebase Cloud Messaging + Cloudflare Worker |
| Recordings storage | Cloudinary (unsigned upload preset) |
| External API | AlQuran Cloud via `http` |
| Audio | `just_audio` (playback), `record` (recording) |
| Video calls | `flutter_webrtc` |

**Why Cloudinary and a Cloudflare Worker?** Cloud Storage for Firebase and Cloud Functions need the paid Blaze plan, so recordings are stored on Cloudinary and notifications are sent by a free Cloudflare Worker. The Worker checks the sender's Firebase ID token before sending. Authentication, Firestore and Cloud Messaging stay on Firebase. No secret keys are stored in the app.

---

## Project Structure

```
lib/
├── main.dart              App entry, Firebase setup, providers
├── models/                Data classes with fromJson / fromMap
├── services/              API, Firebase, Cloudinary, notifications, call signaling
├── providers/             State (Quran list, reader audio, auth, progress, profile, call session)
├── screens/               One file per screen
└── widgets/               Reusable widgets (error view, ayah tile)
```

**Screens:** Login, Sign up, Home (Surahs, Reviews, Profile tabs), Surah reader, Record, Review, Chat, Incoming call, Video call.

---

## Firestore Data Model

| Path | Stores |
|---|---|
| `users/{uid}` | Name, email, invite code, partner id, FCM tokens |
| `users/{uid}/progress/{surah}` | Learning or Memorized status of each surah |
| `recitations/{id}` | Reciter, partner, surah, ayah range, audio URL, status, mistakes count |
| `recitations/{id}/mistakes/{id}` | Ayah, mistake type and note |
| `chats/{uidA_uidB}` | Typing status |
| `chats/{uidA_uidB}/messages/{id}` | Sender, text, read flag, time |
| `calls/{id}` | Caller, callee, offer, answer, status |
| `calls/{id}/callerCandidates`, `calleeCandidates` | WebRTC ICE candidates |

Security rules are in [`firestore.rules`](firestore.rules): users edit only their own data, recitations are visible only to the reciter and the partner, only the partner can mark mistakes, and only the two members of a chat or call can read it.

---

## API

Base URL: `https://api.alquran.cloud/v1`

| Endpoint | Used for |
|---|---|
| `GET /surah` | List of all 114 surahs |
| `GET /surah/{number}/ar.alafasy` | Ayahs of one surah with audio URLs |

Requests time out after 10 seconds. Offline, timeout, server and empty responses each show their own message with a Retry button.

---

## Getting Started

**Requirements:** Flutter 3.x, an Android device or emulator.

```bash
git clone https://github.com/Nourhan-Ibrahim-1/hifz_partner.git
cd hifz_partner
flutter pub get
flutter run
```

**Build the APK:**

```bash
flutter build apk --release --target-platform android-arm64
```

The APK is created in `build/app/outputs/flutter-apk/`.

**Using your own Firebase project (optional):** run `flutterfire configure`, enable Email/Password sign-in, create a Firestore database and publish `firestore.rules`. For recordings, set your Cloudinary cloud name and unsigned preset in `lib/services/cloudinary_service.dart`.

---

## How to Try It

1. Create two accounts on two phones.
2. On one phone, copy the invite code from **Profile**. On the other, enter it to link.
3. Open a surah, play the audio and mark it Learning or Memorized.
4. Tap **Recite**, record a few ayahs and send.
5. On the partner's phone, open **Reviews → To review**, mark mistakes and finish the review.
6. Try **Chat** and **Video call** from the Profile tab.

---

## Team

| Name | Student ID |
|---|---|
| Nourhan Ibrahim Abdelalim | 2305440 |
| Arwa Salem Shaaban | 2305449 |
| Jaydaa Mohamed Abdelrahim Soliman | 2305284 |
| Fatma Mohamed Abu El-Fotouh | 2405147 |
| Mariam Mohamed Salama | 2405150 |