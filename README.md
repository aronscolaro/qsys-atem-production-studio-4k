# ATEM Production Studio 4K for Q-SYS

<!-- current-main-package -->
**Developed by Aron Scolaro** · [GPLv3](LICENSE) · Version 1.4.6 · Basic 1.3.3

[Download the current Q-SYS package](https://github.com/aronscolaro/qsys-atem-production-studio-4k/raw/refs/heads/main/downloads/qsys-atem-production-studio-4k.zip) · [SHA-256](downloads/SHA256SUMS.txt)

Install the files in `Plugins/`. The archive includes the corresponding editable code in `Source/`. Install only one format for each plugin ID.

Both panels request an ATEM IP on startup if no target is configured. Clearing the last available address cancels connection attempts and clears the connected LED. Enter an address and press Connect to start again.

The Control Suite now shows equally sized PGM and PVW feedback fields inside the right margin. The simplified panel also includes author and license credits.

Control a Blackmagic Design ATEM Production Studio 4K directly from Q-SYS Designer 10.2 and a compatible Core. This repository includes the Control Suite, a simplified plugin and Control Script, and a local CLI.

## Install

1. Extract the plugin package linked above and select the .qplugx in the Plugins folder.
2. Install it in the Q-SYS Designer plugins folder and restart Designer.
3. Add **Video → Blackmagic Design → ATEM Production Studio 4K Control Suite**.
4. Open **Setup** and enter the switcher's IPv4 address before connecting. The default UDP port is 9910.

Use the optional **Default Local IP** property to select a Core network interface in a multi-NIC installation. **Auto Connect** connects when a valid address is configured.

## Control Suite

- **Switcher** covers Program and Preview, Source IDs, Cut, Auto, transition styles and rates, Preview Transition, Fade To Black, DSK 1/2, AUX, and macros 1–10.
- **Audio** exposes the classic mixer, including master, monitor gain/mute, and eight input gains and OFF/ON/AFV modes.
- **Setup** shows connection status, Program/Preview feedback, and plugin information.

Transition FPS defaults to 30. Fade To Black uses `seconds:frames`. Physical sources use IDs 1–8. Additional IDs include Color Bars (1000), Color 1/2 (2001/2002), Media Player 1/2 (3010/3020), and Program/Preview (10010/10011).

## Other integration options

- `qsys/ATEM_Production_Studio_4K_Control_Suite.qplug` is the editable source for the full plugin.
- `qsys/ATEM_Production_Studio_4K.qplug` is the simplified plugin. It exposes Connect, IPv4, Program/Preview, Cut, Auto, and input labels.
- `qsys/atem-basic.lua` runs in a Q-SYS Control Script. Add the matching Program/Preview, connection, and input label controls. `LocalIPAddress` is optional.

## CLI and tests

Use Node.js 20 or later and npm. Replace the example IPv4 address with the switcher address.

~~~sh
npm ci
npm test
npm run atem -- status --ip 192.0.2.12
~~~

Set the endpoint with `--ip` or `ATEM_IP`. The CLI defaults to UDP port 9910 and M/E index 0. The tests cover command payloads and argument validation.

Run the **Package Q-SYS plugin** workflow to build the encrypted `.qplugx`. Install the editable `.qplug` for local development if needed. Use one format per plugin ID.

## Credits

Developed by Aron Scolaro and Jota Soares, with support from Nova_XD Technology Experience and AVXP Experience.

## License

This project is licensed under the [GNU General Public License v3.0 only](LICENSE). See [NOTICE](NOTICE) for development attribution. When redistributing a version, preserve the notices and provide its corresponding source under GPLv3.
