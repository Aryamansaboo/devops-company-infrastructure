#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with sudo" >&2; exit 1; }
admin="${SUDO_USER:-}"
[[ -n "$admin" && "$admin" != root ]] || { echo "Run through sudo from the SSH admin account" >&2; exit 1; }
home=$(getent passwd "$admin" | cut -d: -f6)
keys="$home/.ssh/authorized_keys"
[[ -s "$keys" ]] || { echo "Install and test SSH public key first" >&2; exit 1; }
ssh-keygen -lf "$keys" >/dev/null
[[ "${CONFIRM_UFW_RESET:-NO}" == YES ]] || { echo "Set CONFIRM_UFW_RESET=YES only after reviewing existing firewall rules" >&2; exit 1; }
install -d -m 0755 /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/99-devops-hardening.conf <<'EOF'
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF
sshd -t
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable
systemctl reload ssh
ufw status verbose
