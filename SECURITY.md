# Security and privacy

The current Community preview is the version to test. Older previews do not have a separate patch branch. Please check the latest code before reporting a problem.

## Reporting privately

Open [Security](https://github.com/petruhinoleg-alt/stitchcraft-community/security) and use **Report a vulnerability** if available. If this option is missing, open an issue asking the maintainer to enable private reporting. Keep the issue limited to that request. Wait for a private channel before sharing reproduction steps or sensitive details.

In the private report, include the commit or version, operating system, what happened, the impact and the smallest steps needed to reproduce it. Use a generated chart or a test image. Never send a personal photo, a real chart archive, a signing key or credentials.

## Handling user data

- Keep chart creation and editing offline. Validate size and dimensions before processing file contents.
- A chart, thread list, screenshot or crash log can disclose details about a person or device. Use the bundled examples for public reports.
- Review dependencies, platform permissions and changes to the build workflow before merging changes. Keep signing material outside the checkout.
- Only source archives are included in the initial preview. Build from the tagged source when testing this version.
