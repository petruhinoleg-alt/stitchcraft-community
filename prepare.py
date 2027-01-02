"""Generate isolated Android / iOS hosts using the installed Flutter SDK."""
from pathlib import Path
import shutil
import sys
import subprocess
import tempfile
import plistlib

ROOT = Path(__file__).resolve().parent

# file_picker 11.0.2 can skip its Kotlin sources under Android Gradle Plugin 9
# when the Flutter host still opts out of Android's built-in Kotlin support.
KOTLIN_BRIDGE = """subprojects {
    // The picker skips Kotlin on AGP 9, but this Flutter template still opts out
    // of built-in Kotlin. Apply the project's Kotlin plugin in that case.
    if (name == "file_picker" && providers.gradleProperty("android.builtInKotlin").orNull == "false") {
        pluginManager.withPlugin("com.android.library") {
            pluginManager.apply("org.jetbrains.kotlin.android")
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}
"""

def configure_android(folder):
    script = folder / "build.gradle.kts"
    if not script.exists():
        return
    source = script.read_text(encoding="utf-8")
    if 'name == "file_picker"' in source:
        return
    if "subprojects {" not in source:
        raise RuntimeError("Unexpected Flutter Gradle layout")
    # Register before any evaluationDependsOn(":app") call.
    script.write_text(source.replace("subprojects {", KOTLIN_BRIDGE + "\nsubprojects {", 1),
                      encoding="utf-8")


def unsigned_release(folder):
    """Keep signing material off the build runner. Sign only in the release job."""
    script = folder / "app/build.gradle.kts"
    source = script.read_text(encoding="utf-8")
    default = 'signingConfig = signingConfigs.getByName("debug")'
    if default not in source:
        if 'signingConfig = null' in source:
            return
        raise RuntimeError("Review signing configuration for this Flutter template")
    script.write_text(source.replace(default, 'signingConfig = null'), encoding="utf-8")


def main():
    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("Install Flutter and put flutter on PATH.")
    missing = [platform for platform in ("android", "ios") if not (ROOT / platform).exists()]
    if "android" not in missing and (ROOT / "android/app/src/main/AndroidManifest.xml").exists():
        manifest = (ROOT / "android/app/src/main/AndroidManifest.xml").read_text(encoding="utf-8")
        if 'android:label="StitchCraft Community"' in manifest:
            configure_android(ROOT / "android")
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
                configure_android(app / "android")
                resources = app / "android/app/src/main/res"
                for icon in resources.glob("mipmap-*/ic_launcher.png"):
                    shutil.copyfile(ROOT / "assets/mark.png", icon)
                path = app / "android/app/src/main/AndroidManifest.xml"
                text = path.read_text(encoding="utf-8").replace(
                    'android:label="community"', 'android:label="StitchCraft Community" android:allowBackup="false"')
                path.write_text(text, encoding="utf-8")
            shutil.copytree(app / platform, ROOT / platform)
            print("Created", platform)
    print("Next: flutter pub get")

if __name__ == "__main__":
    main()
    if "--unsigned-release" in sys.argv:
        unsigned_release(ROOT / "android")
