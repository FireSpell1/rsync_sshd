#!/usr/bin/env bash
set -Eeuo pipefail

SSH_USER="${SSH_USER:-backup}"
SSH_PASSWORD="${SSH_PASSWORD:-change-me}"
DATA_DIR="/data"
MODULE_NAME="backup"

if [[ "$SSH_USER" == "root" ]]; then
  echo "error: SSH_USER must not be root" >&2
  exit 1
fi

if [[ "${1:-server}" == "client" ]]; then
  shift
  exec /usr/local/bin/rsync-client "$@"
fi

if [[ "${1:-server}" != "server" ]]; then
  exec "$@"
fi

if ! id -u "$SSH_USER" >/dev/null 2>&1; then
  addgroup -g 1000 "$SSH_USER" >/dev/null 2>&1 || true
  adduser -D -h "/home/$SSH_USER" -s /bin/sh -G "$SSH_USER" -u 1000 "$SSH_USER"
fi

printf '%s:%s\n' "$SSH_USER" "$SSH_PASSWORD" | chpasswd

mkdir -p "$DATA_DIR" "/home/$SSH_USER/.ssh" /run/sshd
chown -R "$SSH_USER:$SSH_USER" "$DATA_DIR" "/home/$SSH_USER"
chmod 700 "/home/$SSH_USER/.ssh"

cat > /etc/rsyncd.conf <<EOF
use chroot = no
max connections = 0
lock file = /tmp/rsyncd.lock
log file = /tmp/rsyncd.log

[$MODULE_NAME]
    path = $DATA_DIR
    comment = Docker rsync backup
    read only = false
    list = true
    strict modes = false
EOF

cp /etc/rsyncd.conf "/home/$SSH_USER/rsyncd.conf"
chown "$SSH_USER:$SSH_USER" "/home/$SSH_USER/rsyncd.conf"

cat > /etc/ssh/sshd_config <<EOF
Port 22
ListenAddress 0.0.0.0
HostKey /etc/ssh/ssh_host_ed25519_key
HostKey /etc/ssh/ssh_host_rsa_key
PermitRootLogin no
PasswordAuthentication yes
PubkeyAuthentication no
KbdInteractiveAuthentication no
UsePAM no
PermitEmptyPasswords no
AllowUsers $SSH_USER
Subsystem sftp internal-sftp
AllowTcpForwarding no
X11Forwarding no
PermitTTY no
PrintMotd no
ClientAliveInterval 60
ClientAliveCountMax 3
PidFile /run/sshd.pid
EOF

ssh-keygen -A >/dev/null

echo "rsync over ssh server is ready"
echo "ssh user: $SSH_USER"
echo "data path: $DATA_DIR"
echo "rsync module: $MODULE_NAME"

exec /usr/sbin/sshd -D -e
