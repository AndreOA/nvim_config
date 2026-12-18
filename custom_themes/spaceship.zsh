# Display time
SPACESHIP_TIME_SHOW=true

# Display username always
# SPACESHIP_USER_SHOW=always

# Show at most the last 3 folders of the path (from the repo root in git repos)
SPACESHIP_DIR_TRUNC_REPO=true
SPACESHIP_DIR_TRUNC=3

# ---------------------------------------------------------------------------
# Elixir-focused prompt: only the sections that matter day to day.
# ---------------------------------------------------------------------------
# Left: where you are. Right: versions and status — zsh hides the right side
# automatically when the line is too long. With the two-line prompt, the
# right side appears on the second line, next to where you type.
SPACESHIP_PROMPT_ORDER=(
  dir git
  line_sep char
)
SPACESHIP_RPROMPT_ORDER=(
  elixir otp
  docker_compose
  exec_time jobs exit_code
  time
)

# Nerd Font icons instead of emoji (CodeNewRoman Nerd Font has them)
SPACESHIP_ELIXIR_SYMBOL=" "
SPACESHIP_EXIT_CODE_SHOW=true
SPACESHIP_EXEC_TIME_ELAPSED=3   # only show if a command took >3s

# Custom "otp" section: the built-in erlang section only appears in rebar
# projects, so this shows the Erlang/OTP version in Mix projects instead.
SPACESHIP_OTP_SHOW="${SPACESHIP_OTP_SHOW=true}"
# Sync: the asdf lookup takes ~7ms, and the async worker didn't render this
# custom section.
SPACESHIP_OTP_ASYNC="${SPACESHIP_OTP_ASYNC=false}"
SPACESHIP_OTP_PREFIX="${SPACESHIP_OTP_PREFIX="$SPACESHIP_PROMPT_DEFAULT_PREFIX"}"
SPACESHIP_OTP_SUFFIX="${SPACESHIP_OTP_SUFFIX="$SPACESHIP_PROMPT_DEFAULT_SUFFIX"}"
SPACESHIP_OTP_SYMBOL="${SPACESHIP_OTP_SYMBOL=" "}"
SPACESHIP_OTP_COLOR="${SPACESHIP_OTP_COLOR="red"}"

# True inside an Elixir project: a mix.exs here or in a parent folder, or a
# project .tool-versions (not the global ~/.tool-versions) that lists elixir.
# Covers repos where mix.exs lives in a subfolder (e.g. integration_service/).
_spaceship_in_elixir_project() {
  spaceship::upsearch -s mix.exs && return 0
  local tv
  tv=$(spaceship::upsearch .tool-versions) || return 1
  [[ $tv != "$HOME/.tool-versions" ]] && grep -q '^elixir ' "$tv"
}

# Replaces the built-in elixir section (which only checks the current folder).
SPACESHIP_ELIXIR_SHOW="${SPACESHIP_ELIXIR_SHOW=true}"
SPACESHIP_ELIXIR_ASYNC=false
SPACESHIP_ELIXIR_PREFIX="${SPACESHIP_ELIXIR_PREFIX="$SPACESHIP_PROMPT_DEFAULT_PREFIX"}"
SPACESHIP_ELIXIR_SUFFIX="${SPACESHIP_ELIXIR_SUFFIX="$SPACESHIP_PROMPT_DEFAULT_SUFFIX"}"
SPACESHIP_ELIXIR_COLOR="${SPACESHIP_ELIXIR_COLOR="magenta"}"

spaceship_elixir() {
  [[ $SPACESHIP_ELIXIR_SHOW == false ]] && return
  _spaceship_in_elixir_project || return

  local v
  if spaceship::exists asdf; then
    v=$(asdf current --no-header elixir 2>/dev/null)
    v=${v[(w)2]}
  fi
  [[ -z $v ]] && v=$(elixir -v 2>/dev/null | grep '^Elixir' | cut -d ' ' -f 2)
  [[ -z $v ]] && return
  [[ $v == [0-9]* ]] && v="v$v"

  spaceship::section \
    --color "$SPACESHIP_ELIXIR_COLOR" \
    --prefix "$SPACESHIP_ELIXIR_PREFIX" \
    --suffix "$SPACESHIP_ELIXIR_SUFFIX" \
    --symbol "$SPACESHIP_ELIXIR_SYMBOL" \
    "$v"
}

spaceship_otp() {
  [[ $SPACESHIP_OTP_SHOW == false ]] && return
  _spaceship_in_elixir_project || return

  local otp_version
  if spaceship::exists asdf; then
    otp_version=$(asdf current --no-header erlang 2>/dev/null)
    otp_version=${otp_version[(w)2]}
  fi
  if [[ -z $otp_version ]]; then
    spaceship::exists erl || return
    otp_version=$(erl -noshell -eval 'io:format("~s", [erlang:system_info(otp_release)]), halt().' 2>/dev/null)
  fi
  [[ -z $otp_version ]] && return

  spaceship::section \
    --color "$SPACESHIP_OTP_COLOR" \
    --prefix "$SPACESHIP_OTP_PREFIX" \
    --suffix "$SPACESHIP_OTP_SUFFIX" \
    --symbol "$SPACESHIP_OTP_SYMBOL" \
    "OTP $otp_version"
}

# Add a custom vi-mode section to the prompt
# See: https://github.com/spaceship-prompt/spaceship-vi-mode
# spaceship add --before char vi_mode
