# Security Policy

## Reporting a vulnerability

Use GitHub's private vulnerability reporting feature for this repository if it is enabled. Do not publish credentials, patient information, or exploit details in a public issue or pull request.

## Handling secrets

- Keep real credentials in an untracked `.env` file or a secret manager. Never put them in source files, examples, screenshots, issues, or commit messages.
- Treat any credential that has appeared in a Git commit as exposed, even if the file was later deleted. Revoke or rotate it, then remove the affected history before treating the repository as clean.
- Check the complete Git history before publishing changes. Deleting a file from the current branch does not remove its earlier versions.
- Keep production patient data out of this repository. Use fictional, non-identifying examples in tests and screenshots.

## Deployment note

This repository is not a security or clinical certification. Review the deployment, access controls, database roles, proxy configuration, and data handling for the target environment before using it with real patient information.
