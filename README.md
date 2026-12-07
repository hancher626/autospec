# AutoSpec

CS 1635 User Interface Design Methodology, Fall 2026, Final Project MPX

## About

AutoSpec is a Flutter app for looking up cars. You can see every model a brand made in a given year, or enter a VIN to see the specs of one car. Swipe a car to save it to My Garage. Saved cars stay there after you close the app.

All data comes from the free NHTSA vPIC API.

## Screenshots

| Explore | VIN Decoder | Detail | My Garage |
|---|---|---|---|
| ![Explore](docs/screenshots/explore.png) | ![VIN Decoder](docs/screenshots/vin.png) | ![Detail](docs/screenshots/detail.png) | ![Garage](docs/screenshots/garage.png) |

| Loading | Empty | Error | Offline |
|---|---|---|---|
| ![Loading](docs/screenshots/loading.png) | ![Empty](docs/screenshots/empty.png) | ![Error](docs/screenshots/error.png) | ![Offline](docs/screenshots/offline.png) |

![Swipe to save](docs/gifs/swipe_save.gif) ![Double tap](docs/gifs/double_tap.gif)

Demo video: [Watch on Google Drive](https://drive.google.com/file/d/17qIw-efKqWzZ0pfpy62m-zuVdCllPiAp/view?usp=sharing)

## Data Source

The app uses two NHTSA endpoints. `GetModelsForMakeYear` gives the model list. `DecodeVinValues` gives full specs for a VIN. The API is free and needs no key, so nothing secret is in this repo.

The model list only has make, model and year. So cars opened from the list show a short note instead of specs. The app never makes up values. Anything NHTSA does not report shows as N/A.

| Situation | What you see |
|---|---|
| Waiting for NHTSA | Loading spinner |
| No models found | Empty screen with a reset button |
| NHTSA rejects the VIN | Error screen with the reason from NHTSA |
| No internet or NHTSA is down | Sample data for 8 brands with an OFFLINE SAMPLE label |
| No internet and no sample | Error screen with a retry button |

To try them: search Zzzzz for the empty screen. Enter 1234567890ABCDEFG as a VIN for the error screen. Turn off Wi-Fi and search BMW for offline data.

My Garage is saved on the device with `SharedPreferences`. It only holds public car data.

## Architecture

The app uses MVVM with Provider.

```mermaid
flowchart TD
    subgraph View
        HomeShell
        ExploreView
        GarageView
        VehicleDetailView
    end

    subgraph ViewModel
        ExploreViewModel
        GarageViewModel
    end

    subgraph Model
        VehicleSpec
        DataResult
        NhtsaApiService
        GarageStorageService
    end

    ExploreView -- commands --> ExploreViewModel
    ExploreViewModel -- notifyListeners --> ExploreView
    GarageView -- commands --> GarageViewModel
    GarageViewModel -- notifyListeners --> GarageView
    VehicleDetailView -- toggleSave --> GarageViewModel
    ExploreViewModel --> NhtsaApiService
    GarageViewModel --> GarageStorageService
    NhtsaApiService --> VehicleSpec
    NhtsaApiService --> DataResult
```

**Model** has the data classes and the services that load and save them. All fields are final.

**ViewModel** has the logic and async work. Fields are private and only read through getters. Lists are returned as `UnmodifiableListView`. ViewModels never use widgets or `BuildContext`.

**View** shows the current state and calls ViewModel methods when the user acts.

Network calls use `async` and `await` with a 6 second timeout. JSON is parsed on a background isolate with `compute()`. Each search gets a number, and old answers that come back late are ignored.

## Animation

- **Hero transition.** The car icon on a card flies into the top of the detail page.
- **Spec gauges.** Engine size and cylinder bars fill up with `TweenAnimationBuilder`. They only animate when NHTSA has a real value.
- **Save pulse.** After a double tap, a bookmark icon pops in and settles. Built with `AnimationController` and `ScaleTransition`.
- **Icon swap.** The bookmark button switches between filled and empty with `AnimatedSwitcher`.

## Gesture

- **Swipe right** on a card in Explore to save it.
- **Swipe left** on a card in My Garage to remove it. Tap UNDO to bring it back.
- **Double tap** the spec card on the detail page to save or unsave.
- **Pull down** on the model list to refresh.

Every gesture also has a normal button that does the same thing.

## Accessibility and Theme

The app has one dark theme. All colors come from `app_theme.dart`.

White text on the orange buttons failed WCAG AA, which needs 4.5 to 1. The buttons now use dark text.

| Colors | Contrast | WCAG AA |
|---|---|---|
| White on orange, before | 3.16 | Fail |
| Dark on orange, after | 5.97 | Pass |
| White on red, before | 3.76 | Fail |
| Dark on red, after | 5.02 | Pass |

Text grows with the system setting up to 200 percent. Long text is cut off cleanly instead of breaking the layout. Every icon button has a tooltip that screen readers can read.

## Testing

There are 25 tests and all pass. None of them use the real network.

| File | Tests | Covers |
|---|---|---|
| `autospec_widget_test.dart` | 4 widget | Screens, VIN decoding, double tap, swipe and undo |
| `explore_viewmodel_test.dart` | 9 unit | States, errors, offline flag, retry, late answers |
| `garage_viewmodel_test.dart` | 3 unit | Save, undo, storage |
| `nhtsa_api_service_test.dart` | 9 unit | Parsing, offline data, bad VINs |

```bash
flutter test
```

## Build and Run

You need Flutter on the stable channel with Dart 3.13 or newer, and Xcode on a Mac. The app was built and tested on macOS. The screenshots and video use the macOS version, which the instructor approved.

```bash
git clone https://github.com/hancher626/autospec
cd autospec
flutter pub get
flutter run -d macos
```

The app icon is made for iOS, Android and macOS. The launch screen is made for iOS and Android, since macOS apps do not show one. To make them again after changing `assets/images/app_icon.png`:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Packages used: `provider`, `http`, `shared_preferences`, `google_fonts`, `flutter_launcher_icons`, `flutter_native_splash` and `flutter_lints`.