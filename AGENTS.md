# Mirror personal Windows application

- This is Alfred's personal derivative of RayrenSX/iPhoneMirror, based at upstream commit 6ad13174f6929eee828040ce3d5825bde5976780.
- Work in this repository on main. Preserve upstream copyright and third-party notices.
- v1 targets Alfred's iPhone 17 on iOS 27.2.1: USB video/input, AirPlay wireless reception, system audio, recording, and basic click/swipe/type. Bluetooth/AssistiveTouch input is excluded by user preference.
- Default to an English, opaque dark grey interface with white text and neutral grey cards. Keep existing settings categories and accessible labels.
- Keep device trust, Developer Mode and actual device test results explicit. Do not claim a connected phone, input service, notification forwarding or successful device test without evidence.
- Keep caches, binaries, captures, pairing data and credentials out of Git. Use scripts/Build-Personal.ps1 for the managed UI build with a pinned upstream runtime; this is not a full native rebuild.
- Deliver the runnable bundle under outputs/Mirror-v1. Keep runtime files together.
- The authorized GitHub destination is Alfroud/iphone-mirror (not alfroud4920). The user has authorized making it public and publishing v1. Verify owner and visibility when publishing. Keep all personal data out of source and release artifacts.
