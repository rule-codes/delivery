# syntax=docker/dockerfile:1

# The server is one statically linked binary, so the image holds no toolchain: only the certificates it checks its
# database and the destinations of messages with.
FROM ubuntu:noble
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --create-home delivery
COPY --from=binary delivery-server /usr/local/bin/delivery-server
USER delivery
WORKDIR /home/delivery
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/delivery-server", "--bind", "0.0.0.0"]
