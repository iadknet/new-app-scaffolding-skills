# The workflow kit's image: the five workflow skills and the PRD commands.
# It only copies files; sbx lays them over the agent's filesystem.
FROM scratch
COPY skills /usr/share/workflow-skills
COPY scripts /usr/local/bin
