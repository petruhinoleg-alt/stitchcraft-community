# Contributing to StitchCraft Community

Reproduce the problem with the bundled Irises chart or a small synthetic image. In an issue, describe the platform, Flutter version, steps, expected behavior and actual result. Remove personal photographs, filenames, account details and private logs.

For a change, create a branch, keep the patch focused and add a regression test when behavior changes. Follow the setup steps in the [README](README.md) and run these checks.

```sh
dart analyze
flutter test
flutter build apk --debug
```

Please preserve offline operation, keep existing JSON backups readable and supply English and Russian labels for new controls. Changes to exported charts should include a check for white stitches, blank cells and print tile boundaries. Document the source and redistribution terms of any new resources. Keep signing keys, credentials and generated platform directories out of commits.

If a report concerns a security issue, avoid posting sensitive details publicly. Use GitHub's private vulnerability reporting option when available.
