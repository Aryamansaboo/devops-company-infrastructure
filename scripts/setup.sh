#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

log() { printf '[%s] %s\n' "$(date -u +%FT%TZ)" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
trap 'rc=$?; log "Setup failed at line $LINENO (exit $rc)"; exit "$rc"' ERR

[[ $EUID -eq 0 ]] || die "Run with sudo"
command -v apt-get >/dev/null 2>&1 || die "Ubuntu/Debian apt-get is required"
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
USER_NAME="${SERVICE_USER:-devopsapp}"
DEST="${INSTALL_DIR:-/opt/devopsapp}"
CONF=/etc/devopsapp
LOGDIR=/var/log/devopsapp
export DEBIAN_FRONTEND=noninteractive

for path in app/__init__.py wsgi.py requirements.txt config/app.env.example config/gunicorn.conf.py config/nginx.conf.template scripts/monitor.sh scripts/secure-server.sh systemd/devopsapp.service systemd/devopsapp-monitor.service systemd/devopsapp-monitor.timer; do
  [[ -f "$ROOT/$path" ]] || die "Required repository file is missing: $path"
done

log "Installing operating system packages"
apt-get update
apt-get install -y ca-certificates curl dnsutils git nginx openssh-server python3 python3-venv iproute2 procps ufw

if ! id "$USER_NAME" >/dev/null 2>&1; then
  useradd --system --user-group --home-dir /nonexistent --shell /usr/sbin/nologin "$USER_NAME"
fi

install -d -o root -g "$USER_NAME" -m 0750 "$DEST" "$DEST/app" "$DEST/config" "$DEST/scripts"
install -d -o root -g root -m 0750 "$CONF"
install -d -o "$USER_NAME" -g "$USER_NAME" -m 0750 "$LOGDIR"

install -o root -g "$USER_NAME" -m 0640 "$ROOT/app/__init__.py" "$DEST/app/__init__.py"
install -o root -g "$USER_NAME" -m 0640 "$ROOT/wsgi.py" "$ROOT/requirements.txt" "$DEST/"
install -o root -g "$USER_NAME" -m 0640 "$ROOT/config/gunicorn.conf.py" "$DEST/config/"
install -o root -g "$USER_NAME" -m 0640 "$ROOT/config/nginx.conf.template" "$DEST/config/"
install -o root -g "$USER_NAME" -m 0750 "$ROOT/scripts/secure-server.sh" "$DEST/scripts/secure-server.sh"
install -o root -g "$USER_NAME" -m 0750 "$ROOT/scripts/monitor.sh" "$DEST/scripts/monitor.sh"

if [[ ! -e "$CONF/app.env" ]]; then
  install -o root -g "$USER_NAME" -m 0640 "$ROOT/config/app.env.example" "$CONF/app.env"
fi
if grep -q '^APP_SECRET_KEY=replace-with-a-long-random-secret$' "$CONF/app.env"; then
  secret="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
  sed -i "s/^APP_SECRET_KEY=.*/APP_SECRET_KEY=$secret/" "$CONF/app.env"
fi

port="$(sed -n 's/^APP_PORT=//p' "$CONF/app.env" | tail -n1)"
[[ "$port" =~ ^[0-9]{1,5}$ ]] && (( port >= 1 && port <= 65535 )) || die "Invalid APP_PORT in $CONF/app.env"
health_url="$(sed -n 's/^HEALTH_URL=//p' "$CONF/app.env" | tail -n1)"
if [[ -z "$health_url" || "$health_url" == "http://127.0.0.1:8000/health" ]]; then
  sed -i "s#^HEALTH_URL=.*#HEALTH_URL=http://127.0.0.1:$port/health#" "$CONF/app.env"
fi

log "Creating Python virtual environment and installing pinned dependencies"
python3 -m venv "$DEST/venv"
"$DEST/venv/bin/pip" install --upgrade pip
"$DEST/venv/bin/pip" install -r "$DEST/requirements.txt"

chown -R root:"$USER_NAME" "$DEST"
find "$DEST" -type d -exec chmod 0750 {} +
find "$DEST" -type f -exec chmod 0640 {} +
find "$DEST/venv/bin" -type f -exec chmod 0750 {} +
chmod 0750 "$DEST/scripts/monitor.sh"

for unit in devopsapp.service devopsapp-monitor.service devopsapp-monitor.timer; do
  install -o root -g root -m 0644 "$ROOT/systemd/$unit" "/etc/systemd/system/$unit"
done

sed "s/__APP_PORT__/$port/g" "$ROOT/config/nginx.conf.template" >/etc/nginx/sites-available/devopsapp
ln -sfn /etc/nginx/sites-available/devopsapp /etc/nginx/sites-enabled/devopsapp
rm -f /etc/nginx/sites-enabled/default

log "Validating Nginx and systemd units"
nginx -t
systemd-analyze verify /etc/systemd/system/devopsapp.service /etc/systemd/system/devopsapp-monitor.service /etc/systemd/system/devopsapp-monitor.timer

systemctl daemon-reload
systemctl enable --now devopsapp.service nginx.service devopsapp-monitor.timer

log "Waiting briefly for the web service health endpoint"
for attempt in {1..10}; do
  if curl --fail --silent --max-time 2 "http://127.0.0.1:$port/health" >/dev/null; then
    break
  fi
  sleep 1
done
curl --fail --silent --show-error --max-time 5 "http://127.0.0.1:$port/health" >/dev/null || die "Application health endpoint did not become ready"

log "Setup complete. SSH/UFW hardening remains a separate guarded operation."
