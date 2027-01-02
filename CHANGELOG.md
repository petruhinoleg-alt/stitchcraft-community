# Changelog

## 0.1.1 · Android installer

- Install the signed Community APK directly on Android. One package covers ARM64, ARMv7 and x86-64.
- Use the StitchCraft mark on the Android home screen.
- Verify the APK with the release checksum and the Community signing certificate. A release must pass the Android emulator launch check before publication.

## 0.1.0 · First Community source preview

- Generate charts locally from JPEG and PNG files using DMC or Anchor palettes. Rotate the source and adjust the chart width, fabric count and number of colors.
- Draw, flood-fill, erase, undo and redo changes. Mark completed stitches and resume from a local library.
- Export PDF, SVG, PNG and CSV files. Transfer progress using the [documented JSON format](FORMAT.md).
- Explore [Irises](assets/irises.json) with an English or Russian interface. Use the small [four-cell chart](FORMAT.md#a-four-cell-example) to test integrations.

The Community edition has a separate interface and app identifier. This preview contains source files, with no signed installers. The automated checks target Android debug builds. iOS and physical-device behavior still need verification.
