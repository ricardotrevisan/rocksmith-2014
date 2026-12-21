FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN dpkg --add-architecture i386 && apt-get update -qq && \
    apt-get install -y --no-install-recommends meson ninja-build gcc g++ gcc-multilib g++-multilib pkg-config python3 libdbus-1-dev:i386 libc6-dev-i386 ca-certificates 2>&1 | tail -3
