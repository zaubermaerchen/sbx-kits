# shellcheck shell=bash
# Usage: hc-environment.bash <pid of hc>
#
# herdr-core (hc) starts its core from a cleared environment and keeps only what
# a login shell exports, so programs started through `hc machine add` lose the
# sandbox's proxy, credential and tool settings. While hc captures the login
# environment, its own process still holds them: print POSIX export commands for
# the missing ones. The login shell evaluates them, so no value reaches a file.
[ -r "/proc/$1/environ" ] || exit 0
entries=()
while IFS= read -r -d '' entry; do
    entries+=("$entry")
done <"/proc/$1/environ"

# hc clears the environment so that an agent's own session variables do not
# reach every terminal. Keep that when an agent started hc.
for entry in "${entries[@]}"; do
    case $entry in
        CLAUDECODE=* | CODEX_THREAD_ID=*) exit 0 ;;
    esac
done

quote="'\\''"
for entry in "${entries[@]}"; do
    name=${entry%%=*}
    value=${entry#*=}
    case $name in
        '' | [0-9]* | *[!A-Za-z0-9_]*) continue ;;
        HC_* | SSH_CONNECTION | SSH_CLIENT | SSH_TTY | PWD | OLDPWD | SHLVL | _) continue ;;
    esac
    # Whatever hc or the login profile exported wins.
    [ -z "${!name+set}" ] || continue
    printf "export %s='%s'\n" "$name" "${value//\'/"$quote"}"
done
