# Sourced by every login shell, so keep this POSIX. The import itself needs bash.
# shellcheck shell=sh
if [ -n "${HC_LOGIN_CAPTURE-}" ] && [ -n "${BASH_VERSION-}" ]; then
    # shellcheck source=/dev/null
    . /usr/share/agent-config/lib/hc-environment.bash
fi
