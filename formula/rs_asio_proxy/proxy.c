#include <windows.h>
/* Proxy de RS_ASIO.dll: mantem wineasio32.dll carregado (pin).
   O Wine 10 nao consegue recarregar um modulo ELF builtin depois de FreeLibrary,
   e o RS_ASIO carrega, descarrega e recarrega o wineasio. */
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID r){
  if(reason==DLL_PROCESS_ATTACH){ DisableThreadLibraryCalls(h); LoadLibraryA("wineasio32.dll");
    /* o avrt.dll so faz LoadLibrary("RS_ASIO.dll") e conta com o DllMain do RS_ASIO real (patches);
       forwarders so carregam o alvo quando alguem pede a funcao, entao carregamos explicitamente. */
    LoadLibraryA("RS_ASIO_real.dll"); }
  return TRUE;}
