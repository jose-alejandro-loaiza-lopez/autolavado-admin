# Autolavado Admin

[**English**](README.md) | [Español](README.es.md)

> Offline order and billing management for a car wash.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![SQLite](https://img.shields.io/badge/SQLite-local-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org/)

## Overview

A Flutter mobile application for managing a car wash from intake to payment. It supports service orders by vehicle type, discounts, tickets, payment receipts, history, reports and a configurable business model. All data is stored locally, so the app works without an internet connection.

## Features

- Dashboard of pending and in-progress orders with elapsed time.
- Service catalog with prices by vehicle category.
- Amount or percentage discounts with a live summary.
- Intake ticket and payment receipt generation.
- Order history and revenue reports.
- Configurable business model for other service businesses.
- Offline SQLite persistence.

## Tech Stack

- Flutter
- Dart
- SQLite
- Material Design

## Getting Started

### Requirements

- Flutter 3.x
- Android Studio or a connected Android device/emulator

### Installation and run

```bash
flutter pub get
flutter run
```

### Tests and release build

```bash
flutter test
flutter build apk --release
```

## Data and backups

The local SQLite schema is version `2` and is recreated from scratch; there is
no migration from previous versions. Dates are stored in UTC and displayed in
the device's local time. Foreign keys are enabled and `ticket_number` is indexed.
Ticket numbers are not globally unique because historical backups may repeat the
same ticket on different dates; `ticket_sequence` prevents reuse going forward.

Backups are JSON or CSV. Automatic backups use a folder selected through SAF
(Google Drive, OneDrive, etc.) and keep one versioned revision per day for seven
days. Restoring from the automatic backup screen replaces the full local state
inside a SQLite transaction.

## GitHub Actions: APK release

The workflow `.github/workflows/release-apk.yml` runs analysis and tests, builds
the release APK and attaches it to a GitHub Release when a `v*` tag is pushed.
It can also be started manually from **Actions → Release APK**. Configure the
repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` to sign the APK.

## Author

**José Alejandro Loaiza López**

- GitHub: [@jose-alejandro-loaiza-lopez](https://github.com/jose-alejandro-loaiza-lopez)
- University: Universidad Central del Valle del Cauca (UCEVA)

## License

This project is shared for academic and portfolio purposes. No license file is currently included.
