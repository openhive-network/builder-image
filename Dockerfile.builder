# docker build --target=haf-builder -t ${REGISTRY}hive-builder:ubuntu22.04-11 -f Dockerfile.builder .

ARG CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/
ARG CI_IMAGE_TAG=:ubuntu24.04-6

FROM ${CI_REGISTRY_IMAGE}ci-base-image$CI_IMAGE_TAG AS haf-builder

ARG DEFAULT_USER_UID=1000
ARG DEFAULT_USER_GID=1000
ARG DEFAULT_USER=haf_admin
ARG DOCKER_GROUP=123

ENV DEFAULT_USER=${DEFAULT_USER}
ENV DEFAULT_USER_UID=${DEFAULT_USER_UID}
ENV DEFAULT_USER_GID=${DEFAULT_USER_GID}
ENV DOCKER_GROUP=${DOCKER_GROUP}
ENV DISPLAY=host.docker.internal:0.0
ENV DEBIAN_FRONTEND=noninteractive

ENV ANTHROPIC_BASE_URL="http://claude.ccflare"
ENV CLAUDE_CODE_OAUTH_TOKEN=haf-builder

USER root

RUN --mount=target=/var/lib/apt/lists,type=cache,sharing=locked \
    --mount=target=/var/cache/apt,type=cache,sharing=locked \
    (useradd -o -u ${DEFAULT_USER_UID} -U ${DEFAULT_USER} || true) \
  && (groupmod -o -g ${DEFAULT_USER_GID} ${DEFAULT_USER} || true) \
  && (addgroup --gid ${DOCKER_GROUP} docker || true) \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DOCKER_GROUP} ${DEFAULT_USER} \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DEFAULT_USER_GID} ${DEFAULT_USER} \
  && echo DISPLAY=${DISPLAY} >> /etc/environment \
  && echo DEFAULT_USER=${DEFAULT_USER} >> /etc/environment \
  && apt update && apt upgrade -y \
  && apt install -y --no-install-recommends apt-transport-https ca-certificates gnupg-agent software-properties-common \
  && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/trusted.gpg.d/docker-archive-keyring.gpg \
  && add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/ubuntu $(. /etc/os-release; echo "$UBUNTU_CODENAME") stable" \
  && apt update \
  && apt -y install pkexec docker-ce docker-ce-cli docker-compose-plugin jq rsync gdb bash-completion \
  && usermod -aG docker ${DEFAULT_USER} \
  && newgrp docker \
  && mv /usr/bin/pkexec /usr/bin/pkexec.old \
  && ln -s /usr/bin/sudo /usr/bin/pkexec \
  && rm -f /etc/service/sshd/down \
  && rm -rf /var/lib/apt/lists/* \
  && /etc/my_init.d/00_regen_ssh_host_keys.sh \
  && mkdir -vp /home/${DEFAULT_USER}/.ssh && chown ${DEFAULT_USER}:users /home/${DEFAULT_USER}/.ssh && chmod 755 /home/${DEFAULT_USER}/.ssh \
  && mkdir -vp /home/hived/.ssh && chown hived:users /home/hived/.ssh && chmod 755 /home/hived/.ssh

COPY sshd_config /etc/ssh/sshd_config

USER ${DEFAULT_USER}

COPY docker_entrypoint.sh /home/${DEFAULT_USER}
ADD --chown=${DEFAULT_USER} --chmod=644 .bash_aliases /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 .gitconfig /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 authorized_keys /home/${DEFAULT_USER}/.ssh/authorized_keys
ADD --chown=hived --chmod=644 authorized_keys /home/hived/.ssh/authorized_keys

RUN curl -fsSL https://claude.ai/install.sh | bash \
  && echo '{"hasCompletedOnboarding": true}' > /home/${DEFAULT_USER}/.claude.json

VOLUME /workspace

EXPOSE 22

STOPSIGNAL SIGINT

ENTRYPOINT [ "./docker_entrypoint.sh" ]

FROM ${CI_REGISTRY_IMAGE}haf-builder$CI_IMAGE_TAG AS desktop-haf-builder

USER root

RUN --mount=target=/var/lib/apt/lists,type=cache,sharing=locked \
    --mount=target=/var/cache/apt,type=cache,sharing=locked \
    DEBIAN_FRONTEND=noniteractive apt update && \
  curl -fSsL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor | sudo tee /usr/share/keyrings/google-chrome.gpg > /dev/null \
  && echo deb [arch=amd64 signed-by=/usr/share/keyrings/google-chrome.gpg] http://dl.google.com/linux/chrome/deb/ stable main | tee /etc/apt/sources.list.d/google-chrome.list \
  && apt update && apt upgrade -y \
  && apt install -y google-chrome-stable \
  && apt install -y fontconfig xserver-xorg && \
  cd "/home/${DEFAULT_USER}" && wget https://download.jetbrains.com/python/pycharm-community-2024.3.5.tar.gz && tar xf pycharm-community-2024.3.5.tar.gz && rm pycharm-community-2024.3.5.tar.gz && \
  cd "/home/${DEFAULT_USER}" && curl -o code_x64.deb -L https://go.microsoft.com/fwlink/?LinkID=760868 && DEBIAN_FRONTEND=noniteractive apt install -y ./code_x64.deb && \
  cd "/home/${DEFAULT_USER}" && curl -o klogg_x64.deb -L https://github.com/variar/klogg/releases/download/v22.06/klogg-22.06.0.1289-Linux-amd64-jammy.deb && DEBIAN_FRONTEND=noniteractive apt install -y ./klogg_x64.deb

USER ${DEFAULT_USER}

ENV ANTHROPIC_BASE_URL="http://claude.ccflare"
ENV CLAUDE_CODE_OAUTH_TOKEN=haf-builder

