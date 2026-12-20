FROM busybox:1.37 AS build
COPY codex/agents/ /out/home/agent/.codex/agents/
COPY claude/agents/ /out/home/agent/.claude/agents/
# Directories here replace the workload's, owner included: /home must stay with
# root and the agent's home with uid 1000.
RUN chown -R 1000:1000 /out/home/agent && chmod -R u=rwX,go=rX /out/home

FROM scratch
COPY --from=build /out /
