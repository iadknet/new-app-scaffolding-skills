# The tool image of the project kit. sbx builds it on the host when a sandbox
# is created and lays the final stage over the agent's filesystem.
# The base image is pinned by digest and bumped by hand (see the README).
FROM buildpack-deps:trixie-curl@sha256:0ef1f7985094f84de459839374fcab108f9d03dd4b324b68bdc6daf7a7905f4c AS build

COPY install-aqua install-tools install-python.sh aqua.yaml aqua-checksums.json /src/kit/
COPY skill-scanner/pyproject.toml skill-scanner/uv.lock /src/kit/skill-scanner/

RUN /src/kit/install-aqua /usr/local/bin
RUN /src/kit/install-tools /opt/project-tools

FROM scratch
COPY --from=build --chown=0:0 /usr/local/bin/aqua /usr/local/bin/aqua
COPY --from=build --chown=1000:1000 /opt/project-tools /opt/project-tools
