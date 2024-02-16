# docker build --target=haf-builder -t ${REGISTRY}hive-builder:ubuntu22.04-7 -f Dockerfile.builder .

ARG CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/
ARG CI_IMAGE_TAG=:ubuntu22.04-7

FROM ${CI_REGISTRY_IMAGE}ci-base-image$CI_IMAGE_TAG AS haf-builder

ARG DEFAULT_USER_UID=1000
ARG DEFAULT_USER_GID=1000
ARG DEFAULT_USER=haf_admin
ARG DOCKER_GROUP=123
ARG DEFAULT_PASSWORD=haf_admin_ubuntu

ENV DEFAULT_USER=${DEFAULT_USER}
ENV DEFAULT_USER_UID=${DEFAULT_USER_UID}
ENV DEFAULT_USER_GID=${DEFAULT_USER_GID}
ENV DOCKER_GROUP=${DOCKER_GROUP}
ENV DEFAULT_PASSWORD=${DEFAULT_PASSWORD}

ENV DISPLAY=host.docker.internal:0.0
ENV DEBIAN_FRONTEND=noniteractive

USER root

RUN (useradd -o -u ${DEFAULT_USER_UID} -U ${DEFAULT_USER} || true) \
  && (groupmod -o -g ${DEFAULT_USER_GID} ${DEFAULT_USER} || true) \
  && echo "${DEFAULT_USER}:${DEFAULT_PASSWORD}" | chpasswd \
  && (addgroup --gid ${DOCKER_GROUP} docker || true) \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DOCKER_GROUP} ${DEFAULT_USER} \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DEFAULT_USER_GID} ${DEFAULT_USER} \
  && echo DISPLAY=${DISPLAY} >> /etc/environment \
  && echo DEFAULT_USER=${DEFAULT_USER} >> /etc/environment \
  && install -d -m 0755 /etc/apt/keyrings \
  && wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null \
  && gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc | awk '/pub/{getline; gsub(/^ +| +$/,""); print "\n"$0"\n"}' \
  && echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" | tee -a /etc/apt/sources.list.d/mozilla.list > /dev/null \
  && echo -e "Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000" | tee /etc/apt/preferences.d/mozilla \
  && apt update \
  && apt install -y --no-install-recommends apt-transport-https ca-certificates gnupg-agent software-properties-common \
  && apt install -y fontconfig mate-desktop-environment-extras locales sudo xinit novnc tigervnc-standalone-server \
  tigervnc-tools firefox vim htop mc jq \
  && mkdir -p /home/$DEFAULT_USER/.vnc \
  && echo $DEFAULT_PASSWORD | vncpasswd -f > /home/$DEFAULT_USER/.vnc/passwd \
  && chmod 0600 /home/$DEFAULT_USER/.vnc/passwd \
  && chown ${DEFAULT_USER}:${DEFAULT_USER} /home/${DEFAULT_USER}/.vnc/passwd \
  && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/trusted.gpg.d/docker-archive-keyring.gpg \
  && add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/ubuntu $(. /etc/os-release; echo "$UBUNTU_CODENAME") stable" \
  && apt update \
  && apt -y install docker-ce docker-ce-cli docker-compose-plugin jq rsync gdb bash-completion \
  && usermod -aG docker ${DEFAULT_USER} \
  && newgrp docker \
  && mv /usr/bin/pkexec /usr/bin/pkexec.old \
  && ln -s /usr/bin/sudo /usr/bin/pkexec \
  && ln -s /usr/share/novnc/vnc.html /usr/share/novnc/index.html \
  && rm -f /etc/service/sshd/down \
  && rm -rf /var/lib/apt/lists/* \
  && /etc/my_init.d/00_regen_ssh_host_keys.sh

COPY sshd_config /etc/ssh/sshd_config

USER ${DEFAULT_USER}

RUN cd /home/${DEFAULT_USER} \
  && wget -O code_x64.deb 'https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64' \
  && sudo apt-get install -y ./code_x64.deb \
  && rm code_x64.deb \
  && mkdir pycharm \
  && wget -qO- 'https://download.jetbrains.com/python/pycharm-community-2023.3.3.tar.gz' | tar -xz -C pycharm --strip-components=1 \
  && sudo rm -rf /var/lib/apt/lists/*

ADD configs/Desktop.tar.gz .
ADD configs/.config.tar.gz .
COPY docker_entrypoint.sh /home/${DEFAULT_USER}
COPY configs/index.theme /home/${DEFAULT_USER}/.themes/theme/index.theme

ADD --chown=${DEFAULT_USER} --chmod=644 .bash_aliases /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 .gitconfig /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 authorized_keys /home/${DEFAULT_USER}/.ssh/authorized_keys
ADD --chown=hived --chmod=644 authorized_keys /home/hived/.ssh/authorized_keys

VOLUME /workspace

EXPOSE 22 6080

STOPSIGNAL SIGINT

ENTRYPOINT [ "./docker_entrypoint.sh" ]