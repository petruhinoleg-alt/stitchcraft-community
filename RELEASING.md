# Android releases

The [Android release workflow](https://github.com/petruhinoleg-alt/stitchcraft-community/actions/workflows/release.yml) builds a universal APK. Routine commits to main never publish installers.

## Publish from GitHub

1. Update the version in pubspec.yaml using a three-part version and a higher Android build number. For example, the version after `0.1.1+2` could be `0.1.2+3`. Update CHANGELOG.md and merge the changes into main.
2. Open **Actions → Release Android APK → Run workflow**, select **main**, and start the run. The workflow uses the version in pubspec.yaml and creates the matching tag and release. A push of the matching tag such as `v0.1.2` also triggers it. Publishing a GitHub Release manually with a matching tag triggers attachment to that release if GitHub permits adding assets.
3. Check that the signed APK and SHA256SUMS.txt are attached. A separate job installs and launches the APK on an Android 15 emulator before upload. The publishing job downloads the public assets and compares them with the signed files.
4. Keep the APK filename constant. The README points to the latest standard release. A pre-release does not replace that download.

## Signing and verification

The package ID is `app.stitchcraft.community`. The release job uses two repository secrets, COMMUNITY_KEYSTORE_BASE64 for the base64-encoded PKCS#12 keystore and COMMUNITY_KEYSTORE_PASSWORD for its password. The alias is `community`. Keep protected backups outside Git and restrict repository write access. Never share secret values in issues or CI logs.

The Flutter runner has no signing credentials. The signing step on a fresh runner reads the keystore into a temporary file and removes it on exit. The workflow checks the pinned [certificate fingerprint](SECURITY.md), package ID, version, native libraries and bundled chart assets. It rejects debuggable builds and Android internet permission.

## Recovery

Re-run failed jobs from the original run for a temporary outage. If the code needs changes after a tag is published, increment both version numbers for the fix and use a new tag. Existing APKs are never overwritten. For a partially uploaded release, compare the published file with the verified-android artifact from that run and restore only the missing files. Keep the current signing key for upgrades.
