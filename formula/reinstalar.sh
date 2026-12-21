#!/bin/bash
# Reinstala o wineasio (patchado) no Proton 10.0 e no prefixo do Rocksmith (AppID 221680).
# Use depois de uma atualizacao do Proton, ou se o Steam "verificar integridade" apagar algo.
# Nao usa sudo. Nao mexe no PipeWire do sistema.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
STEAM="${STEAM:-$HOME/.steam/steam}"
PROTON="${PROTON:-$STEAM/steamapps/common/Proton 10.0/files}"
PFX="${PFX:-$STEAM/steamapps/compatdata/221680/pfx}"
JOGO="${JOGO:-$STEAM/steamapps/common/Rocksmith2014}"

[ -d "$PROTON" ] || { echo "Proton nao encontrado: $PROTON"; exit 1; }
[ -d "$PFX" ]    || { echo "Prefixo nao encontrado: $PFX"; exit 1; }
if pgrep -x "Rocksmith2014.e" >/dev/null 2>&1; then echo "Feche o Rocksmith antes."; exit 1; fi

echo "1) wineasio patchado -> Proton (nomes .dll.so devem ser mantidos)"
cp -v "$AQUI/bin/wineasio32.dll.so" "$PROTON/lib/wine/i386-unix/wineasio32.dll.so"
cp -v "$AQUI/bin/wineasio32.dll"    "$PROTON/lib/wine/i386-windows/wineasio32.dll"
cp -v "$AQUI/bin/wineasio64.dll.so" "$PROTON/lib/wine/x86_64-unix/wineasio64.dll.so"
cp -v "$AQUI/bin/wineasio64.dll"    "$PROTON/lib/wine/x86_64-windows/wineasio64.dll"

echo "2) registrar no prefixo (usa o wine do proprio Proton)"
export WINEPREFIX="$PFX" WINEDEBUG=-all
"$PROTON/bin/wine"   regsvr32 "$PROTON/lib/wine/i386-unix/wineasio32.dll.so"
"$PROTON/bin/wine64" regsvr32 "$PROTON/lib/wine/x86_64-unix/wineasio64.dll.so"

echo "3) links da DLL falsa dentro do prefixo (sem eles o Wine diz 'fake dll, not a builtin')"
ln -sfv "$PROTON/lib/wine/i386-windows/wineasio32.dll"   "$PFX/drive_c/windows/syswow64/wineasio32.dll"
ln -sfv "$PROTON/lib/wine/x86_64-windows/wineasio64.dll" "$PFX/drive_c/windows/system32/wineasio64.dll"

echo "4) RS_ASIO: proxy + original renomeado (so se ainda nao estiver assim)"
if [ -f "$JOGO/RS_ASIO.dll" ] && [ ! -f "$JOGO/RS_ASIO_real.dll" ]; then
  mv -v "$JOGO/RS_ASIO.dll" "$JOGO/RS_ASIO_real.dll"
fi
cp -v "$AQUI/bin/RS_ASIO.proxy.dll" "$JOGO/RS_ASIO.dll"
[ -f "$JOGO/avrt.dll" ] || echo "AVISO: falta avrt.dll do RS_ASIO em $JOGO (baixe a release 0.7.5)"
[ -f "$JOGO/RS_ASIO.ini" ] || cp -v "$AQUI/RS_ASIO.ini" "$JOGO/RS_ASIO.ini"

echo "5) bibliotecas cliente PipeWire 0.3.65 de 32 bits (privadas)"
if [ ! -f "$HOME/.local/share/pwjack32/lib/pipewire-0.3/jack/libjack.so" ]; then
  tar xzf "$AQUI/bin/pwjack32-0.3.65-i386.tar.gz" -C "$HOME/.local/share"
  echo "extraido em ~/.local/share/pwjack32"
else
  echo "ja existe em ~/.local/share/pwjack32"
fi
echo "Pronto. Confira a opcao de inicializacao do Steam (veja GUIA-ROCKSMITH-UMC22.md)."
