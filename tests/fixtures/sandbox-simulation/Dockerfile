# A stand-in for a sandbox, for tests/sandbox-simulation.bats: a Debian base
# with the kit images laid over it, as sbx lays a mixin over the agent's
# filesystem. It is not Docker's agent image.
ARG BASE_IMAGE
ARG PROJECT_KIT
ARG WORKFLOW_KIT=scratch
FROM ${PROJECT_KIT} AS project
FROM ${WORKFLOW_KIT} AS workflow

FROM ${BASE_IMAGE}
RUN apt-get update \
  && apt-get install -y --no-install-recommends git make openssh-client \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --create-home --uid 1000 agent
COPY --from=project / /
COPY --from=workflow / /
