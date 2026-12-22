# Deployment and evidence checklist

## Target
Ubuntu Server 22.04/24.04 LTS, systemd, Nginx, Python 3, UFW, OpenSSH. Use a sudo-capable administrator and take a VM snapshot first.

## Install
Clone the repository on the VM, inspect scripts/configuration, then run:
```bash
chmod +x scripts/*.sh
sudo bash scripts/setup.sh
sudo systemctl status devopsapp --no-pager
sudo nginx -t
curl -i http://127.0.0.1/health
sudo ss -lntup
```

## SSH and firewall
Before hardening, add your public key to the administrator's `~/.ssh/authorized_keys`, verify login in a second terminal, and ensure console recovery. Review current firewall/cloud security-group rules. Then run `sudo CONFIRM_UFW_RESET=YES bash scripts/secure-server.sh`. Verify SSH key login again and inspect `sudo sshd -T` and `sudo ufw status verbose`. Never close the original session until the second session works.

UFW should permit only SSH, HTTP and HTTPS. The VM provider's network firewall must also permit intended ports. Nginx template is HTTP-only; production HTTPS requires a real domain and trusted certificate.

## Network checks
Run `curl -i http://127.0.0.1/health`, `sudo ss -lntup`, `dig A your-real-domain.example`, and `ping -c 4 your-real-domain.example`. Replace the example with a domain you control; document ICMP filtering if ping is blocked.

## Monitoring
`sudo systemctl status devopsapp-monitor.timer --no-pager`; inspect `journalctl -u devopsapp-monitor.service` and `/var/log/devopsapp/monitor.log`. Monitor samples CPU, memory, disk, and HTTP /health, records UTC timestamps and warns on configured thresholds.

## Deliberate failure
On a test VM only, stop the app service, curl /health through Nginx, inspect systemd/journal/ss/Nginx logs, restart service, and verify HTTP 200. Document actual observed output.

## Evidence checklist
- [ ] VM OS/version and hostname.
- [ ] `id devopsapp`, directory ownership and modes.
- [ ] systemd status, nginx -t, curl /health.
- [ ] ss, dig, ping, UFW and effective SSH settings.
- [ ] monitor log and timer status.
- [ ] failure drill symptom, diagnosis and recovery.
- [ ] Git commit history, .gitignore, two merged PR URLs and hosted v1.0 release.

Do not invent command output. The report must contain genuine VM evidence before submission.
