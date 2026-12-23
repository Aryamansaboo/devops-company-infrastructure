# Architecture and component responsibilities

## Request path

1. A client sends an HTTP request to the VM's public or local address.
2. Nginx receives the request on the configured web listener.
3. Nginx forwards the request to the local Gunicorn upstream.
4. Gunicorn dispatches the request to the Python application.
5. The application returns the response; Nginx relays it to the client.

## Process and supervision model

- **systemd application unit:** starts and supervises the Gunicorn process under the dedicated application service account.
- **Nginx:** provides the reverse-proxy entry point and keeps the application server off the public interface.
- **systemd monitoring service:** runs one monitoring pass.
- **systemd monitoring timer:** schedules repeated monitoring passes.
- **setup script:** installs prerequisites, application files, service definitions and Nginx configuration on a supported Ubuntu host.

## Operational boundaries

The setup script prepares a host; it does not replace verification. Confirm service status, proxy configuration, listening sockets, firewall policy and the application health endpoint on the actual VM. The security helper is a separate, explicitly confirmed operation because changing SSH and firewall policy can interrupt remote access.

## Configuration and secrets

Use the example environment files as templates. Store real runtime secrets only in the VM's protected environment file. Never commit populated secret files, private SSH keys or TLS private keys to Git.

## Evidence

Capture command output from the VM at the time of testing. Include the command, relevant output, date/time and a short explanation in the practical report. Clearly label any illustrative output as an example rather than a real observation.
