# shellcheck shell=bash
# herdr-core (hc) starts its core from a cleared environment and keeps only what
# a login shell exports, so programs started through `hc machine add` lose the
# sandbox's proxy, credential and tool settings. While hc captures the login
# environment, its parent process still holds them: export the missing ones.
# Values are read from that process and never written to a file.
__hc_import() {
    local entry name
    local -a entries=()
    [ -r "/proc/$PPID/environ" ] || return 0
    while IFS= read -r -d '' entry; do
        entries+=("$entry")
    done <"/proc/$PPID/environ"
    # hc clears the environment so that an agent's own session variables do not
    # reach every terminal. Keep that when an agent started hc.
    for entry in "${entries[@]}"; do
        case $entry in
            CLAUDECODE=* | CODEX_THREAD_ID=*) return 0 ;;
        esac
    done
    for entry in "${entries[@]}"; do
        name=${entry%%=*}
        case $name in
            '' | [0-9]* | *[!A-Za-z0-9_]*) continue ;;
            HC_* | SSH_CONNECTION | SSH_CLIENT | SSH_TTY | PWD | OLDPWD | SHLVL | _) continue ;;
        esac
        # Whatever hc or the login profile set wins.
        [ -n "${!name+set}" ] || export "$name=${entry#*=}"
    done
}
__hc_import
unset -f __hc_import
