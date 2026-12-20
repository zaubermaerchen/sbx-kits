# Sourced by every login shell, so keep this POSIX: the sandbox's is dash.
# shellcheck shell=sh
if [ -n "${HC_LOGIN_CAPTURE-}" ] && command -v bash >/dev/null 2>&1; then
    # The exports hold credentials, so keep them out of `set -x` and `set -v` logs.
    __hc_flags=
    case $- in *x*) __hc_flags=x ;; esac
    case $- in *v*) __hc_flags=${__hc_flags}v ;; esac
    set +xv
    # -p skips BASH_ENV, whose output would otherwise be evaluated here.
    eval "$(bash -p /usr/share/agent-config/lib/hc-environment.bash "$PPID")"
    [ -z "$__hc_flags" ] || set "-$__hc_flags"
    unset __hc_flags
fi
