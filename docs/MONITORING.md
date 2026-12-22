# Scheduled monitoring

The `devopsapp-monitor.timer` triggers the oneshot `devopsapp-monitor.service` after boot and every five minutes. The script samples CPU from /proc/stat, memory from /proc/meminfo, disk usage with df, and the HTTP /health endpoint with a bounded curl request. It appends UTC timestamped results to /var/log/devopsapp/monitor.log and returns non-zero when a threshold is crossed or health fails.

Inspect with:
```bash
sudo systemctl status devopsapp-monitor.timer --no-pager
sudo journalctl -u devopsapp-monitor.service -n 20 --no-pager
sudo tail -n 20 /var/log/devopsapp/monitor.log
```

Thresholds are configured in /etc/devopsapp/app.env. Tune them for the VM workload; the defaults are demonstration values, not universal SLOs.
