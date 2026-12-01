# Volcaldera Ashfall Demo localization

VN Revival's text localization adds 28 languages to Volcaldera Ashfall Demo for Steam. Install the Windows or macOS package, then select a language from the game's menu.

- [VN Revival game page](https://vnrevival.fun/ru/games/volcaldera-ashfall)
- [Latest GitHub Release and SHA-256 checksums](https://github.com/Master1C8/VolcalderaAshfall/releases/latest)

The installers require Steam demo app `5333400`, build `26499342`. Close the game, extract the complete ZIP and open the installer. On Windows, keep `Resources` next to the executable. The Windows installer targets x64. The universal macOS installer requires macOS 14 or later.

## Edit and build

The editable Ren’Py translations are under [translation/game/tl](translation/game/tl). [The source glossary](glossary.json) and [localized glossaries](glossary-translations.json) share stable term IDs. The [glossary source notes](glossary-sources.md) record the source locations and terminology decisions. The [installer documentation](installer/README.md) covers build dependencies, the Steam inputs and the command for building both packages from this checkout.

## Restore the release

Download both installer ZIPs and `SHA256SUMS.txt` from the GitHub Release. In the download folder, run `shasum -a 256 -c SHA256SUMS.txt` on macOS to check the archived ZIPs.

For a rebuild, use the source at the matching release tag with a clean Steam demo of build `26499342` and follow the installer build instructions at that tag. The verified macOS Steam input is depot `5333401`, manifest `6195448849601976573`. The build checks the necessary original files against [the pinned SHA-256 hashes](translation/inputs.json). GitHub Releases retains the published ZIPs for byte-exact recovery.

The [1.0.1 archive manifest](archive-1.0.1.json) records the matched rebuild, installer hashes and changes to the hosted screenshots. The [1.0.0 archive manifest](archive-manifest.json) retains the screenshot baseline and original installer checks.
