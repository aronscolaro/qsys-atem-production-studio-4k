# ATEM Production Studio 4K + Q-SYS Core 24f

Plugin Q-SYS Designer 10.2 e utilitário de linha de comando para o Blackmagic Design ATEM Production Studio 4K.

## PC

```powershell
npm ci
npm run atem -- status --ip 192.0.2.12
```

Substitua o IP de exemplo pelo endereço do switcher. Use `--ip` ou `ATEM_IP`.

Defaults:
- `ATEM_PORT=9910`
- `ATEM_ME=0`

## Q-SYS Plugin Control Suite

Baixe o `.qplugx` em [Releases](https://github.com/aronscolaro/qsys-atem-production-studio-4k/releases/download/v1.4.4/ATEM_Production_Studio_4K_Control_Suite.qplugx) ou use `qsys/ATEM_Production_Studio_4K_Control_Suite.qplug` para o plugin completo do Q-SYS Designer 10.2.

- Nome no Designer: `Video > Blackmagic Design > ATEM Production Studio 4K Control Suite`
- Pretty name: `ATEM Production Studio 4K Control Suite 1.4.4`
- Autores: Aron Scolaro, Jota Soares
- Apoio: Nova_XD Technology Experience, AVXP Experience
- Paginas: `Switcher`, `Audio`, `Setup`
- `ATEM IP` abre em branco por padrao; preencha com o IPv4 do switcher.
- `Default Local IP` existe so como propriedade avancada para Core com multiplas redes; nao ha controle visual de Local IP.

Recursos do Control Suite:

- Switcher: Program/Preview, Source ID, Cut, Auto, estilos e taxas de transicao, Preview Transition, Fade To Black, DSK 1/2, AUX e macros 1..10.
- Os botoes Program e Preview mantem o estado selecionado e acompanham Cut, Auto e alteracoes feitas diretamente no ATEM.
- `Fade To Black Rate` usa um slider horizontal e um campo no formato oficial `segundos:frames`, como `2:14`. A propriedade `Transition FPS` (padrao `30`) define quantos frames formam um segundo.
- Audio classico: ganho master, ganho/mute do monitor e oito entradas com ganho e modos `OFF`, `ON` e `AFV`.
- Setup: conexao, status, feedback de Program/Preview e informacoes do plugin.

## Q-SYS Plugin Simples

Use `qsys/ATEM_Production_Studio_4K.qplug` para o controlador basico, versao `1.3.1`, no Q-SYS Designer 10.2.

O plugin cria os pinos automaticamente:

- Inputs: `Connect`, `Preview1`..`Preview8`, `Program1`..`Program8`, `Cut`, `Auto`
- Inputs/outputs de texto: `IPAddress`
- Outputs: `Connected`, `Status`, `ProgramSource`, `PreviewSource`, `Input1Label`..`Input8Label`

## Distribuicao QPLUGX

O Control Suite pode ser gerado como `.qplugx` criptografado com a ferramenta oficial da Q-SYS:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-qplugx.ps1
```

O script baixa ou atualiza o `PluginEncryptionTool`, le a versao diretamente do `PluginInfo` e gera:

- `release\ATEM_Production_Studio_4K_Control_Suite_<versao>.qplugx`
- `release\SHA256SUMS.txt`

O `.qplugx` pode ser instalado com duplo clique ou copiado para `Documents\QSC\Q-Sys Designer\Plugins`. A criptografia impede a leitura e alteracao direta do codigo, mas nao representa certificacao ou verificacao oficial do plugin pela Q-SYS.

Propriedades no Inspector:

- `Default ATEM IP`: deixe vazio para nao preencher o campo automaticamente
- `Default Local IP`: deixe vazio, exceto se precisar prender o UDP em uma NIC/IP especifica do Core. Nao ha pino visivel de Local IP no plugin.
- `ATEM Port`: padrao `9910`
- `M/E`: padrao `0`
- `Input Count`: padrao `8`
- `Auto Connect`: inicia a conexao assim que o design roda

Instalacao manual:

1. Copie `qsys/ATEM_Production_Studio_4K.qplug` para a pasta de plugins do usuario do Q-SYS Designer.
2. Reinicie o Q-SYS Designer.
3. Adicione `Video > Blackmagic Design > ATEM Production Studio 4K` no design.
4. Rode no Core 24f na mesma rede/VLAN do ATEM.

Source IDs uteis neste ATEM:

- `1`..`8`: entradas fisicas
- `1000`: Color Bars
- `2001`, `2002`: Color 1/2
- `3010`, `3020`: fontes internas MP1/MP2
- `10010`, `10011`: Program/Preview

Topologia do ATEM Production Studio 4K:

- 1 M/E, 1 upstream keyer, 2 downstream keyers, 1 AUX
- audio mixer classico com 8 entradas fisicas + fontes internas
- 1 multiviewer e 100 slots de macro
- sem Fairlight, sem streaming/recording, sem SuperSource e sem DVE neste modelo

## Q-SYS Control Script

Use `qsys/atem-basic.lua` em um Control Script no Q-SYS Designer 10.2.

Crie estes controles no script ou no design, conforme a interface desejada:

- Text: `IPAddress`, `Status`
- Text opcional: `LocalIPAddress`
- LED/Boolean: `Connected`
- Numeric/Text feedback: `ProgramSource`, `PreviewSource`
- Buttons: `Connect`, `Preview1`..`Preview8`, `Program1`..`Program8`, `Cut`, `Auto`
- Text labels: `Input1Label`..`Input8Label`

Use `LocalIPAddress` apenas se o Core tiver mais de uma interface/rede e o socket precisar ficar preso ao IP local correto do Core. Se nao criar esse pino, o script tenta abrir o UDP sem bind explicito.

O script fala diretamente com o ATEM via UDP `9910`; o PC nao precisa ficar ligado depois que o Core estiver validado.

## Testes

```powershell
npm test
```

O teste automatizado cobre os bytes dos comandos ATEM usados no script Q-SYS (`CPgI`, `CPvI`, `DCut`, `DAut` e comandos expandidos) e a validacao basica de argumentos do CLI.
