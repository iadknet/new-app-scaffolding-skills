# The tool image of the project kit. sbx builds it on the host when a sandbox
# is created and lays the final stage over the agent's filesystem.
# The base image is pinned by digest and bumped by hand (see the README).
FROM buildpack-deps:trixie-curl@sha256:7b0be211f92be19e2698686857d77f3e2aaab4e61c5a7ad1b2c38d99032e4be0 AS build

COPY install-aqua install-tools install-python.sh aqua.yaml aqua-checksums.json /src/kit/
COPY skill-scanner/pyproject.toml skill-scanner/uv.lock /src/kit/skill-scanner/

RUN /src/kit/install-aqua /usr/local/bin
RUN /src/kit/install-tools /opt/project-tools

FROM scratch
COPY --from=build --chown=0:0 /usr/local/bin/aqua /usr/local/bin/aqua
COPY --from=build --chown=1000:1000 /opt/project-tools /opt/project-tools
