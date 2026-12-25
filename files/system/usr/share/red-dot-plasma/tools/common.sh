# Shared by the installers.
say()  { printf '%s\n' "$*"; }
step() { printf '\n\033[1m● %s\033[0m\n' "$*"; }
die()  { printf '\033[31m●\033[0m %s\n' "$*" >&2; exit 1; }
ask()  { [ "${YES:-0}" = 1 ] && return 0; local r; read -r -p "$1 [y/N] " r || return 1; [[ "$r" =~ ^[Yy]$ ]]; }
need() { # need COMMAND PACKAGE ... : name everything missing at once
  local miss=(); while [ $# -gt 0 ]; do command -v "$1" >/dev/null 2>&1 || miss+=("$2"); shift 2; done
  python3 -c 'import PIL' 2>/dev/null || miss+=(python3-pil)
  [ ${#miss[@]} -eq 0 ] || die "Missing tools. Install them with: sudo apt install $(printf '%s\n' "${miss[@]}" | sort -u | tr '\n' ' ')"
}
choose_word() { # sets WORD
  if [ -z "${WORD:-}" ]; then WORD=linux
    if [ "${YES:-0}" = 0 ] && [ "${DRY:-0}" = 0 ] && [ -t 0 ]; then read -r -p "Word to show in dots at start-up, up to 12 letters [linux]: " WORD || true; WORD="${WORD:-linux}"; fi
  fi
  WORD="$(PYTHONDONTWRITEBYTECODE=1 python3 "$HERE/tools/dotword.py" --check "$WORD")" || die "Pick another word, for example: --word linux"
}
