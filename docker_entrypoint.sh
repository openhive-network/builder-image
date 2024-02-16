#!/bin/bash

set -xeuo pipefail

# Save profile and plugins for VSC via noVNC and access via SSH connection
DATADIR_SSH="/workspace/.vscode-server"
SYM_LINK_SSH=".vscode-server"

DATADIR_VNC="/workspace/.vscode"
SYM_LINK_VNC=".vscode"

if [ ! -d "$DATADIR_SSH" ] || [ ! -d "$DATADIR_VNC" ]; then
  mkdir -p ${DATADIR_SSH} ${DATADIR_VNC}
fi

if [ ! -L "$SYM_LINK_SSH" ] || [ ! -L "$SYM_LINK_VNC" ]; then
  ln -s ${DATADIR_SSH} ${SYM_LINK_SSH}
  ln -s ${DATADIR_VNC} ${SYM_LINK_VNC}
fi

/usr/bin/sudo -n -E /usr/bin/chmod 777 /home/haf_admin/.vnc/
/usr/bin/sudo -n -E /usr/sbin/service dbus start
/usr/bin/sudo -n -E /usr/lib/systemd/systemd-logind &
vncserver -rfbport 5900 -geometry 1920x1080 -depth 24 -verbose -localhost no -autokill no
/usr/bin/sudo -n -E rm -f /home/haf_admin/.vnc/*.log
/usr/bin/sudo -n -E rm -f /home/haf_admin/.xsession-errors
/usr/bin/sudo -n -E /etc/init.d/docker start
/usr/bin/sudo -n -E service ssh start
/usr/share/novnc/utils/launch.sh
