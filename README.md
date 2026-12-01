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

## Author

**José Alejandro Loaiza López**

- GitHub: [@jose-alejandro-loaiza-lopez](https://github.com/jose-alejandro-loaiza-lopez)
- University: Universidad Central del Valle del Cauca (UCEVA)

## License

This project is shared for academic and portfolio purposes. No license file is currently included.
