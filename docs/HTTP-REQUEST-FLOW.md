# How an HTTP request reaches the application

1. **DNS:** The client asks a recursive resolver for the hostname's A (IPv4) or AAAA (IPv6) record. DNS maps a name to an IP address; it does not carry the HTTP request. An IP literal can bypass DNS.
2. **IP:** The client sends packets to the server IP. Routers forward them based on destination prefixes. Cloud security groups and the host firewall decide whether inbound traffic is admitted.
3. **TCP:** The client opens a TCP connection to port 80 (HTTP) or 443 (HTTPS). TCP provides ordered, reliable delivery. For HTTPS, TLS negotiation and certificate validation happen before HTTP.
4. **HTTP:** Nginx accepts the public request, applies virtual-host rules, and proxies it to 127.0.0.1:APP_PORT. It forwards Host, X-Real-IP, X-Forwarded-For, and X-Forwarded-Proto headers.
5. **Application:** Gunicorn, supervised by systemd as the unprivileged devopsapp user, dispatches the WSGI request to Flask. Flask returns JSON and an HTTP status; Gunicorn sends it to Nginx, which replies to the client.

The Flask/Gunicorn port is loopback-only. Nginx is the public HTTP entry point. Production HTTPS requires a real DNS name and trusted certificate; this template does not invent either.
