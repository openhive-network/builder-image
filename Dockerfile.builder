# Build: ./build_image.sh [--dotfiles]
# Run:   ./run_image.sh

ARG BASE_IMAGE_REGISTRY=registry.gitlab.syncad.com/hive/haf/
ARG BASE_IMAGE_NAME=ci-base-image
ARG BASE_IMAGE_TAG=ubuntu24.04-11

FROM ${BASE_IMAGE_REGISTRY}${BASE_IMAGE_NAME}:${BASE_IMAGE_TAG} AS mzebrak-base

ARG DEFAULT_USER_UID=1000
ARG DEFAULT_USER_GID=1000
ARG DEFAULT_USER=dmzebrak
ARG DOCKER_GROUP=123

ENV DEFAULT_USER=${DEFAULT_USER}
ENV USER=${DEFAULT_USER}
ENV DEFAULT_USER_UID=${DEFAULT_USER_UID}
ENV DEFAULT_USER_GID=${DEFAULT_USER_GID}
ENV DOCKER_GROUP=${DOCKER_GROUP}
ENV DISPLAY=host.docker.internal:0.0
ENV DEBIAN_FRONTEND=noniteractive

USER root

RUN --mount=target=/var/lib/apt/lists,type=cache,sharing=locked \
    --mount=target=/var/cache/apt,type=cache,sharing=locked \
    (useradd -m -s /bin/bash -c "Developer account" -o -u ${DEFAULT_USER_UID} -U ${DEFAULT_USER} || true) \
  && mkdir -p /home/${DEFAULT_USER}/.ssh \
  && chown -R ${DEFAULT_USER_UID}:${DEFAULT_USER_GID} /home/${DEFAULT_USER} \
  && (groupmod -o -g ${DEFAULT_USER_GID} ${DEFAULT_USER} || true) \
  && (addgroup --gid ${DOCKER_GROUP} docker || true) \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DOCKER_GROUP} ${DEFAULT_USER} \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DEFAULT_USER_GID} ${DEFAULT_USER} \
  && echo DISPLAY=${DISPLAY} >> /etc/environment \
  && echo DEFAULT_USER=${DEFAULT_USER} >> /etc/environment \
  && apt update && apt upgrade -y \
  && apt install -y --no-install-recommends apt-transport-https ca-certificates gnupg-agent software-properties-common python-is-python3 \
  && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/trusted.gpg.d/docker-archive-keyring.gpg \
  && add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/ubuntu $(. /etc/os-release; echo "$UBUNTU_CODENAME") stable" \
  && apt update \
  && apt -y install pkexec docker-ce docker-ce-cli docker-compose-plugin jq rsync gdb bash-completion \
  && usermod -aG docker ${DEFAULT_USER} \
  && usermod -aG users ${DEFAULT_USER} \
  && echo "${DEFAULT_USER} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers \
  && newgrp docker \
  && mv /usr/bin/pkexec /usr/bin/pkexec.old \
  && ln -s /usr/bin/sudo /usr/bin/pkexec \
  && rm -f /etc/service/sshd/down \
  && rm -rf /var/lib/apt/lists/* \
  && /etc/my_init.d/00_regen_ssh_host_keys.sh \
  # Make poetry globally available for all users
  && cp -r /home/haf_admin/.local/share/pypoetry /opt/pypoetry \
  && ln -sf /opt/pypoetry/venv/bin/poetry /usr/local/bin/poetry

COPY sshd_config /etc/ssh/sshd_config

USER ${DEFAULT_USER}
WORKDIR /home/${DEFAULT_USER}

COPY docker_entrypoint.sh /home/${DEFAULT_USER}
ADD --chown=${DEFAULT_USER} --chmod=644 authorized_keys /home/${DEFAULT_USER}/.ssh/authorized_keys
ADD --chown=hived --chmod=644 authorized_keys /home/hived/.ssh/authorized_keys

VOLUME /workspace

EXPOSE 22

STOPSIGNAL SIGINT

ENTRYPOINT [ "./docker_entrypoint.sh" ]

# Stage with dotfiles installed
FROM mzebrak-base AS mzebrak-dotfiles

# Clone dotfiles at specific commit
ARG DOTFILES_SHA
RUN git clone https://github.com/mzebrak/dotfiles.git /home/${DEFAULT_USER}/dotfiles \
    && cd /home/${DEFAULT_USER}/dotfiles \
    && git checkout ${DOTFILES_SHA} \
    && make core \
    && make claude-code-statusline \
    # Change p10k OS icon to "docker" text
    && sed -i "s/POWERLEVEL9K_OS_ICON_CONTENT_EXPANSION=.*/POWERLEVEL9K_OS_ICON_CONTENT_EXPANSION='docker'/" /home/${DEFAULT_USER}/dotfiles/zsh/p10k.zsh

