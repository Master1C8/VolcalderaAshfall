# Volcaldera Ashfall Demo localization

VN Revival's text localization adds 28 languages to Volcaldera Ashfall Demo for Steam. Install the Windows or macOS package, then select a language from the game's menu.

- [VN Revival game page](https://vnrevival.fun/ru/games/volcaldera-ashfall)
- [GitHub Release and SHA-256 checksums](https://github.com/Master1C8/VolcalderaAshfall/releases/tag/v1.0.0)
- [Windows 1.0.0 ZIP](https://vnrevival.fun/api/mod-files/file/volcaldera-ashfall-windows-8d5cd9d52913-1.zip)
- [macOS 1.0.0 ZIP](https://vnrevival.fun/api/mod-files/file/volcaldera-ashfall-macos-c60f96a0a44a.zip)

The installers require Steam demo app `5333400`, build `26499342`. Close the game, extract the complete ZIP and open the installer. On Windows, keep `Resources` next to the executable. The Windows installer targets x64. The universal macOS installer requires macOS 14 or later.

## Edit and build

The editable Ren’Py translations are under [translation/game/tl](translation/game/tl). [The source glossary](glossary.json) and [localized glossaries](glossary-translations.json) share stable term IDs. The [installer documentation](installer/README.md) covers build dependencies, the Steam inputs and the command for building both packages from this checkout.

## Restore the release

Download both installer ZIPs and `SHA256SUMS.txt` from the GitHub Release. In the download folder, run `shasum -a 256 -c SHA256SUMS.txt` on macOS to check the archived ZIPs.

For a rebuild of this release, use the source at tag `v1.0.0` with a clean Steam demo of build `26499342` and follow the installer build instructions at that tag. The rebuild was verified against the published installers by comparing the full installer configuration and all 63 payload files per platform. The original ZIPs are retained for byte-exact recovery.

The [archive manifest](archive-manifest.json) lists the source revision, artifact hashes, original installer checks and hosted screenshot evidence.
