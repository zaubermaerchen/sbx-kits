# Sourced by every login shell, so keep this POSIX: the sandbox's is dash.
# shellcheck shell=sh
if [ -n "${HC_LOGIN_CAPTURE-}" ] && command -v bash >/dev/null 2>&1; then
    # -p skips BASH_ENV, whose output would otherwise be evaluated here.
    eval "$(bash -p /usr/share/agent-config/lib/hc-environment.bash "$PPID")"
fi
