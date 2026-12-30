# EarBudsTray

A macOS menu bar app, also for iPhone and iPad, that shows the battery of J53 Bluetooth earbuds and changes their settings.

## Features

- **Battery:** left, right and case, with charging state, also in the macOS menu bar. A part that is no longer detected keeps its last known level, shown dimmed.
- **Low battery notifications:** at 20%, 10% and 5%, for each earbud and the case.
- **Audio:** presets, equalizer, bass, treble, game mode, volume, noise control and microphone.
- **Touch:** the action of each gesture, per side. On the J53 used for testing, triple tap and long press did not seem to respond.
- **Clean:** a 30-second low tone that clears the speaker mesh.
- **Test:** a left/right check and a sweep from 20 Hz to 20 kHz.
- **Find:** makes one or both earbuds play a loud sound.
- **Connection** (macOS only): connects or disconnects the earbuds' audio, and tries to connect it once, after a 3-second countdown, when they come out of the case.
- **Device:** rename, lights, firmware information, restart, power off or change earbuds.
- **Launch at login** (macOS only).

Volume is the system one, so it works with any earbuds. Noise control, microphone, lights and power off are always shown, but have no effect on earbuds whose firmware does not support them, such as the J53 used for testing.

## Requirements

- macOS 15 or later, or iOS / iPadOS 18 or later
- Xcode 26 or later and [Homebrew](https://brew.sh) to build
- J53 earbuds (Jieli chip). Other Jieli earbuds might work, but none has been tried.

## Install

On a Mac, with [Homebrew](https://brew.sh):

```sh
brew install --cask lorypelli/tap/earbudstray
```

To update to the latest release:

```sh
brew upgrade --cask lorypelli/tap/earbudstray
```

The cask is in [lorypelli/homebrew-tap](https://github.com/lorypelli/homebrew-tap). The app is not notarized by Apple, so the cask removes the quarantine flag that would stop macOS from opening it.

## Build

The Xcode project is not in the repository: `make setup generate` installs [XcodeGen](https://github.com/yonaskolb/XcodeGen) from the `Brewfile` and generates it from `project.yml`. `make secrets-debug`, needed only once, creates the certificate that signs the Debug build on the Mac.

```sh
make setup generate secrets-debug
open EarBudsTray.xcodeproj
```

Then press Run in Xcode, or build from the terminal:

```sh
xcodebuild -configuration Release
cp -R build/Release/EarBudsTray.app /Applications
```

On the first launch, allow Bluetooth access. Clean and Test play audio, so the earbuds must also be connected in the system Bluetooth settings.

For iPhone and iPad, pick your device in Xcode. To sign with your own team, add your Apple ID in Xcode and run `make secrets-team generate`. These versions build but have not been tested on a device.

## Development

`make format lint` formats and lints the Swift files with `swift-format`. Run `make generate` after adding or removing a Swift file.

The app talks to the earbuds over Bluetooth LE using Jieli's RCSP protocol.

## Credits

The authentication is adapted from [OpenRCSP-SDK](https://github.com/JonyBepary/OpenRCSP-SDK) by JonyBepary.

## License

[MIT](LICENSE.md)
