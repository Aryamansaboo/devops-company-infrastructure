# Troubleshooting — upstream service stopped

**Fault injection:** On a test VM, stop the app with `sudo systemctl stop devopsapp`. Nginx should remain up but cannot reach Gunicorn on loopback; an HTTP 502 is expected. Capture the actual result rather than presenting expected output as observed evidence.

## Diagnose

1. `curl -i http://127.0.0.1/health` — record response status.
2. `sudo systemctl status devopsapp --no-pager` — inspect unit state.
3. `sudo journalctl -u devopsapp -n 40 --no-pager` — inspect application logs.
4. `sudo ss -lntup` — check whether Gunicorn is listening.
5. `sudo tail -n 40 /var/log/nginx/devopsapp_error.log` — inspect upstream errors.

**Root cause:** Nginx has no healthy upstream process on the configured loopback port. When testing localhost, this is not a DNS/public-network failure.

## Recover

`sudo systemctl start devopsapp`, then verify `systemctl is-active devopsapp`, `ss -lntup`, and `curl -i http://127.0.0.1/health`. Record actual recovery output, timestamps, and journal excerpts in the report. This drill has not been executed against a real VM in this workspace.
