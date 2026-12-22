# HAM Sky Term

A terminal for packet radio through amateur satellites, for Windows and Linux.

HAM Sky Term shows the AX.25 frames received by your modem and sends your own
frames through satellite digipeaters. It can also pass the received frames to the
[SatNOGS DB](https://db.satnogs.org) and report the satellites you hear to the
[AMSAT status page](https://status.amsat.org).

![The main window, with example calls](docs/images/main.png)

## Features

- Receive and send AX.25 UI frames through a KISS modem over TCP/IP
- A second, receive-only modem at the same time
- Transmission lines with prepared messages (macros) for CQ, answers and QSOs
- Heard list, and your own frames shown when the satellite repeats them
- Satellite list with VIA calls, frequencies and notes
- Station position on a map, APRS position and Maidenhead locator
- SatNOGS DB upload of received frames, manual or automatic
- AMSAT status reports, written by you or prepared automatically for each pass,
  sent on request or immediately
- Saving of the received traffic to a file

## What you need

- A radio and antennas for the satellite
- A modem program that offers a **KISS server over TCP/IP**, on the same computer
  or on another computer of your network

HAM Sky Term does not control the radio: it does not tune, correct the Doppler
shift or calculate passes.

## Download

Ready-to-run programs for Windows and Linux are on the
[Releases](../../releases) page. There is no installer: unpack the zip into a
folder of its own and start the program from that folder. It keeps its settings
there, in `hamskyterm.xml`.

## Manual

The user manual is in [docs/HamSkyTerm_manual.pdf](docs/HamSkyTerm_manual.pdf)
(the editable version is `docs/HamSkyTerm_manual.odt`).

## Building from source

1. Install [Lazarus](https://www.lazarus-ide.org) (developed with Lazarus 4.8 and
   Free Pascal 3.2.2).
2. Install the packages used by the project:
   - **lazMapViewerPkg** and **industrial**: they come with Lazarus, install them
     with *Package > Install/Uninstall Packages*
   - **lnetvisual**: part of lNet, available in the *Online Package Manager*
3. Open `hamskyterm.lpi` and choose *Run > Build*.

Sending to SatNOGS and AMSAT uses HTTPS:

- **Windows:** put `libssl-3-x64.dll` and `libcrypto-3-x64.dll` (OpenSSL 3) next
  to `hamskyterm.exe`. You find them in the release zip. The old OpenSSL 1.0
  files (`libeay32.dll`, `ssleay32.dll`) are not used any more.
- **Linux:** the OpenSSL libraries (`libssl`, `libcrypto`) must be installed; most
  distributions already have them.

## Third-party software

The Windows release includes the OpenSSL 3 libraries `libssl-3-x64.dll` and
`libcrypto-3-x64.dll`, made by the [OpenSSL Project](https://www.openssl.org) and
distributed under the Apache License 2.0. Their license is in
`OPENSSL-LICENSE.txt` in the release zip; their source code is at
<https://github.com/openssl/openssl>.

## License

Copyright (C) 2026 IV3ZXF

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. See [LICENSE](LICENSE).

This program is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
PARTICULAR PURPOSE.
