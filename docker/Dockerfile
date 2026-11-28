# The official Oniro App Builder Dockerfile uses Node 20, JDK and its CLI on Linux.
# Debian Bookworm supplies Java 17 together with QEMU and libatomic for hdc.
FROM node:20-bookworm-slim@sha256:2cf067cfed83d5ea958367df9f966191a942351a2df77d6f0193e162b5febfc0

ARG ONIRO_APP_VERSION=0.23.0
ENV DEBIAN_FRONTEND=noninteractive \
    ONIRO_SDK_ROOT_DIR=/oniro/sdk \
    ONIRO_CMD_TOOLS_PATH=/oniro/cmd-tools \
    ONIRO_EMULATOR_DIR=/oniro/emulator

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl git ipxe-qemu libatomic1 openjdk-17-jre-headless \
        procps qemu-system-x86 qemu-utils rsync unzip \
    && rm -rf /var/lib/apt/lists/* \
    && npm install --global "@oniroproject/oniro-app@${ONIRO_APP_VERSION}" \
    && npm cache clean --force \
    && mkdir -p /oniro /workspace /state \
    && chown node:node /oniro /workspace /state

USER node
WORKDIR /workspace
CMD ["sleep", "infinity"]
