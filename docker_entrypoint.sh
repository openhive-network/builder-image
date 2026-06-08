#!/bin/bash

set -xeuo pipefail

DATADIR="/workspace/.vscode-server"
SYM_LINK=".vscode-server"

if [ ! -d "$DATADIR" ]; then
  mkdir -p ${DATADIR}
fi

if [ ! -L "$SYM_LINK" ]; then
  ln -s ${DATADIR} ${SYM_LINK}
fi

# In entrypoint, before starting services
export -p | sudo -n tee /etc/profile.d/docker-env.sh > /dev/null

# AlmaLinux 8 base image has no SysV "service" command and no running init,
# so start the Docker daemon directly in the background and wait for it.
# Redirect inside the sudo'd shell so root (not haf_admin) opens the log file
# under /var/log; otherwise the shell-level redirect fails with EACCES.
sudo -n -E bash -c '/usr/bin/dockerd > /var/log/dockerd.log 2>&1' &

for _ in $(seq 1 30); do
  if sudo -n docker info > /dev/null 2>&1; then
    break
  fi
  sleep 5
done

/usr/bin/sudo -n -E /usr/sbin/sshd -D -e
