# Security

## Never commit

- Azure client secrets
- SSH private keys
- `known_hosts`
- `profiles.yaml`
- provider subscription URLs or tokens
- `client_secret.secure`
- logs, caches, runtime PID files
- generated provider-specific rule files

## Recommended handling

- Store the Azure client secret with Windows DPAPI (`store-secret.ps1`).
- Keep the SSH private key outside the repository.
- Use a dedicated Azure app registration with only `Cost Management Reader` and optional `Reader`.
- Use a dedicated SSH key for the server.
- Keep the proxy bound to `127.0.0.1`; do not expose the SOCKS port to the internet.
- Rotate any secret that was pasted into a chat or committed by mistake.

## Reporting

Open a private security report or contact the maintainer before publishing details.
