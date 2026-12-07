# Mirror

Personal Windows iPhone mirroring application based on RayrenSX/iPhoneMirror.

Download the Windows x64 portable bundle from [Releases](https://github.com/Alfroud/iphone-mirror/releases). Extract the entire ZIP and run `iPhoneMirror.exe`.

## v1 scope

- USB viewing and touch/keyboard control through the existing developer-service bridge.
- AirPlay wireless viewing and system audio; direct wireless control remains an optional device-dependent route.
- Screenshots and recordings using the bundled media engine.
- Opaque graphite interface, white text, neutral grey cards, Fluent icons, and bundled Inter typography.
- Notifications appear inside the mirrored iPhone; separate Windows notification banners are not included.
- Bluetooth/AssistiveTouch input is disabled. Automatic upstream replacement is disabled.

## Run and set up

Run `outputs/Mirror-v1/iPhoneMirror.exe` after building. Keep the complete folder together.

Connect the unlocked iPhone with a data cable, choose Trust, and use the setup assistant. The assistant checks USB support and offers preparation. Windows may request administrator approval for driver installation.

For control, enable Developer Mode in iPhone Settings > Privacy & Security, restart, and confirm Enable. These phone confirmations cannot be completed silently from Windows. The bridge prepares a compatible developer image. For wireless viewing, connect both devices to the same network, then choose this receiver in iPhone Control Center > Screen Mirroring.

Start mirroring, enable USB control, and use the preview for click, drag/swipe, scrolling and typing. The recording button opens recording settings. All existing settings are accessible from the settings icon.

## Build

Run `./scripts/Build-Personal.ps1` in PowerShell. The script downloads a pinned portable .NET SDK and verifies a pinned upstream runtime archive. It compiles the customized WPF frontend from source, then combines it with unchanged prebuilt upstream native/media/control components. It does not rebuild the C++ engine or Python bridge. See `scripts/personal-build-manifest.json` for provenance and hashes. The original full-source build remains available in `build.ps1` and the upstream documentation.

## Validation status

USB video was verified on an iPhone 17 running iOS 27.2.1, with a 1206 × 2622 preview and 48 kHz stereo audio format. The owner accepted v1 after interactive testing. The automated personal input-policy tests pass. Wireless reception and recording are retained upstream features and were not separately validated in this session. Locked/screen-off control remains experimental.

## Source and notices

Upstream source: https://github.com/RayrenSX/iPhoneMirror at 6ad13174f6929eee828040ce3d5825bde5976780. Runtime: v1.8.5-pre7. Original code is GPL-3.0-only; upstream copyright and third-party notices are retained. Inter is distributed under its included SIL Open Font License. This derivative is not affiliated with Apple or OpenAI.

The public portable release excludes Apple Developer Disk Images and local device data. The bridge prepares developer support files during device setup. The upstream source archive and build recipes are supplied with the release for the unchanged media/control components.
