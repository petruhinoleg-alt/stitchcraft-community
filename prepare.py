"""Generate isolated Android / iOS hosts using the installed Flutter SDK."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import plistlib

ROOT = Path(__file__).resolve().parent

def main():
    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("Install Flutter and put flutter on PATH.")
    missing = [platform for platform in ("android", "ios") if not (ROOT / platform).exists()]
    if not missing:
        print("Existing platform folders kept. Run flutter pub get.")
        return
    with tempfile.TemporaryDirectory(prefix="stitchcraft-") as tmp:
        app = Path(tmp) / "community"
        subprocess.run([flutter, "create", "--no-pub", "--platforms=android,ios",
                        "--org", "app.stitchcraft", "--project-name", "community", str(app)],
                       check=True)
        for platform in missing:
            if platform == "ios":
                path = app / "ios/Runner/Info.plist"
                with path.open("rb") as src:
                    cfg = plistlib.load(src)
                cfg.update(CFBundleDisplayName="StitchCraft Community",
                           NSPhotoLibraryUsageDescription="Choose a photo for an offline cross-stitch chart.")
                with path.open("wb") as out:
                    plistlib.dump(cfg, out, sort_keys=False)
            else:
                path = app / "android/app/src/main/AndroidManifest.xml"
                text = path.read_text(encoding="utf-8").replace(
                    'android:label="community"', 'android:label="StitchCraft Community" android:allowBackup="false"')
                path.write_text(text, encoding="utf-8")
            shutil.copytree(app / platform, ROOT / platform)
            print("Created", platform)
    print("Next: flutter pub get")

if __name__ == "__main__":
    main()
