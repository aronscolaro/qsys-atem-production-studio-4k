# ATEM Production Studio 4K for Q-SYS

![Suite 1.4.6](docs/badges/suite.svg) ![Basic 1.3.3](docs/badges/basic.svg) ![Q-SYS Designer 10.5.1 F6](docs/badges/designer.svg) [![License GPLv3](docs/badges/license.svg)](LICENSE)

Control a Blackmagic ATEM Production Studio 4K over UDP. Choose **Basic** for an eight-source switcher or **Control Suite** for audio, downstream keyers, AUX and macros.

[![Download Q-SYS ZIP](docs/badges/download.svg)](https://github.com/aronscolaro/qsys-atem-production-studio-4k/raw/refs/heads/main/downloads/qsys-atem-production-studio-4k.zip)　[SHA-256](downloads/SHA256SUMS.txt)　·　**Developed by Aron Scolaro**　·　[aronscolaro.com](https://aronscolaro.com)

![Production Studio Control Suite with switcher, DSK, AUX and macros](docs/images/atem-production-suite-01-switcher.png)

Control Suite groups preview, program and transitions on the Switcher page. The connection area is waiting for an address.

Both editions start disconnected without a target. Clearing the last configured address stops connection attempts and resets the connected indicator.

## Panels and properties

Captured in Q-SYS Designer 10.5.1 on Windows in local emulation (F6).

<details>
<summary>Control Suite properties</summary>

![Control Suite properties including transition frame rate](docs/images/atem-production-suite-properties.png)

</details>

<details>
<summary>Basic panel and properties</summary>

![Basic eight-input panel with preview, program, Cut and Auto](docs/images/atem-production-basic-01-setup.png)

![Basic properties for address, port, M/E and input count](docs/images/atem-production-basic-properties.png)

</details>

## Install

1. Extract the ZIP. Choose **Plugins/ATEM_Production_Studio_4K_Control_Suite.qplugx** for Control Suite or **Plugins/ATEM_Production_Studio_4K.qplug** for Basic.
2. Install it in the Q-SYS Designer plugins folder and restart Designer.
3. Under **Video → Blackmagic Design**, add the chosen Production Studio component.
4. Enter the switcher address in **Setup** on the Suite or **ATEM IP** on Basic. Use UDP 9910 unless the installation requires a different port.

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
