# Red Dot prompt for bash. Loaded by ~/.bashrc.
#   dot: white = last command worked, red = it failed
#   git branch is shown in grey; user@host only appears over SSH
__reddot_prompt() {
    local s=$?
    if [ "$s" -eq 0 ]; then __n_dot=$'\e[0;97m'; else __n_dot=$'\e[0;31m'; fi
    __n_git=$(git symbolic-ref --quiet --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
    __n_git=${__n_git:+ $__n_git}
    return "$s"
}
if [ "$TERM" = linux ]; then __n_sym='*'; else __n_sym='●'; fi
__n_host=''
[ -n "${SSH_CONNECTION:-}" ] && __n_host='\u@\h '
PS1='${debian_chroot:+($debian_chroot)}\[${__n_dot}\]'"$__n_sym"'\[\e[0m\] '"$__n_host"'\[\e[1m\]\w\[\e[0;90m\]${__n_git}\[\e[0m\] \$ '
case "$TERM" in
    xterm*|rxvt*|konsole*) PS1='\[\e]0;\w\a\]'"$PS1" ;;
esac
PROMPT_DIRTRIM=3
# Runs first so it sees the exit code; other PROMPT_COMMANDs are kept.
case " ${PROMPT_COMMAND[*]:-} " in
    *__reddot_prompt*) ;;
    *) PROMPT_COMMAND=(__reddot_prompt ${PROMPT_COMMAND[@]:+"${PROMPT_COMMAND[@]}"}) ;;
esac
