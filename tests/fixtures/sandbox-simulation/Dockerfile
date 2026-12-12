# A stand-in for a sandbox, for tests/sandbox-simulation.bats: a Debian base
# with the kit images laid over it, as sbx lays a mixin over the agent's
# filesystem. It is not Docker's agent image.
ARG PROJECT_KIT
ARG WORKFLOW_KIT=scratch
FROM ${PROJECT_KIT} AS project
FROM ${WORKFLOW_KIT} AS workflow

# The base the project kit builds on, so there is one digest to bump.
FROM buildpack-deps:trixie-curl@sha256:7b0be211f92be19e2698686857d77f3e2aaab4e61c5a7ad1b2c38d99032e4be0
RUN apt-get update \
  && apt-get install -y --no-install-recommends git make openssh-client \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --create-home --uid 1000 agent
COPY --from=project / /
COPY --from=workflow / /
