# DevOps Company Infrastructure

[![CI](https://github.com/Aryamansaboo/devops-company-infrastructure/actions/workflows/ci.yml/badge.svg)](https://github.com/Aryamansaboo/devops-company-infrastructure/actions/workflows/ci.yml)
![Platform](https://img.shields.io/badge/platform-Ubuntu%20Server-E95420?logo=ubuntu&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.x-3776AB?logo=python&logoColor=white)
![Web server](https://img.shields.io/badge/reverse%20proxy-Nginx-009639?logo=nginx&logoColor=white)
![Process manager](https://img.shields.io/badge/process%20manager-systemd-333333)

A reproducible DevOps deployment project for a Python web application on Ubuntu Server. It brings together application deployment, systemd process management, Nginx reverse proxying, host security, operational monitoring, shell automation, and documented Git collaboration workflows.

> **Assessment integrity:** repository preparation and automated checks are not proof of a live server deployment. VM-specific results and screenshots must come from an actual run on the target Ubuntu VM. Do not treat example values or expected output as observed evidence.

## Project at a glance

| Area | Implementation |
|---|---|
| Application | Python web application with a health endpoint |
| Application server | Gunicorn |
| Process supervision | systemd service |
| Reverse proxy | Nginx |
| Host setup | Bash-based `scripts/setup.sh` |
| Monitoring | Shell health/host-resource checks with systemd service and timer |
| Security | Dedicated service account, SSH/UFW hardening helper |
| Quality checks | pytest, shell syntax validation and Python compilation in GitHub Actions |
| Operations | Deployment, monitoring, troubleshooting and evidence runbooks |

## Architecture

```mermaid
flowchart TB
    U[Client / Browser / curl] -->|HTTP request| N[Nginx reverse proxy]
    N -->|127.0.0.1 upstream| G[Gunicorn]
    G --> A[Python application]
    A --> H[/health endpoint]
    S[systemd] -->|supervises| G
    T[systemd timer] --> M[Monitoring script]
    M -->|HTTP health check| H
    M --> L[Timestamped monitoring log]
    B[setup.sh] -->|provisions| S
    B -->|configures| N
    B -->|installs| A
```

The application is intended to run as a non-login service user. Nginx accepts incoming web traffic and forwards application requests to the local Gunicorn listener; the application process is supervised by systemd. A separate systemd timer periodically invokes the monitoring script.

## Repository layout

```text
.
├── app/                         # Python application and WSGI entry point
├── config/                      # Environment examples and service/proxy templates
├── docs/
│   ├── DEPLOYMENT-AND-EVIDENCE.md
│   ├── GIT-WORKFLOW.md
│   ├── HTTP-REQUEST-FLOW.md
│   ├── MERGE-CONFLICT-RECORD.md
│   ├── MONITORING.md
│   ├── SSH-FIREWALL-HARDENING.md
│   └── TROUBLESHOOTING.md
├── report/                      # Practical assessment report source
├── scripts/
│   ├── setup.sh                 # Reproducible host/application setup
│   ├── monitor.sh               # Resource and application health checks
│   └── secure-server.sh         # Explicitly confirmed SSH/UFW hardening
├── systemd/                     # Application and monitoring unit files
├── tests/                       # Application tests
├── .github/workflows/ci.yml     # Automated repository checks
├── .gitignore
└── requirements.txt
```

## Deployment workflow

Target environment: Ubuntu Server LTS with systemd, sudo access and network connectivity.

1. Clone the repository on the VM and inspect the scripts and configuration.
2. Make the scripts executable and run the setup script:
   ```bash
   chmod +x scripts/*.sh
   sudo bash scripts/setup.sh
   ```
3. Inspect the service and reverse proxy:
   ```bash
   sudo systemctl status devopsapp --no-pager
   sudo nginx -t
   curl -i http://127.0.0.1/health
   ```
4. Check listening sockets and monitoring:
   ```bash
   sudo ss -lntup
   sudo systemctl status devopsapp-monitor.timer --no-pager
   sudo journalctl -u devopsapp-monitor.service
   ```

For the full procedure and evidence requirements, see [Deployment and Evidence](docs/DEPLOYMENT-AND-EVIDENCE.md).

## Security considerations

- The application is designed to run under a dedicated, non-login service account.
- The application server should bind to the loopback interface; Nginx is the public-facing web entry point.
- Environment files contain runtime configuration and must not be committed with real secrets.
- Review SSH key access and confirm a second SSH session before disabling password authentication.
- The security helper can reset and enable UFW. It is deliberately gated by `CONFIRM_UFW_RESET=YES`; inspect it before use and keep console recovery available.
- The current Nginx template is HTTP-oriented. Do not claim trusted HTTPS unless a real domain and valid certificate have been configured and verified.

See [SSH and Firewall Hardening](docs/SSH-FIREWALL-HARDENING.md).

## Monitoring and troubleshooting

The monitoring script records timestamped checks for disk, memory, CPU and the application's `/health` endpoint. The systemd timer schedules the check. Review [Monitoring](docs/MONITORING.md) and [Troubleshooting](docs/TROUBLESHOOTING.md) for diagnosis and recovery steps.

## Tests and CI

The GitHub Actions workflow is configured to run:
- Python application tests with pytest.
- Bash syntax checks for project shell scripts.
- Python bytecode compilation checks.

The badge above reflects the workflow's current GitHub status. A configured workflow is not the same as a successful run; inspect the Actions page for the latest result.

## Git collaboration

The repository includes a documented feature-branch and pull-request workflow, a merge-conflict record, and two previously merged pull requests:

- [PR #1 — monitoring timer documentation](https://github.com/Aryamansaboo/devops-company-infrastructure/pull/1)
- [PR #2 — SSH/UFW hardening runbook](https://github.com/Aryamansaboo/devops-company-infrastructure/pull/2)

These two PRs primarily document the respective operational features; they should not be described as application-code feature PRs.

## Assessment evidence

The assessment report source is available at [report/DevOps_Practical_Report.md](report/DevOps_Practical_Report.md). Before submission, replace any evidence placeholders with genuine output captured from the VM, including:

- OS release, hostname, IP and service-user details.
- Directory ownership and permissions.
- systemd status, Nginx validation and a successful health request.
- Listening sockets, DNS/ping results, UFW status and effective SSH settings.
- Monitoring timer status and timestamped log entries.
- A controlled failure, diagnosis and recovery record.

Do not fabricate terminal output, screenshots, deployment status or test results.

## Project status

The source code, deployment scripts, configuration templates, CI workflow and operational documentation are published. Live VM verification and evidence capture must be completed on the target machine. The hosted `v1.0` release should only be created after the final deployment and repository checks have been completed.
