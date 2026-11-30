# AGENTS.md

## Role

You are helping a user build or import an Azure + Clash relay using this repository. Treat the repository as a template, not as a live configuration.

## Hard rules

1. Never print, commit, or paste secrets: client secrets, SSH private keys, tokens, subscription URLs, cookies.
2. Never commit `profiles.yaml`, `client_secret.secure`, `known_hosts`, `*.pem`, logs, caches, or generated provider-specific YAML.
3. Use placeholders: `<SERVER_IP>`, `<SERVER_USER>`, `<SSH_KEY>`, `<TENANT_ID>`, `<CLIENT_ID>`, `<SUBSCRIPTION_ID>`, `<PROVIDER_NAME>`, `<PROFILE_NAME>`, `<REPO_ROOT>`.
4. Read-only audit first. Ask before destructive or system-wide changes.
5. Keep all new files inside the user's chosen project directory.
6. Validate after each stage. Do not claim success without command output.

## Interactive checkpoints

Ask the user before:

- Creating or resizing a VM
- Opening firewall ports
- Writing to Clash's data directory
- Creating a scheduled task
- Replacing an existing profile
- Publishing to GitHub

Questions to ask when needed:

- OS and CPU architecture (x64 / ARM64)
- Existing public IP? SSH user and port?
- Provider YAML path and profile name
- Use TUN or system proxy?
- 100 GB official free allowance or 150 GB self-set cap?
- Include optional Antigravity group?
- Include optional Azure usage panel?
- Keep existing profiles?

## Workflow

1. Inspect.
2. Explain the change.
3. Ask for confirmation.
4. Apply the smallest change.
5. Verify.
6. Record the result in the tutorial.
7. Run the redaction scan before publishing.

## Validation

- Server scripts: `bash -n`
- Python: `python -m py_compile`
- Clash config: `verge-mihomo -t -f <config> -d <data-dir>`
- End-to-end: local port listening, server port listening, egress IP matches the expected server.
- Redaction: no emails, IPs, UUIDs, tokens, absolute user paths, key material.
