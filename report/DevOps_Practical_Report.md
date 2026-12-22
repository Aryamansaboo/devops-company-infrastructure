# LINUX PRACTICAL ASSESSMENT
## Company Infrastructure Management — DevOps 1 (STDE202)
**Vijaybhoomi School of Science and Technology | December 2026 | 40 marks**

## 1. Objective and scope

The objective is to deploy a small web application on an Ubuntu server in a reproducible and reviewable way. The application uses Flask and Gunicorn. systemd supervises the process under a dedicated non-login account named `devopsapp`. Nginx is the reverse proxy and public HTTP entry point. Environment-specific values are stored outside source code in `/etc/devopsapp/app.env`.

The repository includes the application, pinned dependencies, server provisioning, systemd units, Nginx configuration, monitoring, security hardening, CI tests and operational runbooks. The target is Ubuntu Server 22.04/24.04 LTS. TLS requires a real domain and certificate and is documented as a production step rather than simulated.

**Execution boundary:** GitHub files and PRs are published. No Ubuntu VM was connected to this preparation environment. SSH, firewall, service startup, DNS, HTTP and failure-drill evidence must be captured on the student's actual VM. Replace all evidence placeholders with real command output before submission.

## 2. Architecture

```text
Client -> DNS A/AAAA -> Server public IP
                         |
                   UFW (22/80/443)
                         |
                      Nginx :80/:443
                         | reverse proxy
                         v
                  127.0.0.1:8000
                      Gunicorn
                         |
                      Flask
                   / and /health

systemd: devopsapp.service (User=devopsapp)
         devopsapp-monitor.timer -> monitor.service
```

The application listens only on loopback, so external clients cannot bypass Nginx. systemd restarts the service after an unexpected failure. The service unit uses an unprivileged account and systemd sandboxing. Nginx forwards the original host and client-address metadata.

## 3. Repository components

| Path | Purpose |
|---|---|
| `app/` and `wsgi.py` | Flask application and WSGI entry point |
| `systemd/devopsapp.service` | Managed application service |
| `config/` | Environment template, Gunicorn and Nginx configuration |
| `scripts/setup.sh` | Ubuntu provisioning automation |
| `scripts/monitor.sh` | CPU, memory, disk and health monitoring |
| `scripts/secure-server.sh` | Guarded SSH and UFW hardening |
| `docs/` | Runbooks, request flow and troubleshooting |
| `.github/workflows/ci.yml` | Python and shell validation workflow |

## 4. Server setup and application deployment

The setup script checks for root privileges and apt, installs required packages, creates the service account if absent, and creates installation, configuration and log directories. It installs application source with root ownership and service-group read permissions. The systemd service runs as `devopsapp`, not root. The environment file is copied from the example only if it does not exist, protecting secrets during re-runs. A placeholder secret is replaced with a generated random value.

### 4.1 File and process permissions

The intended ownership is `root:devopsapp` for application files and the environment file, with mode 0640 for regular files. Directories use 0750. The monitor script is executable. The log directory is owned by `devopsapp:devopsapp` with mode 0750. The service account has `/usr/sbin/nologin` and no home directory.

**VM evidence to capture:**
```bash
id devopsapp
stat -c '%U:%G %a %n' /opt/devopsapp /etc/devopsapp/app.env /var/log/devopsapp
systemctl is-active devopsapp nginx
``
[Insert genuine output from the target VM.]

### 4.2 Reverse proxy behaviour

Nginx accepts HTTP on port 80 and proxies to `127.0.0.1:APP_PORT`. The setup script reads APP_PORT from the environment file and renders the Nginx template. Gunicorn reads the same file through systemd and binds to the matching loopback port. The `/health` route returns JSON and HTTP 200 when Flask is healthy.

The included virtual host is a minimal HTTP configuration. For production, set the actual domain, provision a trusted certificate, enable a 443 listener and redirect HTTP to HTTPS. Do not present a fabricated hostname or self-signed certificate as production TLS evidence.

**Commands:**
```bash
sudo bash scripts/setup.sh
sudo systemctl status devopsapp --no-pager
sudo journalctl -u devopsapp -n 50 --no-pager
sudo nginx -t
curl -i http://127.0.0.1/health
sudo ss -lntup
```
[Insert actual command output.]

## 5. Network and security controls

### 5.1 SSH hardening

Public-key authentication must be configured and tested before password authentication is disabled. The guarded helper checks for a non-root sudo user with a non-empty `authorized_keys` file, writes an sshd drop-in, validates configuration with `sshd -t`, and reloads SSH. Keep the original session open and validate a second key-authenticated session before closing it. Ensure console recovery is available.

### 5.2 Firewall

The guarded helper requires explicit `CONFIRM_UFW_RESET=YES`, then allows OpenSSH, TCP 80 and TCP 443. A reset removes existing rules, so inspect current policy first. Cloud security groups/network ACLs must be consistent with host firewall policy.

**Commands and evidence:**
```bash
ssh-copy-id -i ~/.ssh/id_ed25519.pub USER@SERVER_PUBLIC_IP
sudo sshd -t
sudo sshd -T | grep -E '^(pubkeyauthentication|passwordauthentication|permitrootlogin)'
sudo CONFIRM_UFW_RESET=YES bash scripts/secure-server.sh
sudo ufw status verbose
sudo ss -lntup
dig A YOUR_REAL_DOMAIN
ping -c 4 SERVER_PUBLIC_IP
curl -v --max-time 10 http://SERVER_PUBLIC_IP/health
```
Replace placeholders with actual values. Ping uses ICMP and may be blocked even when HTTP works. `dig` checks DNS resolution, `ss` shows listening sockets, and `curl` checks the HTTP path. [Insert genuine output.]

### 5.3 HTTP request path: DNS, IP and network layers

The client first resolves a domain to an IPv4 A or IPv6 AAAA record using DNS (unless an IP literal is used). IP routes packets to the server address. TCP establishes a connection to port 80 or 443. For HTTPS, TLS negotiation and certificate validation occur before HTTP. UFW and any cloud firewall admit or reject the connection. Nginx accepts the public connection, applies virtual-host/location rules, and forwards the request to Gunicorn on loopback. Gunicorn dispatches the WSGI request to Flask. Flask returns an HTTP status and JSON body; the response travels back through Gunicorn and Nginx.

## 6. Monitoring and automation

The monitor script reads thresholds from the environment file and records a UTC-timestamped line containing disk percentage, memory percentage, CPU percentage, health status and warning count. Disk usage is collected from `df`, memory from `/proc/meminfo`, and CPU from `/proc/stat` over a one-second sample. The health check uses curl with a five-second timeout. It exits non-zero when a threshold is exceeded or health fails.

A systemd timer schedules the monitor service after boot and every five minutes. The oneshot service runs as `devopsapp`. Thresholds are configured in `/etc/devopsapp/app.env`, which must remain root-owned and not writable by the service account because the monitor script sources it.

**Commands:**
```bash
sudo systemctl status devopsapp-monitor.timer --no-pager
sudo journalctl -u devopsapp-monitor.service -n 20 --no-pager
sudo tail -n 10 /var/log/devopsapp/monitor.log
```
[Insert genuine timer status and timestamped monitor log.]

## 7. Deliberate failure, diagnosis and recovery

On a test VM, stop `devopsapp` while leaving Nginx active. A request to `/health` through Nginx should normally return 502 because the proxy cannot connect to its loopback upstream. This is an application/upstream failure, not a DNS problem when testing with 127.0.0.1.

Diagnose using the observed HTTP status, systemd state, application journal, listening socket and Nginx error log. Recover by starting the systemd unit and verifying the listener returns and curl receives HTTP 200.

```bash
sudo systemctl stop devopsapp
curl -i --max-time 5 http://127.0.0.1/health
sudo systemctl status devopsapp --no-pager
sudo journalctl -u devopsapp -n 40 --no-pager
sudo ss -lntup
sudo tail -n 40 /var/log/nginx/devopsapp_error.log
sudo systemctl start devopsapp
curl -i http://127.0.0.1/health
```

**Evidence record to complete:** fault start time, observed HTTP response, journal finding, root cause, recovery time and post-recovery response. This drill is documented but has not been run against a real VM in this workspace.

## 8. Git workflow, validation and release

The GitHub repository contains the project source, configuration, scripts, docs and CI workflow. The main branch has more than eight meaningful file commits. Two feature branches were created and submitted through pull requests:
- [PR #1 — monitoring timer](https://github.com/Aryamansaboo/devops-company-infrastructure/pull/1) — merged.
- [PR #2 — SSH/UFW hardening](https://github.com/Aryamansaboo/devops-company-infrastructure/pull/2) — merged.

The local prepared Git bundle contains the original detailed commit graph, two feature branches, an actual merge-conflict exercise and a local annotated `v1.0` tag. The GitHub API publication recreated the repository snapshot and PR workflow; it did not reproduce the exact local commit graph. The hosted GitHub tag/release remains to be published.

## 9. Verification summary

| Assessment area | Implementation | Evidence status |
|---|---|---|
| Server setup/deployment | Flask, Gunicorn, systemd, Nginx, dedicated user | Pending real VM |
| Networking/security | SSH helper, UFW 22/80/443, DNS/socket checks | Pending key-login and firewall verification |
| Automation | Setup script, monitor, timer | Scripts published; VM execution pending |
| Git workflow | Commits, two merged PRs, local conflict exercise/tag | PRs merged; hosted tag/release pending |
| Documentation | README, docs, report | Published; VM evidence placeholders remain |

## 10. Submission completion record

- GitHub repository: https://github.com/Aryamansaboo/devops-company-infrastructure
- Monitoring PR: https://github.com/Aryamansaboo/devops-company-infrastructure/pull/1
- SSH/UFW PR: https://github.com/Aryamansaboo/devops-company-infrastructure/pull/2
- Hosted v1.0 release: pending
- VM public IP/hostname: add actual VM details
- VM service/network/security/monitoring evidence: add genuine output

**Do not submit this report as proof of a completed live deployment until the VM checklist and evidence fields are filled.**
