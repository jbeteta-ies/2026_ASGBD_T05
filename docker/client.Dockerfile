FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://repo.mysql.com/RPM-GPG-KEY-mysql-2025 -o /tmp/mysql.asc \
    && gpg --show-keys --with-fingerprint /tmp/mysql.asc \
    && gpg --dearmor -o /etc/apt/keyrings/mysql.gpg /tmp/mysql.asc \
    && chmod 644 /etc/apt/keyrings/mysql.gpg \
    && printf 'deb [arch=amd64 signed-by=/etc/apt/keyrings/mysql.gpg] https://repo.mysql.com/apt/ubuntu/ noble mysql-8.4-lts\n' > /etc/apt/sources.list.d/mysql.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends mysql-community-server-core mysql-client \
    && rm -rf /var/lib/apt/lists/*

CMD ["bash"]
