<div align="center">

# 🎸 Rocksmith 2014 no Linux com interface de áudio comum

**Toque no Rocksmith com a sua guitarra ligada numa interface USB (Behringer UMC22) — sem o Real Tone Cable.**

![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04-E95420?logo=ubuntu&logoColor=white)
![Proton](https://img.shields.io/badge/Proton-10.0-1b2838?logo=steam&logoColor=white)
![PipeWire](https://img.shields.io/badge/PipeWire-0.3.48-5e81ac)
![Status](https://img.shields.io/badge/status-funcionando-2ea44f)

</div>

---

## 🤔 O problema

O Rocksmith 2014 foi feito para o **Real Tone Cable** (um cabo USB que a Ubisoft vende). Se você tem uma interface de áudio normal, o jogo reclama que *"o cabo está desconectado"* ou que o dispositivo *"não está configurado para Audio Exclusivity"*, mesmo com a guitarra funcionando no resto do sistema.

A saída conhecida é trocar o áudio do Windows do jogo por **ASIO**. No Linux isso vira uma cadeia de peças que precisam casar entre si, e com o Ubuntu 22.04 (PipeWire 0.3.48) **a receita padrão não funciona**. Este repositório guarda a receita que funcionou, com as correções que faltavam.

## ✅ O que funciona aqui

| | |
|---|---|
| **Sistema** | Ubuntu 22.04, PipeWire 0.3.48 (servidor mantido como está) |
| **Jogo** | Rocksmith 2014 Remastered (Steam, AppID `221680`) |
| **Compatibilidade** | Proton 10.0 (Wine 10.0) |
| **Interface** | Behringer UMC22, guitarra na entrada 2 (INST) |
| **Resultado** | Jogo abre, reconhece a guitarra e toca com baixa latência |

## 🧩 Como as peças se encaixam

```mermaid
flowchart LR
    G([🎸 Guitarra]) --> U[UMC22<br/>entrada 2 / INST]
    U --> PW[PipeWire 0.3.48<br/>servidor do sistema]
    PW --> J[libjack<br/>PipeWire 0.3.65<br/>32 bits, privada]
    J --> W[wineasio<br/>ASIO → JACK<br/>patchado]
    W --> R[RS_ASIO<br/>+ proxy]
    R --> RS([🎮 Rocksmith 2014])
```

Em português claro: o jogo só fala "Windows". O **RS_ASIO** engana o jogo para ele falar ASIO, o **wineasio** traduz ASIO para JACK, e o **PipeWire** entrega o JACK para a sua placa de som.

## 🔧 O que tive que consertar (o "pulo do gato")

A receita da comunidade para na primeira parede. Foram quatro:

| # | Problema | Solução |
|---|---|---|
| 1 | O PipeWire 0.3.48 não tem `jack_set_thread_creator`, que o wineasio precisa | Compilei só as **bibliotecas cliente 0.3.65 de 32 bits** e as uso por `LD_PRELOAD`, sem mexer no sistema |
| 2 | O jogo roda num container que traz outra versão do PipeWire e conflita com a do host | Pré-carregar a `libpipewire` junto com a `libjack` e apontar `SPA_PLUGIN_DIR`/`PIPEWIRE_MODULE_DIR` |
| 3 | O Wine 10 não recarrega o wineasio depois que o RS_ASIO o descarrega | Um **proxy de 5 linhas** no lugar do `RS_ASIO.dll` que mantém o wineasio carregado |
| 4 | O jogo fechava logo após `Starting ASIO stream` | **Patch no wineasio**: a thread de áudio nasce como thread do Wine e as notificações são adiadas |

Os patches e o proxy são deste repositório, não do upstream.

## 🚀 Começando

> Pré-requisito: Steam com Rocksmith 2014 e Proton 10.0 instalados, e o jogo já aberto ao menos uma vez (para criar o prefixo).

```bash
git clone https://github.com/ricardotrevisan/rocksmith-2014.git
cd rocksmith-2014
./formula/reinstalar.sh        # sem sudo; feche o jogo antes
```

Depois cole esta **opção de inicialização** no Steam (Propriedades → Geral):

```text
LD_PRELOAD=$HOME/.local/share/pwjack32/lib/libpipewire-0.3.so.0:$HOME/.local/share/pwjack32/lib/pipewire-0.3/jack/libjack.so SPA_PLUGIN_DIR=$HOME/.local/share/pwjack32/lib/spa-0.2 PIPEWIRE_MODULE_DIR=$HOME/.local/share/pwjack32/lib/pipewire-0.3 PIPEWIRE_CONFIG_DIR=$HOME/.local/share/pwjack32/share/pipewire PIPEWIRE_LATENCY=256/48000 %command%
```

E ajuste o `RS_ASIO.ini` na pasta do jogo (há um modelo em [`formula/RS_ASIO.ini`](formula/RS_ASIO.ini)). O ponto principal:

```ini
[Asio.Input.0]
Driver=wineasio-rsasio
Channel=1        ; entrada 2 = canal direito. Entrada 1 seria Channel=0
```

Por fim, deixe a interface como entrada padrão no sistema (`pavucontrol`). Pronto: abra o jogo. 🤘

## 📚 Documentação completa

O [**GUIA-ROCKSMITH-UMC22.md**](GUIA-ROCKSMITH-UMC22.md) tem o passo a passo manual, o porquê de cada passo, **tabela de sintomas e causas**, como verificar pelo log, rollback e como recompilar tudo.

## 🗂️ O que tem aqui

```text
.
├── GUIA-ROCKSMITH-UMC22.md      guia completo
└── formula/
    ├── reinstalar.sh            reinstala tudo (sem sudo)
    ├── RS_ASIO.ini              configuração modelo
    ├── bin/                     binários prontos (wineasio, proxy, libs PipeWire 32 bits)
    ├── wineasio/                Dockerfile + patch
    ├── rs_asio_proxy/           fonte do proxy
    └── pipewire_jack32/         como compilar as libs PipeWire
```

## ⚠️ Avisos honestos

- **Atualizou o Proton?** Ele pode sobrescrever o wineasio. Rode `./formula/reinstalar.sh` de novo.
- **Cliente 0.3.65 com servidor 0.3.48** funciona aqui, mas não é uma combinação garantida oficialmente.
- Foi testado **só** com o hardware e as versões da tabela acima. Outra interface muda o `Channel` e talvez o nome do dispositivo.
- Os binários são compilados por mim a partir do fonte e do patch deste repositório. Se não confia neles, recompile (instruções no guia).

## 🙏 Créditos e licenças

- [**wineasio**](https://github.com/wineasio/wineasio) (LGPL-2.1), com o patch em `formula/wineasio/asio-patch.diff`
- [**RS_ASIO**](https://github.com/mdias/rs_asio), por mdias
- [**PipeWire**](https://pipewire.org), cujas bibliotecas cliente (MIT) estão em `formula/bin/`
- [**linux-rocksmith**](https://github.com/theNizo/linux_rocksmith), guia da comunidade que serviu de base

Rocksmith é marca da Ubisoft. Este projeto não é afiliado a ela e não inclui nenhum arquivo do jogo.
