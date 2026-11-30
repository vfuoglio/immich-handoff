# The base images are pinned by digest (the tag says what they are, the digest is what is built); Dependabot proposes new digests.
FROM golang:1.27@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -X main.version=${VERSION}" -o /out/immich-handoff ./cmd/immich-handoff
RUN mkdir /data

FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab
COPY --from=build /out/immich-handoff /immich-handoff
# Where the optional self-service store lives; owned by the unprivileged user the image runs as.
COPY --from=build --chown=nonroot:nonroot /data /data
VOLUME /data
EXPOSE 8080
# The image has no shell or curl, so the binary checks itself: it asks its own /healthz (on LISTEN_ADDR).
HEALTHCHECK --interval=30s --timeout=6s --start-period=40s --retries=3 CMD ["/immich-handoff", "--healthcheck"]
ENTRYPOINT ["/immich-handoff"]
