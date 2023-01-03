# docker build --target=hive-builder -t ${REGISTRY}hive-builder:ubuntu20.04-4  -f Dockerfile.builder .

ARG CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/hive/
ARG CI_IMAGE_TAG=:ubuntu20.04-5

FROM ${CI_REGISTRY_IMAGE}ci-base-image$CI_IMAGE_TAG AS hive-builder

ARG DEFAULT_USER_UID=1000
ARG DEFAULT_USER_GID=1000

ARG DEFAULT_USER=hived

ENV DEFAULT_USER=${DEFAULT_USER}
ENV DEFAULT_USER_UID=${DEFAULT_USER_UID}
ENV DEFAULT_USER_GID=${DEFAULT_USER_GID}

USER root

RUN (useradd -o -u ${DEFAULT_USER_UID} -U ${DEFAULT_USER} || true) && (groupmod -o -g ${DEFAULT_USER_GID} ${DEFAULT_USER} || true) && usermod -o -u ${DEFAULT_USER_UID} -g ${DEFAULT_USER_GID} ${DEFAULT_USER}

USER ${DEFAULT_USER}

ADD --chown=${DEFAULT_USER} --chmod=644 authorized_keys /home/${DEFAULT_USER}/.ssh/authorized_keys
ADD --chown=hived --chmod=644 authorized_keys /home/hived/.ssh/authorized_keys
ADD sshd_config .

RUN sudo apt update && \
    sudo apt install -y rsync gdb bash-completion &&\
    sudo -n rm -f /etc/service/sshd/down

# Regenerate SSH host keys. baseimage-docker does not contain any, so you
# have to do that yourself. You may also comment out this instruction; the
# init system will auto-generate one during boot.
RUN sudo -n /etc/my_init.d/00_regen_ssh_host_keys.sh

RUN sudo -n cp sshd_config /etc/ssh/sshd_config

VOLUME /workspace

EXPOSE 22

STOPSIGNAL SIGINT 

CMD [ "/usr/bin/sudo", "-n", "/usr/sbin/sshd", "-D", "-e" ]

