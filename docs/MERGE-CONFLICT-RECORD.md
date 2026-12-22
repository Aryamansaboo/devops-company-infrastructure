# Merge-conflict exercise record

A controlled conflict was created in the local Git repository.

- Branch A: `conflict/policy-a` changed the policy to require key-only SSH after verification.
- Branch B: `conflict/policy-b` changed the same line to retain password SSH.
- A merge was attempted from B into A and Git reported a content conflict.
- Resolution: retain key-only SSH, require a second verified key-authenticated session, and preserve recovery access while changing settings.
- Local resolution commit: `8b9240794ee1cd6b647fee5086a944ac1ec2d63d`.

Inspect with `git log --oneline --graph --decorate --all` and `git show --stat 8b9240794ee1cd6b647fee5086a944ac1ec2d63d`. This records the local conflict exercise, not a GitHub PR merge.
