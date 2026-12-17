# Works Without Signal

An offline-first Flutter application for field agents to record shop visits, even when internet connectivity is unavailable.

## Overview

Field agents often visit locations where network connectivity is unreliable. This application allows them to record shop visits without an internet connection and automatically synchronize pending records when connectivity becomes available.

The application prioritizes local data persistence to ensure that visits are never lost because of network interruptions.

## Features

- **Today's Visits:** View all visits recorded during the current day.
- **Log a Visit:** Record shop name, visit outcome and an optional note.
- **Offline Support:** Create and save visits without an internet connection.
- **Local Persistence:** Store visit records in SQLite so they survive application restarts.
- **Automatic Synchronization:** Detect network connectivity changes and attempt to synchronize pending visits.
- **Sync Status:** Identify whether each visit is pending or successfully synchronized.
- **Failure Handling:** Keep unsuccessful uploads pending for retry.
- **Duplicate Prevention:** Use unique visit IDs to prevent duplicate uploads to the simulated remote service.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application framework |
| Dart | Programming language |
| GetX | State management and dependency injection |
| SQLite (sqflite) | Local database |
| connectivity_plus | Network connectivity monitoring |
| UUID | Unique visit identification |
| intl | Date formatting |
| flutter_test | Automated testing |
| mocktail | Test mocking |

## Architecture

The application follows a feature-based structure using the Repository Pattern.

```text
lib/
├── app/
│   ├── bindings/
│   └── routes/
│
├── core/
│   ├── constants/
│   ├── database/
│   └── network/
│
├── data/
│   ├── models/
│   ├── datasources/
│   │   ├── local/
│   │   └── remote/
│   └── repositories/
│
├── services/
│   ├── connectivity_service.dart
│   └── sync_service.dart
│
├── features/
│   └── visits/
│       ├── bindings/
│       ├── controllers/
│       ├── views/
│       └── widgets/
│
└── shared/
    └── widgets/
```

### Data Flow

```text
            User
              |
              v
       GetX Controller
              |
              v
       Visit Repository
              |
              v
        SQLite Database
       (Source of Truth)
              |
              v
         Sync Service
              |
              v
     Fake Remote Data Source
```

The local database remains the source of truth. The UI reads visit records from SQLite, while synchronization happens independently.

## Offline Synchronization

### 1. Creating a Visit

When an agent records a visit:

1. The application validates the input.
2. A unique visit ID is generated.
3. The visit is saved in SQLite.
4. Its initial synchronization status is set to `Pending`.
5. If connectivity is available, synchronization is attempted.

### 2. Synchronizing Pending Visits

When network connectivity becomes available:

1. ConnectivityService detects the network change.
2. SyncService retrieves pending visits from SQLite.
3. Each visit is sent to the remote data source.
4. Successfully accepted visits are marked as `Synced` locally.
5. Failed uploads remain `Pending`.

### 3. Failure Handling

Failed uploads do not result in local data deletion.

Pending visits remain available for subsequent synchronization attempts.

Unique visit IDs help prevent duplicate records during repeated synchronization attempts.

## Remote Server Simulation

This assessment does not require a real backend API.

A fake remote data source is used to simulate server-side upload behavior, including successful responses and failures.

**Important limitation:** The fake remote data source stores received records in memory. It is not a production backend, and its records do not persist after the application process restarts.

SQLite provides persistent local storage on the device.

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android emulator or physical Android device

### Installation

Clone the repository:

```bash
git clone <https://github.com/darshansoni09/offline_first.git>
```

Navigate to the project:

```bash
cd works_without_signal
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Testing

Run static analysis:

```bash
flutter analyze
```

Run automated tests:

```bash
flutter test
```

Important scenarios to verify:

- Saving visits without internet connectivity.
- Persistence after application restart.
- Automatic synchronization after connectivity returns.
- Failed upload handling.
- Retry after synchronization failure.
- Duplicate upload prevention.
- Multiple pending visits.

## Future Improvements

With additional development time, the application could be extended with:

- A production backend and persistent server-side storage.
- More robust retry scheduling and background synchronization.
- Conflict resolution for records modified across multiple devices.
- Photo attachments for shop visits.
- Integration and end-to-end testing.
- Authentication and secure user-specific data synchronization.

## Assignment Context

Developed as a take-home assessment for the Mobile Application Developer position at ID8NXT.

The application focuses on offline-first design, local persistence, reliable synchronization and maintainable Flutter development.