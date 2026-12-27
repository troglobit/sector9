Change Log
==========

All relevant changes to the project are documented in this file.


[v1.1.0][] - 2026-12-27
-----------------------

### Changes
 - A build for 64-bit Windows: `make windows` cross-builds a zip with
   the game, its DLLs, music and voices in one folder.  Releases have
   it next to the .deb and the AppImages
 - The AppImage and Windows builds check what they download against
   SHA-256 checksums, and the AppImage runtime is a dated release
   instead of the latest build


[v1.0.0][] - 2026-12-17
-----------------------

First release.

### Changes
 - Nine sectors, each ending at a fortress of its own, then the tank
   and ship fuse into one craft for an endless run through open space
 - Keyboard, game controller and mouse controls, made for a one-button
   joystick: hold fire to shoot, wiggle the stick to morph
 - Graphics and sound effects made in code, drawn at the resolution of
   the window, and a voice that names each sector, enemy and fortress
 - `make install` with a menu entry, icon, AppStream metadata and man
   page, `make deb` for Debian, Ubuntu and Linux Mint, and AppImages
   for x86_64 and aarch64

[v1.1.0]: https://github.com/troglobit/sector9/compare/v1.0.0...v1.1.0
[v1.0.0]: https://github.com/troglobit/sector9/releases/tag/v1.0.0
