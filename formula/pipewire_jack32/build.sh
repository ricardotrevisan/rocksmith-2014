#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
cat > /cross.ini <<'X'
[binaries]
c = ['gcc', '-m32']
cpp = ['g++', '-m32']
ar = 'ar'
strip = 'strip'
pkgconfig = 'pkg-config'
[properties]
pkg_config_libdir = ['/usr/lib/i386-linux-gnu/pkgconfig', '/usr/share/pkgconfig']
[host_machine]
system = 'linux'
cpu_family = 'x86'
cpu = 'i686'
endian = 'little'
X
cd /src
meson setup /build --cross-file /cross.ini --prefix=/opt/pwjack --libdir=lib -Dbuildtype=release \
 -Dsession-managers=[] -Dpipewire-alsa=disabled -Dpipewire-jack=enabled -Dpipewire-v4l2=disabled \
 -Dgstreamer=disabled -Dgstreamer-device-provider=disabled -Dsystemd=disabled -Dalsa=disabled -Dbluez5=disabled \
 -Dv4l2=disabled -Dlibcamera=disabled -Dvulkan=disabled -Dpw-cat=disabled -Dudev=disabled -Dsdl2=disabled \
 -Dsndfile=disabled -Dlibpulse=disabled -Davahi=disabled -Decho-cancel-webrtc=disabled -Dlibusb=disabled \
 -Draop=disabled -Dlv2=disabled -Dx11=disabled -Dx11-xfixes=disabled -Dlibcanberra=disabled -Davb=disabled \
 -Dflatpak=disabled -Dreadline=disabled -Dgsettings=disabled -Dffmpeg=disabled -Djack=disabled -Dman=disabled \
 -Ddocs=disabled -Dexamples=disabled -Dtests=disabled -Dvideotestsrc=disabled -Dvolume=disabled \
 -Dbluez5-codec-aptx=disabled -Dbluez5-codec-ldac=disabled -Dbluez5-codec-aac=disabled -Dcompress-offload=disabled 2>&1 | tail -35
ninja -C /build 2>&1 | tail -8
DESTDIR=/out ninja -C /build install >/dev/null
find /out -name 'libjack*' -o -name 'libpipewire-0.3*' | head
