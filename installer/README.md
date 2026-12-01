# Volcaldera Ashfall Demo localization installer

Both archives install all 28 languages for Steam app 5333400, build 26499342.
The game provides the language picker. Close the game before opening the
installer. On Windows, extract the complete ZIP and keep Resources next to the
EXE. macOS 14 or later uses a universal app for arm64 and x86_64. The Windows
launcher is x86_64 and uses Windows PowerShell. No third-party runtime is
downloaded by either installer.

Sources are adapted from StardewTranslationInstaller revision
`f873861f909895e92f0b49091b374b8ac2900e54`. The macOS SwiftUI view and the
Windows Win32/PowerShell installer layout are retained. The Ren’Py integration
uses a local, hash-pinned overlay in place of SMAPI and Content Patcher.
Build on macOS with Python 3.9 or newer, the Apple command-line tools, and the
x86_64 MinGW compiler and resource tool. Point the build at a clean Steam
installation of the demo. The path must contain the game's `game/` folder.

```sh
python3 -B installer/build.py --steam-demo "/path/to/Volcaldera Ashfall Demo"
```

The build checks the demo's original script hashes, applies the patches in a
temporary directory, and downloads the Noto fonts pinned by URL and SHA-256 in
[`translation/inputs.json`](../translation/inputs.json). The font licenses are
included in the source and both ZIPs. The Steam installation is read-only during
the build.

The output is `dist/installer-1.0.1`. Use `--output PATH` to build into a
different new directory. Add `--release` to record the source revision from a
clean canonical Git checkout in `build-receipt.json`. The macOS app has an ad hoc signature. Apple
notarization and Windows Authenticode signing are absent.

The adapters verify the demo build, preserve the three original scripts and
record ownership in `.vnrevival-ashfall`. Installation checks every file against
SHA-256 and refuses conflicting files. Interrupted installs are recovered from
the journal before the next attempt. QA exercised install, repeat, rollback,
recovery and restore against disposable copies. Source images and movies,
existing official languages, saves and unrelated mods are outside the overlay.
