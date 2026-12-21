# Rocksmith 2014 no Linux com Behringer UMC22 (wineasio + RS_ASIO) — a fórmula que funcionou

Estado final: **funcionando** (confirmado em jogo). Guitarra na entrada 2 (INST) da UMC22, sem Real Tone Cable.

## 1. Ambiente

| Item | Valor |
|---|---|
| SO | Ubuntu 22.04, kernel 6.8 |
| Áudio do sistema | PipeWire **0.3.48** (servidor, não foi alterado) |
| Jogo | Rocksmith 2014 Remastered, Steam AppID 221680 |
| Proton | 10.0 (10.0-4b, Wine 10.0), roda no container Steam Linux Runtime "sniper" |
| Interface | Behringer UMC22 = chip TI PCM2902 (`08bb:2902`, "USB Audio CODEC") |
| Guitarra | entrada 2 (INST) = canal **direito** → `Channel=1` no RS_ASIO |
| ASIO | RS_ASIO 0.7.5 + wineasio 1.3.0 **patchado** + PipeWire-JACK cliente **0.3.65 de 32 bits (privado)** |
| `guitarra.sh` | mantido desligado e intocado |

Cadeia: `Rocksmith → RS_ASIO (avrt.dll) → wineasio (ASIO→JACK) → libjack do PipeWire 0.3.65 → servidor PipeWire 0.3.48 → UMC22`.

## 2. Resposta à pergunta original: o PipeWire 0.3.48 basta?

**Não, para o cliente JACK.** O pipewire-jack só usa `jack_set_thread_creator` (necessário ao wineasio no Wine) a partir da 0.3.50. Solução sem tocar no sistema: compilar **só as bibliotecas cliente de 32 bits da 0.3.65** num container e usá-las via `LD_PRELOAD`. O servidor continua 0.3.48 e funcionou.

## 3. Pacotes/arquivos instalados

- No sistema (apt, feitos pelo usuário durante o diagnóstico): `libpipewire-0.3-modules:i386`, `pipewire-audio-client-libraries:i386`. **A opção de inicialização final não usa esses pacotes; não foi testado sem eles** (provavelmente dispensáveis).
- Privado: `~/.local/share/pwjack32/` (5,5 MB).
- Proton: 4 arquivos do wineasio em `~/.steam/steam/steamapps/common/Proton 10.0/files/lib/wine/`.
- Prefixo `compatdata/221680/pfx`: registro COM do wineasio + 2 symlinks.
- Jogo: `RS_ASIO.dll` (proxy), `RS_ASIO_real.dll`, `avrt.dll`, `RS_ASIO.ini`.

## 4. Refazer do zero

Tudo está em `formula/`. Atalho (não usa sudo, o jogo deve estar fechado):

```bash
./formula/reinstalar.sh
```

Ele faz os passos 4.1–4.4 abaixo. Depois cole a opção de inicialização (4.5).

### 4.1 wineasio patchado → Proton
Copiar `formula/bin/wineasio{32,64}.dll` para `lib/wine/{i386,x86_64}-windows/` e `wineasio{32,64}.dll.so` para `lib/wine/{i386,x86_64}-unix/`. **Manter os nomes `.dll.so`** (renomear para `.so` quebra).

### 4.2 Registrar no prefixo
Com o próprio wine do Proton (`WINEPREFIX=.../compatdata/221680/pfx`):
`wine regsvr32 .../i386-unix/wineasio32.dll.so` e `wine64 regsvr32 .../x86_64-unix/wineasio64.dll.so`.
(Wine > 10.1 de distro não compila/registra o wineasio; o Wine 10.0 do Proton serve.)

### 4.3 Symlinks da DLL "falsa" no prefixo
```
pfx/drive_c/windows/syswow64/wineasio32.dll -> .../i386-windows/wineasio32.dll
pfx/drive_c/windows/system32/wineasio64.dll -> .../x86_64-windows/wineasio64.dll
```
Sem isso: erro `c0000135` / "fake dll … not a builtin".

### 4.4 RS_ASIO com proxy
RS_ASIO 0.7.5: `avrt.dll` + `RS_ASIO.dll` na pasta do jogo. Renomear o original para `RS_ASIO_real.dll` e colocar `formula/bin/RS_ASIO.proxy.dll` como `RS_ASIO.dll`. O proxy (`formula/rs_asio_proxy/proxy.c`) carrega `wineasio32.dll` e depois `RS_ASIO_real.dll`, e re-exporta `Patched_CoCreateInstance`. Motivo: o RS_ASIO faz LoadLibrary/FreeLibrary do driver e o Wine 10 não consegue recarregar um builtin ELF depois do FreeLibrary (`Failed to GetProcAddress for DllGetClassObject`/c0000005); o proxy "prende" o wineasio na memória.

`RS_ASIO.ini` (valores-chave; cópia completa em `formula/RS_ASIO.ini`):
```ini
[Config]
EnableWasapiOutputs=0
EnableWasapiInputs=0
EnableAsio=1
[Asio]
BufferSizeMode=driver
[Asio.Output]
Driver=wineasio-rsasio
BaseChannel=0
[Asio.Input.0]
Driver=wineasio-rsasio
Channel=1          ; guitarra na entrada 2 = canal direito
[Asio.Input.1]
Driver=
[Asio.Input.Mic]
Driver=
```
`Rocksmith.ini`: `ExclusiveMode=1`, `LatencyBuffer=4`, `Win32UltraLowLatencyMode=1`.

### 4.5 Opção de inicialização do Steam (uma linha)
```
LD_PRELOAD=$HOME/.local/share/pwjack32/lib/libpipewire-0.3.so.0:$HOME/.local/share/pwjack32/lib/pipewire-0.3/jack/libjack.so SPA_PLUGIN_DIR=$HOME/.local/share/pwjack32/lib/spa-0.2 PIPEWIRE_MODULE_DIR=$HOME/.local/share/pwjack32/lib/pipewire-0.3 PIPEWIRE_CONFIG_DIR=$HOME/.local/share/pwjack32/share/pipewire PIPEWIRE_LATENCY=256/48000 %command%
```
Além disso: UMC22 ("USB Audio CODEC") como entrada padrão no sistema; `guitarra.sh` desligado.

### 4.6 Recompilar do zero (se perder os binários)
- wineasio: `formula/wineasio/Dockerfile` (debian:trixie) + `asio-patch.diff` aplicado sobre wineasio v1.3.0 (commit `b5e6681`); extrair `build32/wineasio32.dll{,.so}` e `build64/wineasio64.dll{,.so}`.
- PipeWire 32 bits: `formula/pipewire_jack32/{Dockerfile,build.sh}` (ubuntu:22.04, meson cross `-m32`, só pipewire-jack, prefix `/opt/pwjack`; glibc ≤ 2.34 por causa do 2.35 do host).
- Proxy: `i686-w64-mingw32-gcc -O1 -shared proxy.c proxy.def -o RS_ASIO.dll -static-libgcc`.

## 5. Por que cada passo não-óbvio existe

| Passo | Motivo |
|---|---|
| Libs PipeWire 0.3.65 privadas | 0.3.48 não tem `jack_set_thread_creator` na thread RT |
| `LD_PRELOAD` de libpipewire **e** libjack + `SPA_PLUGIN_DIR`/`PIPEWIRE_MODULE_DIR` | O container sniper traz libpipewire 1.4; libjack 0.3.48 do host + libpipewire 1.4 = crash |
| Patch (a): `set_thread_creator` antes de `client_open` | Senão a thread RT do JACK nasce como thread nativa sem TEB do Wine |
| Patch (b–d): notificações adiadas | Callbacks de buffer/latência/sample rate chamavam código PE a partir de thread não-Wine (TEB NULL → crash em `ntdll.so`); agora só marcam flag e são entregues dentro do `process` |
| Proxy RS_ASIO | Ver 4.4 |
| Symlinks no prefixo | Ver 4.3 |
| `Channel=1` | UMC22 entrada 2 chega como canal direito |

## 6. Verificação
- `RS_ASIO-log.txt` na pasta do jogo deve mostrar o driver `wineasio-rsasio` carregado e `Starting ASIO stream` sem crash depois.
- Em jogo: sem aviso "Audio Exclusivity" nem "cabo desconectado"; o som da guitarra entra.
- Teste isolado usado no desenvolvimento: host ASIO mingw (16 in/16 out) ≈ 751/752 `bufferSwitch` em 4 s.

## 7. Sintomas → causa

| Sintoma | Causa / correção |
|---|---|
| "No audio output device is detected" / cabo desconectado, LED SIG pisca | RS_ASIO não carregou o driver; checar o log, symlinks, registro |
| Aviso "Audio Exclusivity" | RS_ASIO não iniciou (proxy não carrega `RS_ASIO_real.dll` ou arquivos ausentes) |
| `c0000135` / fake dll not a builtin | faltam symlinks no prefixo (4.3) |
| `Failed to GetProcAddress for DllGetClassObject` | falta o proxy (4.4) |
| Fecha sozinho depois de `Starting ASIO stream` | wineasio sem patch e/ou libs PipeWire < 0.3.50 |
| Crash com libjack do host dentro do container | faltou preload de libpipewire + `SPA_PLUGIN_DIR` etc. |
| Travado na primeira tela | matar com `pkill -f Rocksmith2014`; revisar ini e log |

## 8. Becos sem saída (o que foi tentado e NÃO funciona)

Registro do que falhou durante o desenvolvimento, para não repetir.

| Tentativa | Resultado | Lição |
|---|---|---|
| Achar que a UMC22 não estava conectada por não aparecer ID `1397:xxxx` no `lsusb` | Falsa pista | A UMC22 aparece como **Texas Instruments PCM2902 (`08bb:2902`, "USB Audio CODEC")**. É ela mesma. |
| Instalar só `libpipewire-0.3-modules:i386` | `libjack` de 32 bits não aparecia | O libjack de 32 bits vem de **`pipewire-audio-client-libraries:i386`**. (E, no fim, as libs privadas 0.3.65 o substituem.) |
| `Driver=WineASIO` no `RS_ASIO.ini` | RS_ASIO carrega a DLL uma 2ª vez via registro → `Failed to GetProcAddress for DllGetClassObject` / c0000005 | Usar **`Driver=wineasio-rsasio`** (nome lido direto da DLL). |
| Renomear `wineasio32.dll.so` para `.so` | Wine não carrega | Manter os nomes `.dll.so`. |
| Deixar o RS_ASIO descarregar/recarregar o wineasio | Wine 10 não recarrega um builtin ELF após `FreeLibrary` (mapeamento vira memória vazia) | Proxy que fixa o wineasio na memória (4.4). |
| 1ª versão do proxy: só reexportar `Patched_CoCreateInstance` | O Wine só carrega o `RS_ASIO_real.dll` sob demanda; o init do RS_ASIO (que aplica os patches) nunca rodou → aviso "Audio Exclusivity" | O proxy deve fazer **`LoadLibrary` de `wineasio32.dll` e de `RS_ASIO_real.dll` ansiosamente**, na carga. |
| `libjack` 0.3.48 do host dentro do container sniper | Segfault (mistura com libpipewire 1.4 do container) | `LD_PRELOAD` de libpipewire **e** libjack + `SPA_PLUGIN_DIR`/`PIPEWIRE_MODULE_DIR` (4.5). |
| wineasio 1.3.0 sem patch | Fecha após `Starting ASIO stream` (callbacks PE em thread não-Wine, TEB NULL) | Patch em `formula/wineasio/asio-patch.diff`. |

Diagnóstico que funcionou: copiar o prefixo para fora do Steam e testar com um host ASIO mingw (`CoCreateInstance` + `createBuffers` + `start`, métodos ASIO são `thiscall`, usar `__fastcall` no teste), `gdb` para achar o ponteiro nulo no `ntdll.so`, e ler `RS_ASIO-log.txt` (checar a data: log antigo não prova nada).

Jogo travado na primeira tela: `kill -TERM $(pgrep -f 'Z:.*Rocksmith2014.exe')` (use `-KILL` se não sair); não mexe no Steam.

## 9. Fragilidade / manutenção
- **Atualizar o Proton** (ou verificar integridade) pode sobrescrever o wineasio → rode `formula/reinstalar.sh`.
- Se o Steam trocar a pasta "Proton 10.0", ajuste `PROTON=` ao rodar o script.
- Os patches do wineasio e o proxy são **meus**, não do upstream nem do guia nizo.
- Cliente 0.3.65 com servidor 0.3.48 funciona aqui, mas não é combinação garantida oficialmente.
- Atualizar o PipeWire do sistema para ≥ 0.3.50 permitiria, em tese, dispensar as libs privadas (não testado).

## 10. Rollback
Em `backup/`: `compatdata-221680-antes-wineasio/` (prefixo original), `RS_ASIO.dll.original`, `RS_ASIO.ini.WineASIO`, `wineasio-v1/`, `wineasio-v2/`. Para voltar ao estado anterior: remover a opção de inicialização, restaurar `RS_ASIO.dll.original` como `RS_ASIO.dll` e apagar `RS_ASIO_real.dll`.

## 11. Mapa de `formula/`
```
formula/
├── reinstalar.sh              reinstala tudo (sem sudo)
├── RS_ASIO.ini
├── bin/                       wineasio32/64 (.dll e .dll.so), RS_ASIO.proxy.dll, pwjack32-0.3.65-i386.tar.gz
├── wineasio/                  Dockerfile + asio-patch.diff
├── rs_asio_proxy/             proxy.c, proxy.def
└── pipewire_jack32/           Dockerfile, build.sh
```
