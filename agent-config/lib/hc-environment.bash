# shellcheck shell=bash
# Usage: hc-environment.bash <pid of hc>
#
# herdr-core (hc) starts its core from a cleared environment and keeps only what
# a login shell exports, so programs started through `hc machine add` lose the
# sandbox's proxy, credential and tool settings. While hc captures the login
# environment, its own process still holds them: print POSIX commands that
# export the missing ones, for the login shell to evaluate.
[ -r "/proc/$1/environ" ] || exit 0

quote="'\\''"
while IFS= read -r -d '' entry; do
    name=${entry%%=*}
    value=${entry#*=}
    # Only what the sandbox sets for every program. The core keeps these for all
    # later terminals, so one command's GIT_DIR or an agent's session ID must
    # not get in; that is why hc clears the environment.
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
            [[ ${name##*_} =~ ^[0-9]+$ ]] || continue
            ;;
        *) continue ;;
    esac
    # Whatever hc or the login profile set wins, exported or not. `command`
    # keeps dash from exiting when the variable is readonly.
    printf "[ -n \"\${%s+set}\" ] || command export %s='%s' 2>/dev/null || :\n" \
        "$name" "$name" "${value//\'/"$quote"}"
done <"/proc/$1/environ"
