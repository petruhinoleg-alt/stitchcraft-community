# StitchCraft Community

Turn a photo into a counted cross-stitch chart, pick a thread palette and mark each stitch as you go. The chart editor works on your device without an account or a server.

[![Download APK · For Android](download.svg)](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/StitchCraft-Community.apk)

[Скачать APK для Android](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/StitchCraft-Community.apk) · [Release notes](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest) · [SHA-256](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/SHA256SUMS.txt)

**Android 7.0 or later.** Open the downloaded APK on your device. To update, install over the previous Community release. Export your charts as JSON before uninstalling.

[По-русски](README.ru.md) · [Build checks](https://github.com/petruhinoleg-alt/stitchcraft-community/actions/workflows/check.yml) · [Report a problem](https://github.com/petruhinoleg-alt/stitchcraft-community/issues)

[All releases](https://github.com/petruhinoleg-alt/stitchcraft-community/releases) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md)

![Cross-stitch preview of Irises, a demonstration pattern bundled with StitchCraft](assets/stitched.jpg)

*Irises* · 90 × 60 stitches · 28 colors · 5,400 full crosses. [Original image](assets/irises.jpg) · [Editable example](assets/irises.json)

## Try a chart

1. Open **Try Irises** to start with a fresh copy. Or choose **Make a chart from a photo** and select a JPEG or PNG of up to 16 megapixels and 25 MB.
2. Rotate the photo, set the width (20–240 stitches), choose 2–48 colors, DMC or Anchor, and fabric count. Height follows the photo proportions up to 500 rows.
3. Pinch to zoom. Tap a square in **Mark** mode to toggle completion. Pick a thread, then **Draw**, **Fill** or **Erase**. A blank square and a white stitch are distinct.
4. Reopen the chart from **My charts** to resume. Save a JSON backup before removing the app. A JSON import creates a separate project.

## Take your work with you

| Format | Contents |
| --- | --- |
| PDF | A4 pages with symbols, a thread key and an approximate thread estimate |
| SVG | Scalable color grid with symbols |
| CSV | Thread codes, stitch counts, remaining stitches and estimated lengths |
| PNG | One-pixel-per-stitch color preview |
| JSON | Community chart, colors and completion marks for reimport |

[Read the chart format](FORMAT.md) to build a compatible importer. The guide includes a four-cell test pattern and a Python example for checking the bundled chart without Flutter.

Color matching and thread lengths are estimates. Check a physical swatch before buying thread. The included Anchor equivalents are approximate.

## Build from source

This is the Community source edition for Flutter. It uses the StitchCraft Dart conversion engine, vector drawing code, palette and sample artwork with a separate mobile interface. The store edition's purchases, PRO tools and private services are outside this repository. Use the button above for the signed Android APK.

Install [Flutter 3.50.4](https://docs.flutter.dev/get-started/install) with Dart 3.14.4 or later and Python 3.10+. For Android, set up the Android SDK and a device or emulator. For iOS, use macOS with Xcode. Check your environment with `flutter doctor`.

```sh
git clone https://github.com/petruhinoleg-alt/stitchcraft-community.git
cd stitchcraft-community
python3 prepare.py
flutter pub get
flutter test
flutter run
```

On Windows use `py -3 prepare.py` instead of `python3 prepare.py`. The script generates only missing platform folders from the installed Flutter template, under a separate Community identifier. On subsequent runs it only adds the file picker compatibility fix if the Community Android host needs it. Keep custom changes to generated files backed up outside the checkout.

For an Android development build run `flutter build apk --debug`. The result is in `build/app/outputs/flutter-apk/app-debug.apk`. This build is intended for local testing. The [release workflow](RELEASING.md) signs and checks the universal Android APK separately. An iOS build requires a separate check on macOS.

## How it works

- [pattern.dart](lib/pattern.dart) handles cropping and rotation, transparency-aware resizing, weighted palette selection in OKLab, flood fill and chart serialization.
- [render.dart](lib/render.dart) draws the chart and its symbols for screen, print and SVG. [main.dart](lib/main.dart) provides the English and Russian interfaces and the local SQLite library.
- [Tests](test/pattern_test.dart) cover palette integrity, blank cells, progress, rendering, tiling and invalid data.

The app stores chart data locally. Its own exports contain the chart or its thread list, without the original photo. The system file chooser can save to a cloud folder if you select one. A chart or its thumbnail can still reveal the subject of a photo.

## Credits and licensing

Community code is available under the [MIT License](LICENSE). Third-party resources retain their own terms.

- Thread data © 2026 [ChartAStitch](https://chartastitch.com/dmc-color-chart), adapted to JSON with a subset of mappings under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Source and changes](assets/Floss.txt).
- Manrope © The Manrope Project Authors, [SIL Open Font License 1.1](assets/OFL.txt).
- Vincent van Gogh, [*Irises*, 1890](https://www.metmuseum.org/art/collection/search/436528), The Metropolitan Museum of Art, Open Access (CC0). The bundled chart and stitch preview are adaptations.
- DMC and Anchor are trademarks of their respective owners. This independent project is unaffiliated with the thread manufacturers.

For contributions, see [CONTRIBUTING.md](CONTRIBUTING.md). Please keep private photographs and personal project files out of public issues.
