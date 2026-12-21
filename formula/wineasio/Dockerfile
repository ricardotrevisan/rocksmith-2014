FROM debian:trixie
ENV DEBIAN_FRONTEND=noninteractive
RUN dpkg --add-architecture i386 && apt-get update -qq && \
    apt-get install -y --no-install-recommends gcc-multilib g++-multilib make \
      libjack-jackd2-dev libjack-jackd2-dev:i386 \
      libwine-dev libwine-dev:i386 wine64-tools && apt-get clean
COPY src /wineasio
WORKDIR /wineasio
ENV CFLAGS="-I/usr/include/wine/wine/windows -I/usr/include/wine"
ENV PATH="/usr/lib/wine:${PATH}"
RUN make 32 && make 64 && ls -la build32 build64
