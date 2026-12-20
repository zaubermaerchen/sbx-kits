ARG GO_VERSION
FROM golang:${GO_VERSION}-trixie AS build
ARG GO_VERSION
# Links in /usr/local/bin work without changing the workload's PATH.
RUN set -eux; \
    mkdir -p /out/usr/local/bin; \
    cp -a /usr/local/go /out/usr/local/go; \
    ln -s /usr/local/go/bin/go /usr/local/go/bin/gofmt /out/usr/local/bin/; \
    chown -R 0:0 /out; \
    test "$(/out/usr/local/bin/go env GOVERSION)" = "go${GO_VERSION}"

FROM scratch
COPY --from=build /out /
