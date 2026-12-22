# Practical report evidence checklist

The report must be 4–6 pages and include the architecture diagram, command output, HTTP request explanation (DNS, IP, transport and application layers), and troubleshooting write-up.

Capture genuine output from your own Ubuntu VM for:
- OS release, hostname, IP and dedicated service user.
- Ownership and mode of /opt/devopsapp and /etc/devopsapp/app.env.
- systemd service status, nginx -t and curl /health.
- ss listening sockets, dig A/AAAA, ping (note ICMP filtering), UFW status and effective sshd settings.
- Monitoring timer and timestamped monitor log.
- Deliberate service stop, observed failure response, journal/Nginx diagnostics and successful recovery.

Do not replace evidence with illustrative or expected output. The VM is not available in this preparation environment, so the report must be updated after the practical deployment.
