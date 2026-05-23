FROM alpine:3.20

RUN apk add --no-cache \
    bash \
    ca-certificates \
    openssh-client \
    openssh-server \
    rsync \
    shadow \
    sshpass \
    tzdata \
  && update-ca-certificates \
  && rsync --version | awk 'NR == 1 { split($3, v, "."); if (v[1] < 3) exit 1 }'

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
COPY rsync-client.sh /usr/local/bin/rsync-client

RUN chmod +x /usr/local/bin/docker-entrypoint.sh /usr/local/bin/rsync-client

VOLUME ["/data"]
EXPOSE 22

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["server"]
