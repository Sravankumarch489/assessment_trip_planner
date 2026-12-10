# assessment_trip_planner
assessment of Trip Planner

# TUI Mobility Hub — Trip Planner

A Flutter-based trip planner built with **Flutter 3.50.1** and **Dart 3.14**, with an SDK constraint of `^3.11.3`.

## Architecture

The project follows a feature-first Clean Architecture approach.

```text
lib/
├── core/
│   ├── api/
│   └── theme/
├── features/
│   ├── destinations/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   └── route_planner/
│       ├── data/
│       ├── domain/
│       └── presentation/
└── main.dart

test/
└── domain unit tests
```

- **`core/`** — Shared API client and design system.
- **`features/destinations/`** — City discovery data and domain logic.
- **`features/route_planner/`** — Flight connection parsing, route calculation algorithm, and presentation.
- **`test/`** — Domain-level unit tests.

Riverpod `FutureProvider`s manage API loading, success, and error states.

The cheapest-route algorithm is implemented in pure Dart and remains independent of Flutter and UI components.

## Getting Started

### Requirements

- Flutter 3.50.1
- Dart 3.14
- Backend API running and reachable from the device

### Install dependencies

```bash
flutter pub get
```

### Run the application

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8000
```

**API base URL configuration:**

| Environment | Base URL |
|---|---|
| Local machine | `http://localhost:8000` |
| Android emulator | `http://10.0.2.2:8000` |
| Physical device | `http://YOUR_COMPUTER_LAN_IP:8000` |

For a physical device, ensure that the phone and computer are connected to the same network and that the backend API is accessible from the device.

## Map Integration — OpenStreetMap

The route planner uses **OpenStreetMap** with the Flutter `flutter_map` package.

Supporting packages:

- `flutter_map` — Map rendering and interaction.
- `latlong2` — Geographic coordinates and latitude/longitude calculations.

### Map Features

- Displays the selected flight route on an interactive map.
- Plots individual flight legs using separate polylines.
- Displays city markers for route locations.
- Uses geographic coordinates to position cities and route segments.

### Configuration

Unlike Google Maps, this implementation does not require Google Maps API keys.

Ensure the application has internet access to load map tiles.

**OpenStreetMap attribution:** Display the required OpenStreetMap attribution in the map UI. Follow the applicable tile provider's usage policy when deploying the application.

## Destination Carousel

The destination carousel loads city information and image URLs dynamically from the backend `/cities` endpoint.

Features include:

- Horizontally scrollable destination cards.
- Previewing destinations without automatically selecting them.
- Explicit destination selection through the selection button.
- Animated selection feedback.
- Dynamic city illustrations using the image URLs returned by the API.

The carousel uses the backend-provided image URLs rather than hardcoded local assets.

## Route Calculation Algorithm

The application uses **Dijkstra's shortest-path algorithm** with a binary min-heap to calculate the cheapest available route.

### Supported functionality

- Calculates the cheapest route between departure and destination cities.
- Supports indirect routes through intermediate cities.
- Supports non-negative flight prices.
- Processes flight connections independently of the UI.

### Complexity

Let:
- `V` = Number of vertices (cities).
- `E` = Number of edges (flight connections).

| Metric | Complexity |
|---|---|
| Time | `O((V + E) log V)` |
| Space | `O(V + E)` |

## Verification

Run Flutter static analysis:

```bash
flutter analyze
```

Run unit tests:

```bash
flutter test
```

## Project Notes

- Feature-first Clean Architecture keeps application responsibilities separated.
- Riverpod manages asynchronous API state.
- The route calculation logic is pure Dart and independently testable.
- Destination images are loaded dynamically from the backend.
- OpenStreetMap renders the selected route with separate flight-leg polylines and city markers.
- Backend connectivity is required for destination and flight connection data.
