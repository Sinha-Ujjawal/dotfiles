# ask.sh — POSIX-compatible (bash, zsh, sh/dash). Sourced from common.sh and ~/.profile.
#   ?  question...   ask agy (-p); if it fails / quota exhausted, fall back to web
#   ?? terms...      rwxrob-style web search (lynx/w3m + DuckDuckGo Lite), no AI

_ask_urlenc() {
    python3 -c 'import sys,urllib.parse as u; print(u.quote_plus(" ".join(sys.argv[1:])))' "$@" 2>/dev/null \
        || printf '%s' "$*" | sed 's/ /+/g'
}

# Plain DuckDuckGo Lite search in a text browser.
_ask_duck() {
    _q="$(_ask_urlenc "$@")"
    _url="https://lite.duckduckgo.com/lite?kd=-1&kp=-1&q=$_q"
    if command -v lynx >/dev/null 2>&1; then lynx "$_url"
    elif command -v w3m >/dev/null 2>&1; then w3m "$_url"
    elif command -v links >/dev/null 2>&1; then links "$_url"
    else
        echo "No text browser found (install lynx: sudo apt install lynx). Opening in GUI browser..." >&2
        xdg-open "$_url" >/dev/null 2>&1
    fi
}

# Google AI Mode (needs a real browser; JS-only).
_ask_google_ai() {
    _url="https://www.google.com/search?udm=50&q=$(_ask_urlenc "$@")"
    echo "Opening Google AI Mode in browser..." >&2
    xdg-open "$_url" >/dev/null 2>&1 || echo "$_url"
}

_ask() {
    # Piped/heredoc input is appended to the question, so no shell quoting is needed:
    #   ? <<'EOF'            or     cat file | ? explain this
    if [ ! -t 0 ]; then
        _in="$(cat)"
        set -- "$*
$_in"
    fi
    if [ "$(printf '%s' "$*" | tr -d '[:space:]')" = "" ]; then
        echo "usage: ? <question>   (quote it if it has \` ' \" \$ ; use ? <<'EOF' for long text)" >&2
        return 1
    fi
    if command -v agy >/dev/null 2>&1; then
        _tmp="$(mktemp)"
        # Stream output live while also saving it to check for quota errors afterwards.
        { command agy --effort "${ASK_EFFORT:-low}" -p "Answer concisely for a terminal reader (plain text, no preamble): $*" 2>&1; echo $? >"$_tmp.rc"; } | tee "$_tmp"
        _rc="$(cat "$_tmp.rc" 2>/dev/null || echo 1)"
        if [ "$_rc" -eq 0 ] && ! grep -qiE 'quota|rate.?limit|exhausted|resource_exhausted|429' "$_tmp"; then
            rm -f "$_tmp" "$_tmp.rc"
            return 0
        fi
        rm -f "$_tmp" "$_tmp.rc"
        echo "[agy unavailable (quota/error) -> falling back to web]" >&2
    fi
    if command -v lynx >/dev/null 2>&1 || command -v w3m >/dev/null 2>&1; then
        _ask_duck "$@"   # DDG AI chat is JS-only, so use DDG Lite in the terminal
    else
        _ask_google_ai "$@"
    fi
}

_ask_web() {
    if [ $# -eq 0 ]; then echo "usage: ?? <search terms>" >&2; return 1; fi
    _ask_duck "$@"
}

if [ -n "${ZSH_VERSION-}" ]; then
    alias '?'='noglob _ask'
    alias '??'='noglob _ask_web'
else
    alias '?'='_ask'
    alias '??'='_ask_web'
fi
