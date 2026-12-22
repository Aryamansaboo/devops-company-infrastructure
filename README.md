# Company Infrastructure Management — DevOps 1

A reproducible Ubuntu Server deployment for a small Python web application, managed by systemd and exposed through Nginx. The project contains server bootstrap automation, monitoring, security configuration, operational runbooks, and evidence templates for the STDE202 practical assessment.

See `docs/DEPLOYMENT-AND-EVIDENCE.md` for setup and real-VM evidence requirements. A real Ubuntu VM is not attached to this workspace, so live SSH, firewall, DNS, and HTTP verification must be performed on the target VM; do not treat repository preparation as proof of a live deployment.


## Published GitHub status

- Source, configuration, scripts, CI, and documentation are published on `main`.
- Monitoring feature PR: https://github.com/Aryamansaboo/devops-company-infrastructure/pull/1 (merged).
- SSH/UFW feature PR: https://github.com/Aryamansaboo/devops-company-infrastructure/pull/2 (merged).
- Assessment report: [report/DevOps_Practical_Report.md](report/DevOps_Practical_Report.md).
- The hosted `v1.0` tag/release and live Ubuntu VM evidence remain pending. The local prepared Git bundle retains the detailed local commit graph and local annotated tag; these are not the same as a hosted GitHub release.
