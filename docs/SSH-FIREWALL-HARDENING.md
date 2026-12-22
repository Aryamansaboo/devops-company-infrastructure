# SSH and firewall hardening runbook

1. Create an administrator SSH key pair on the client and install the public key in the VM administrator's authorized_keys.
2. Keep the current SSH session open. Open a second terminal and prove key-based login works.
3. Confirm provider security-group rules and out-of-band console access.
4. Review the script and current UFW rules. Run `sudo CONFIRM_UFW_RESET=YES bash scripts/secure-server.sh`.
5. Verify `sudo sshd -t`, `sudo sshd -T | grep -E 'passwordauthentication|pubkeyauthentication|permitrootlogin'`, and `sudo ufw status verbose`.
6. Open another SSH session before closing the original.

The script is intentionally guarded and must not be run until key login has been tested. UFW allows OpenSSH, HTTP and HTTPS. Cloud firewalls must independently permit the required inbound ports. Never lock out the only administrator session.
