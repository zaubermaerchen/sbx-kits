FROM busybox:1.37 AS build
COPY codex/agents/ /out/home/agent/.codex/agents/
COPY claude/agents/ /out/home/agent/.claude/agents/
COPY herdr-core/config.toml /out/home/agent/.config/herdr-core/
# The runtime exposes these to each agent, so keep them outside the directories
# where agents look for skills.
COPY skills/ /out/usr/share/agent-config/skills/
COPY bin/ /out/usr/local/bin/
COPY lib/ /out/usr/share/agent-config/lib/
COPY profile.d/ /out/etc/profile.d/
# Directories here replace the workload's, owner included: /home must stay with
# root and the agent's home with uid 1000.
RUN chown -R 1000:1000 /out/home/agent \
    && chmod -R u=rwX,go=rX /out/home /out/usr /out/etc \
    && chmod 0755 /out/usr/local/bin/agent-stop-hook

FROM scratch
COPY --from=build /out /
