# Security and privacy

Please test the latest Community release. Older versions do not have a separate patch branch. Please check the latest code before reporting a problem.

## Reporting privately

Open [Security](https://github.com/petruhinoleg-alt/stitchcraft-community/security) and use **Report a vulnerability** if available. If this option is missing, open an issue asking the maintainer to enable private reporting. Keep the issue limited to that request. Wait for a private channel before sharing reproduction steps or sensitive details.

In the private report, include the commit or version, operating system, what happened, the impact and the smallest steps needed to reproduce it. Use a generated chart or a test image. Never send a personal photo, a real chart archive, a signing key or credentials.

## Handling user data

- Keep chart creation and editing offline. Validate size and dimensions before processing file contents.
- A chart, thread list, screenshot or crash log can disclose details about a person or device. Use the bundled examples for public reports.
- Review dependencies, platform permissions and changes to the build workflow before merging changes. Keep signing material outside the checkout.
- Download Android installers from [GitHub Releases](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest). The original v0.1.0 preview contains only source files.

## Verify the Android download

The package ID is `app.stitchcraft.community`. Check the file against the SHA256SUMS.txt for its release. On Windows, use `Get-FileHash .\StitchCraft-Community.apk -Algorithm SHA256`. On Linux, run `sha256sum -c SHA256SUMS.txt` in the download directory.

Use Android SDK Build Tools to inspect the signing certificate.

```sh
apksigner verify --verbose --print-certs StitchCraft-Community.apk
```

The SHA-256 digest of the Community **certificate** should match the value below. The file checksum changes for each release.

```text
294dddfc9d9cc2414aa0b550a66877375719f65ff9442205032adb1b1a32dc07
```

If the signature or checksum does not match, stop and check the download source. Back up charts first if changing from a development build signed with a different key.
