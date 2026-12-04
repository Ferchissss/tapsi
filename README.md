# TAPSI — Intelligent Urban Mobility & Ride-Hailing App

**TAPSI** is a cross-platform mobile application built with **Flutter** that connects passengers with nearby drivers in real time in Tarija, Bolivia. It addresses key local transportation challenges such as fare uncertainty, vehicle availability in peripheral zones, and passenger safety through verified driver profiles and live GPS tracking.

**[Download Android APK (Google Drive)](https://google.com)**

---

### Key Features

#### For Passengers (Clients)
* **Interactive Geolocation:** Automatic GPS detection and interactive map selection for pickup and drop-off points.
* **Dynamic Fare & Vehicle Categories:** Upfront pricing and distance/time estimation across three vehicle tiers:
  * **Standard:** Economy ride for up to 4 passengers.
  * **With Roof Rack (*Con parrilla*):** Ideal for luggage or large cargo.
  * **Van:** Designed for groups of 6+ passengers.
* **Real-Time Driver Matching & Tracking:** Live driver assignment via WebSockets with real-time vehicle movement on the map.
* **Safety & Direct Communication:** Displays assigned driver's name, photo, rating, car model, year, color, and license plate, plus in-app chat and direct phone call options.
* **Post-Trip Rating & History:** Driver rating system with quick feedback tags, saved favorite addresses, and complete trip history.

#### For Drivers
* **Real-Time Ride Alerts:** Instant notifications for nearby trip requests.
* **Trip & Availability Management:** Status toggling and arrival/trip-start confirmations.

---

### Tech Stack & Architecture

This project follows **Clean Architecture** principles separated into `core`, `data`, and `presentation` layers, using **BLoC / Cubit** for predictable state management.

* **Mobile Frontend:** Flutter (Dart)
* **State Management:** `flutter_bloc` (Cubit)
* **Maps & Geolocation:** `google_maps_flutter`
* **Real-Time Communication:** `socket_io_client` (WebSockets)
* **Backend & Database:** Firebase (Cloud Firestore) & Node.js / TypeScript server
* **Networking & Security:** `dio` (REST API client), JWT authentication, and `flutter_secure_storage`

---

### Project Structure

```text
├── backend/                  # Node.js + TypeScript server (app.ts) & WebSocket handlers
└── tapsi/                    # Flutter mobile application
    ├── android/ & ios/       # Native platform configurations
    ├── assets/               # Icons, images, and custom fonts
    └── lib/
        ├── core/             # App routes, themes, constants, and dependency providers
        ├── data/             # Models, data sources, and repository implementations
        └── presentation/     # Feature modules (auth, home, trip), Cubits, and UI screens
```

---

### Screenshots

| Home & Route Selection | Vehicle & Fare Tier | Live Driver Tracking |
| :---: | :---: | :---: |
| <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/4d1cc673-af77-418d-9529-0304ffd582e0" />
 | <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/492c9806-4135-46a9-a6d8-c2c0924ae9db" />
 | <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/d03b9c18-df3e-4edb-9d43-83f718d9ae4c" />
 |

---

### Getting Started (Local Setup)

1. **Clone the repository:**
   ```bash
   git clone https://github.com
   cd tapsi
   ```

2. **Install Flutter dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Environment & Firebase:**
   * Add your Google Maps API Key in `android/app/src/main/AndroidManifest.xml` (and `AppDelegate.swift` for iOS).
   * Place your `google-services.json` file inside `android/app/`.

4. **Run the application:**
   ```bash
   flutter run
   ```

---

### Team & Credits

Developed as a Final Project for *Mobile Applications I* at **Universidad Privada Domingo Savio (UPDS)** — Tarija, Bolivia:
* **Fernanda Estrada**
* **Mariel Zenteno Hilarión**
* **Celeste Ortiz**
* **Diego Gerónimo**
