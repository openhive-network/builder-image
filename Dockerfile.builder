# docker build --target=haf-builder -t ${REGISTRY}hive-builder:ubuntu22.04-11 -f Dockerfile.builder .

ARG CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/common-ci-configuration/
ARG CI_IMAGE_TAG=:pypa_2_28-pg18-3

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

USER root

# The base image is AlmaLinux 8 (manylinux_2_28), so this stage uses dnf, not apt.
# The pgdg* repos ship with a broken GPG signature in the base image (PostgreSQL 18
# is already installed), so they are disabled for all dnf transactions here.
#
# nsswitch has "shadow: files sss" but sssd is not running, so sshd's unprivileged
# pre-auth process cannot read the mode-000 /etc/shadow and pam_unix account fails
# (PAM_AUTHINFO_UNAVAIL) for every user. pam_localuser (reads /etc/passwd, not
# shadow) is prepended as a "sufficient" account rule so local users pass.
RUN --mount=target=/var/cache/dnf,type=cache,sharing=locked \
    (useradd -o -u ${DEFAULT_USER_UID} -m -d /home/${DEFAULT_USER} -s /bin/bash -U ${DEFAULT_USER} || true) \
  && (groupmod -o -g ${DEFAULT_USER_GID} ${DEFAULT_USER} || true) \
  && (groupadd -o -g ${DOCKER_GROUP} docker || true) \
  && usermod -o -u ${DEFAULT_USER_UID} -g ${DEFAULT_USER_GID} ${DEFAULT_USER} \
  && echo DISPLAY=${DISPLAY} >> /etc/environment \
  && echo DEFAULT_USER=${DEFAULT_USER} >> /etc/environment \
  && dnf -y --disablerepo='pgdg*' install dnf-plugins-core ca-certificates \
  && dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo \
  && dnf -y --disablerepo='pgdg*' install \
       docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-buildx-plugin \
       openssh-server openssh-clients jq rsync gdb bash-completion iputils htop \
  && usermod -aG docker ${DEFAULT_USER} \
  && ln -sf /usr/bin/sudo /usr/bin/pkexec \
  && echo "${DEFAULT_USER} ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/99-${DEFAULT_USER} \
  && chmod 0440 /etc/sudoers.d/99-${DEFAULT_USER} \
  && ssh-keygen -A \
  && sed -i '1i account     sufficient    pam_localuser.so' /etc/pam.d/sshd \
  && mkdir -vp /home/${DEFAULT_USER}/.ssh && chown ${DEFAULT_USER}:users /home/${DEFAULT_USER}/.ssh && chmod 755 /home/${DEFAULT_USER}/.ssh \
  && mkdir -vp /home/hived/.ssh && chown hived:users /home/hived/.ssh && chmod 755 /home/hived/.ssh

ENV GLAB_VERSION=1.80.4

RUN curl -fsSL -o /tmp/glab.rpm https://gitlab.com/gitlab-org/cli/-/releases/v${GLAB_VERSION}/downloads/glab_${GLAB_VERSION}_linux_amd64.rpm \
  && dnf -y --disablerepo='pgdg*' --nogpgcheck install /tmp/glab.rpm \
  && rm -f /tmp/glab.rpm

# wabt has no AlmaLinux package and the upstream Linux binary targets glibc 2.31
# (this image has glibc 2.28), so build it from source with the bundled toolchain.
ENV WABT_VERSION=1.0.36

RUN . /opt/rh/gcc-toolset-14/enable 2>/dev/null || true; \
    git clone --recursive --depth 1 --branch ${WABT_VERSION} https://github.com/WebAssembly/wabt.git /tmp/wabt \
  && cmake -S /tmp/wabt -B /tmp/wabt/build -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTS=OFF -DCMAKE_INSTALL_PREFIX=/usr/local \
  && cmake --build /tmp/wabt/build -j"$(nproc)" \
  && cmake --install /tmp/wabt/build \
  && rm -rf /tmp/wabt

# GNU screen has no AlmaLinux 8 package, so build it from source.
ENV SCREEN_VERSION=4.9.1

RUN --mount=target=/var/cache/dnf,type=cache,sharing=locked \
    . /opt/rh/gcc-toolset-14/enable 2>/dev/null || true; \
    dnf -y --disablerepo='pgdg*' install ncurses-devel \
  && curl -fsSL -o /tmp/screen.tar.gz https://ftp.gnu.org/gnu/screen/screen-${SCREEN_VERSION}.tar.gz \
  && tar -xzf /tmp/screen.tar.gz -C /tmp \
  && cd /tmp/screen-${SCREEN_VERSION} \
  && ./configure --prefix=/usr/local \
  && make -j"$(nproc)" \
  && make install \
  && cd / && rm -rf /tmp/screen.tar.gz /tmp/screen-${SCREEN_VERSION}

USER ${DEFAULT_USER}

# The base image's default user is "hived", so Docker leaves HOME=/home/hived
# after switching users (haf_admin shares uid 1000). Pin it so rustup, the Claude
# CLI installer, and the runtime all use haf_admin's real home.
ENV HOME=/home/${DEFAULT_USER}

# The base image's WORKDIR is /home/hived; point it at haf_admin's home so the
# entrypoint's relative .vscode-server symlink and interactive sessions land there.
WORKDIR /home/${DEFAULT_USER}

RUN curl -fsSL https://claude.ai/install.sh | bash \
  && echo '{"hasCompletedOnboarding": true, "disableCoAuthoredBy": true}' > /home/${DEFAULT_USER}/.claude.json

# Install twiggy (Wasm code size profiler)
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y && \
    . /home/${DEFAULT_USER}/.cargo/env && \
    cargo install twiggy

# Node via nvm (LTS) + pnpm (latest). nvm is per-user, so expose it to login
# shells through /etc/profile.d (sudo is passwordless for ${DEFAULT_USER}).
ENV NVM_VERSION=v0.40.5

RUN curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | bash \
  && export NVM_DIR="$HOME/.nvm" \
  && . "$NVM_DIR/nvm.sh" \
  && nvm install --lts \
  && nvm alias default 'lts/*' \
  && npm install -g pnpm@latest \
  && printf 'export NVM_DIR="%s/.nvm"\n[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"\n' "$HOME" | sudo tee /etc/profile.d/nvm.sh >/dev/null


# AlmaLinux 8 only packages ninja 1.8.2 (from 2017), which breaks modern builds.
# Install the latest ninja release binary (verified to run on this image's
# glibc 2.28) into /usr/local/bin so it precedes the old /usr/bin/ninja in PATH.
ENV NINJA_VERSION=1.13.2
RUN curl -fsSL -o /tmp/ninja.zip https://github.com/ninja-build/ninja/releases/download/v${NINJA_VERSION}/ninja-linux.zip \
  && sudo unzip -oq /tmp/ninja.zip -d /usr/local/bin \
  && sudo chmod 0755 /usr/local/bin/ninja \
  && rm -f /tmp/ninja.zip \
  && ninja --version

ENV PATH="/home/${DEFAULT_USER}/.local/bin:/home/${DEFAULT_USER}/.cargo/bin:${PATH}"

# Config files copied last so editing them invalidates only these cheap layers,
# not the heavy dnf/wabt/twiggy steps above. Plain COPY/ADD create root-owned
# files by default, which is what /etc/ssh/sshd_config needs; the home-dir files
# set --chown explicitly.
COPY sshd_config /etc/ssh/sshd_config
COPY docker_entrypoint.sh /home/${DEFAULT_USER}
ADD --chown=${DEFAULT_USER} --chmod=644 .bash_aliases /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 .gitconfig /home/${DEFAULT_USER}/
ADD --chown=${DEFAULT_USER} --chmod=644 authorized_keys /home/${DEFAULT_USER}/.ssh/authorized_keys
ADD --chown=hived --chmod=644 authorized_keys /home/hived/.ssh/authorized_keys

VOLUME /workspace

EXPOSE 22

STOPSIGNAL SIGINT

# Relative path resolves against WORKDIR (/home/${DEFAULT_USER}). Exec-form
# ENTRYPOINT does NOT expand ${VARS}, so a "${DEFAULT_USER}" path would be taken
# literally - rely on WORKDIR instead.
ENTRYPOINT [ "./docker_entrypoint.sh" ]

# Build on top of the haf-builder stage defined above (the base image and the
# output images live in different registry paths, so reference the stage directly).
FROM haf-builder AS desktop-haf-builder

USER root

# Desktop GUI tooling, ported to AlmaLinux 8 / dnf. Chrome comes from its
# official RPM repo; klogg ships an Oracle Linux 8 (RHEL8-compatible) RPM. The
# X11/font libs are kept because Chrome needs them for X11 forwarding.
RUN --mount=target=/var/cache/dnf,type=cache,sharing=locked \
    printf '%s\n' '[google-chrome]' 'name=google-chrome' 'baseurl=https://dl.google.com/linux/chrome/rpm/stable/x86_64' 'enabled=1' 'gpgcheck=1' 'gpgkey=https://dl.google.com/linux/linux_signing_key.pub' > /etc/yum.repos.d/google-chrome.repo \
  && dnf -y --disablerepo='pgdg*' install \
       google-chrome-stable \
       fontconfig xorg-x11-xauth xorg-x11-fonts-Type1 mesa-libgbm \
  && dnf -y --disablerepo='pgdg*' --nogpgcheck install https://github.com/variar/klogg/releases/download/v22.06/klogg-22.06.0.1289-Linux-amd64-oracle8.rpm

USER ${DEFAULT_USER}

ENV GITLAB_HOST=gitlab.syncad.com
ENV GITLAB_TOKEN=""


