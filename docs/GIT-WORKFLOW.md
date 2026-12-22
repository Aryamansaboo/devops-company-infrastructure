# Git workflow and release

The local project was prepared with meaningful commits and branches:
- `feature/monitoring-timer` — systemd timer/service for scheduled monitoring.
- `feature/ssh-firewall-hardening` — guarded SSH key-only and UFW configuration.
- `conflict/policy-a` and `conflict/policy-b` — conflicting policy edits, resolved on branch A.
- Local annotated tag: `v1.0`.

The GitHub repository snapshot is published via GitHub API commits. GitHub-hosted PRs and the original local Git object history must not be claimed unless their PR pages and commit graph are visible on GitHub.

For a conventional clone, review the GitHub repository and create feature branches from `main`. Submit two PRs targeting `main`: monitoring timer and SSH/firewall hardening. Review diffs, run CI, merge each, and record PR URLs/merge SHAs.

Conflict lab: two branches edit the same line in `docs/conflict-lab.txt`; resolve by requiring tested key-only SSH and preserving recovery access. The local resolution is documented in `docs/MERGE-CONFLICT-RECORD.md`.

Create the hosted `v1.0` release only after verifying the release tree on GitHub. A local tag is not automatically a GitHub release.
