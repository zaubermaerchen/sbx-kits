# shellcheck shell=bash
# Usage: hc-environment.bash <pid of hc>
#
# herdr-core (hc) starts its core from a cleared environment and keeps only what
# a login shell exports, so programs started through `hc machine add` lose the
# sandbox's proxy, credential and tool settings. While hc captures the login
# environment, its own process still holds them: print POSIX commands that
# export the missing ones, for the login shell to evaluate.
[ -r "/proc/$1/environ" ] && [ -r "/proc/$1/cmdline" ] || exit 0

# The core keeps its environment for all later terminals. Import only when a
# machine connection starts it, where the environment is the sandbox's own:
# `connect` is that connection, `server restart` is how `hc machine add` and
# `hc machine update` install hc, and `hold` passes on what the core had. Any
# other command may carry settings meant for that command alone.
mapfile -d '' -t args <"/proc/$1/cmdline"
case "${args[1]-} ${args[2]-}" in
    'connect '* | 'server restart' | 'hold '*) ;;
    *) exit 0 ;;
esac

quote="'\\''"
while IFS= read -r -d '' entry; do
    name=${entry%%=*}
    value=${entry#*=}
    # Only what the sandbox sets for every program.
    case $name in
        HTTP_PROXY | HTTPS_PROXY | NO_PROXY | http_proxy | https_proxy | no_proxy) ;;
        NODE_USE_ENV_PROXY | PROXY_CA_CERT_B64 | SSL_CERT_FILE | REQUESTS_CA_BUNDLE) ;;
        NODE_EXTRA_CA_CERTS | JAVA_TOOL_OPTIONS | NPM_CONFIG_PREFIX) ;;
        GH_TOKEN | GITHUB_TOKEN | OPENAI_API_KEY | ANTHROPIC_API_KEY) ;;
        MCP_GATEWAY_URL | MCP_SENTINEL_TOKEN_NAME | SSH_AUTH_SOCK_GATEWAY) ;;
        CODEX_HOME | CODEX_MODEL | CODEX_REASONING_EFFORT) ;;
        CLAUDE_ENV_FILE | CLAUDE_MODEL | CLAUDE_REASONING_EFFORT | CLAUDE_CODE_EFFORT_LEVEL) ;;
        GIT_TERMINAL_PROMPT | GIT_CONFIG_COUNT) ;;
        IS_SANDBOX | SANDBOX_ID | SANDBOX_NAME | SANDBOX_VM_ID | WORKSPACE_DIR) ;;
        SBX_AGENT | SBX_CRED_OPENAI_MODE | SBX_CRED_ANTHROPIC_MODE) ;;
        BROWSER | DEBIAN_FRONTEND | TZ) ;;
        GIT_CONFIG_KEY_* | GIT_CONFIG_VALUE_*)
            [[ $name =~ ^GIT_CONFIG_(KEY|VALUE)_[0-9]+$ ]] || continue
            ;;
        *) continue ;;
    esac
    # Whatever hc or the login profile set wins, exported or not. `command`
    # keeps dash from exiting when the variable is readonly.
    printf "[ -n \"\${%s+set}\" ] || command export %s='%s' 2>/dev/null || :\n" \
        "$name" "$name" "${value//\'/"$quote"}"
done <"/proc/$1/environ"
