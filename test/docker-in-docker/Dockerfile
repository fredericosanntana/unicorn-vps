# Ambiente systemd + docker dentro de container para testar idempotência em CI.
# Baseado em jrei/systemd-ubuntu.
FROM jrei/systemd-ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg sudo \
    python3 python3-yaml openssl \
    ufw fail2ban \
    && rm -rf /var/lib/apt/lists/*

# Skip systemd services that require real hardware in CI
RUN systemctl mask \
    systemd-logind.service \
    systemd-remount-fs.service \
    systemd-tmpfiles-setup.service || true

WORKDIR /opt/unicorn-vps
COPY . /opt/unicorn-vps

CMD ["/lib/systemd/systemd"]
