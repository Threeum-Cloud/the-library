# The Library by MindYard: downloads one open model and opens a chat with it, on this computer.
#
#   curl -fsSL https://mindyard.threeum.cloud/run/gemma3-270m | bash
#
# What it does, in order:
#   1. Gets the chat engine once, about 20 MB, and checks it against a fixed checksum.
#      (The engine is llama.cpp, MIT license. Its license file stays next to it.)
#   2. Gets the model once. A stopped download carries on where it left off.
#   3. Runs the model here. Nothing you type leaves this computer, and no network port is opened.
# Everything is kept in ~/.mindyard (or $MINDYARD_HOME). Delete that folder and it is all gone.
# It never asks for a password and never changes your system.
#
# The site puts MODEL, NAME, BYTES and FILES above this line. Works with the bash 3.2 on every Mac.

mindyard() {
  set -u
  local site="${MINDYARD_SITE:-https://mindyard.threeum.cloud}" home="${MINDYARD_HOME:-$HOME/.mindyard}" build=b13664
  local dim='' blue='' bold='' off='' os arch kind sum
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then dim=$'\033[2m'; blue=$'\033[38;5;111m'; bold=$'\033[1m'; off=$'\033[0m'; fi
  say() { printf '%s\n' "$*"; }
  stop() { printf '\n%s\n' "$*" >&2; exit 1; }
  human() { awk -v n="$1" 'BEGIN{ if (n >= 1e9) printf "%.1f GB", n/1e9; else printf "%d MB", (n/1e6 < 1 ? 1 : n/1e6 + .5) }'; }
  yes_no() { local a=''; printf '%s [y/N] ' "$1"; IFS= read -r a || a=''; case "$a" in y|Y|yes|Yes|YES) return 0;; esac; return 1; }

  [ -n "${MODEL:-}" ] || stop "Pick a model first: $site/library/"
  { exec </dev/tty; } 2>/dev/null || stop 'Please paste this line in a terminal window, so you can type to the model.'
  command -v curl >/dev/null || stop 'This needs curl, and it is not on this computer.'

  say ''
  say "${blue}  ▄▄   ▄▄▄${off}"
  say "${blue}  ▀██▄██▀${off}    ${bold}The Library${off} by MindYard"
  say "${blue}     █${off}       $NAME"
  say ''

  os=$(uname -s); arch=$(uname -m)
  # An Apple chip can say x86_64 when the terminal runs in Rosetta.
  if [ "$os" = Darwin ] && [ "$arch" = x86_64 ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; then arch=arm64; fi
  case "$os-$arch" in
    Darwin-arm64) kind=mac-arm64; sum=1a2025fc78a9ced4438f328ad8d2a63e48ab4b0c944201989a95bb2e70d79000;;
    Linux-x86_64) kind=linux-x64; sum=3910dbfb8f18c462328762a181bee313793c887cc5a3dc126e7b7178aef1d47f;;
    Linux-aarch64|Linux-arm64) kind=linux-arm64; sum=099b31893d4930fe95c3fd19a5e6f949348ba676276dba50a4c74d9fab921c86;;
    *) stop "Chat works on Macs with an Apple chip and on Linux. You can still download the model: $site/library/";;
  esac

  # Will it fit? Ask before a long download, not after.
  local ram=0 free=0 file part line
  if [ "$os" = Darwin ]; then ram=$(sysctl -n hw.memsize); else ram=$(awk '/^MemTotal/{printf "%.0f", $2*1024}' /proc/meminfo); fi
  if [ "$(awk -v b="$BYTES" -v r="$ram" 'BEGIN{print (b*1.2+2e9 > r*1.08)}')" = 1 ]; then
    say "This model is $(human "$BYTES"). Your computer has $(awk -v r="$ram" 'BEGIN{printf "%.0f", r/1073741824}') GB of memory, so it may be very slow or not start."
    yes_no 'Try it anyway?' || { say "Smaller models: $site/library/"; exit 0; }
  fi
  umask 077; mkdir -p "$home/engine" "$home/models" || stop "Could not make the folder $home."

  local dir="$home/models/$MODEL"
  model_file() { find "$dir" -name '*.gguf' 2>/dev/null | LC_ALL=C sort | head -1; }
  if [ ! -f "$dir/.done" ]; then
    free=$(df -Pk "$home" | awk 'NR==2{printf "%.0f", $4*1024}')
    [ "$(awk -v b="$BYTES" -v f="$free" 'BEGIN{print (b+1e9 > f)}')" = 0 ] || [ -d "$dir" ] || stop "This model needs $(human "$BYTES") and you have $(human "$free") free. Make some room, then paste the line again."
  fi

  # 1. The engine
  local engine="$home/engine/$build"
  if [ ! -x "$engine/llama-server" ]; then
    say "Getting the chat engine, once..."
    part=$(mktemp -d "$home/engine/new.XXXXXX") || stop "Could not write in $home."
    curl -fsSL --retry 3 -o "$part/e.tgz" "$site/get/engine-$kind" || { rm -rf "$part"; stop 'The engine did not download. Check your internet, then paste the line again.'; }
    local got; if command -v shasum >/dev/null; then got=$(shasum -a 256 "$part/e.tgz"); else got=$(sha256sum "$part/e.tgz"); fi
    [ "${got%% *}" = "$sum" ] || { rm -rf "$part"; stop 'The engine file is not the one we checked, so it was deleted. Nothing was run.'; }
    tar -xzf "$part/e.tgz" -C "$part" || { rm -rf "$part"; stop 'The engine did not unpack.'; }
    rm -rf "$engine"; mv "$part/llama-$build" "$engine" || stop 'The engine did not unpack.'
    rm -rf "$part"
  fi

  # 2. The model
  if [ ! -f "$dir/.done" ]; then
    say "Getting $NAME, $(human "$BYTES"). You can stop with Ctrl+C and carry on later."
    mkdir -p "$dir"
    fetch() { # link, file: a finished file is skipped, a half one carries on
      [ ! -f "$2" ] || return 0
      mkdir -p "$(dirname "$2")"
      curl -fL --retry 5 -C - --progress-bar -o "$2.part" "$1" && mv "$2.part" "$2" && return 0
      stop 'The download stopped. Paste the line again to carry on.'
    }
    if [ "$FILES" = 1 ]; then
      [ ! -f "$dir/model.gguf.part" ] || [ "$(wc -c < "$dir/model.gguf.part" | tr -d ' ')" != "$BYTES" ] || mv "$dir/model.gguf.part" "$dir/model.gguf"
      fetch "$site/get/$MODEL" "$dir/model.gguf"
    else
      local list url='' n=0 key val; list=$(curl -fsSL --retry 3 "$site/library/files/$MODEL.txt") || stop 'The download did not start. Check your internet, then paste the line again.'
      while IFS= read -r line <&4; do
        key="${line%% = *}"; val="${line#* = \"}"; val="${val%\"}"
        case "$key" in
          url) url="$val";;
          output) case "$val" in /*|*..*) stop 'The file list looks wrong, so nothing was saved.';; esac
            n=$((n + 1)); say "Part $n of $FILES"; fetch "$url" "$dir/${val#*/}";;
        esac
      done 4<<< "$list"
    fi
    file=$(model_file); [ -n "$file" ] && [ "$(head -c 4 "$file")" = GGUF ] || { rm -f "$file"; stop 'The model file did not arrive in one piece. Paste the line again.'; }
    : > "$dir/.done"
  fi
  file=$(model_file); [ -n "$file" ] || { rm -f "$dir/.done"; stop 'The model file is missing. Paste the line again to get it back.'; }

  [ -f "$engine/.opened" ] || say "The first start can take up to a minute."
  # 3. Start it. It listens on a private socket file, not on the network.
  local tmp pid sock waited=0 dots; tmp=$(mktemp -d /tmp/mindyard.XXXXXX) || stop 'Could not make a temporary folder.'
  sock="$tmp/chat.sock"; pid=''
  # shellcheck disable=SC2064
  trap "[ -n \"\${pid:-}\" ] && kill \$pid 2>/dev/null; rm -rf '$tmp'" EXIT
  trap 'exit 130' INT TERM HUP
  set -m   # its own process group, so Ctrl+C stops an answer and not the model
  "$engine/llama-server" -m "$file" --host "$sock" --offline --no-ui -np 1 -c 16384 --log-colors off </dev/null >"$home/last.log" 2>&1 &
  pid=$!; set +m; disown "$pid" 2>/dev/null
  while ! curl -fs --unix-socket "$sock" http://mindyard/health >/dev/null 2>&1; do
    kill -0 "$pid" 2>/dev/null || { pid=''; stop "$NAME did not start on this computer. A smaller model may work: $site/library/
Details for help: $home/last.log"; }
    case $((waited % 4)) in 0) dots='   ';; 1) dots='.  ';; 2) dots='.. ';; *) dots='...';; esac
    printf '\r%sOpening the book%s%s' "$dim" "$dots" "$off"; waited=$((waited + 1)); sleep 0.4
  done
  printf '\r                      \r'
  : > "$engine/.opened"
  say "Ready. Everything stays on this computer."
  say "${dim}/new starts over   /bye closes   Ctrl+C stops an answer${off}"

  # 4. The chat
  local talk='' text json raw think answer mode halt err got_any
  local re_say='"content":"(([^"\\]|\\.)*)"' re_think='"reasoning_content":"(([^"\\]|\\.)*)"' re_err='"message":"(([^"\\]|\\.)*)"'
  show() { local s="${1//\\u00[01][0-9a-f]/}"; s="${s//\\u007f/}"; s="${s//\\\"/\"}"; printf '%b' "$s"; }   # no control codes from a model
  while :; do
    say ''
    trap 'printf "\n"; exit 0' INT
    text=''; IFS= read -e -r -p '> ' text || { say ''; break; }
    case "$text" in
      '') continue;;
      /bye|/exit|/quit) break;;
      /new|/clear) talk=''; say 'New chat.'; continue;;
      /help|/\?) say '/new starts over. /bye closes. Ctrl+C stops an answer.'; say "Your models are in $home/models"; continue;;
    esac
    history -s -- "$text" 2>/dev/null
    json=$(printf '%s' "$text" | LC_ALL=C tr '\t' ' ' | LC_ALL=C tr -d '\000-\037\177'); json="${json//\\/\\\\}"; json="${json//\"/\\\"}"
    raw="$talk${talk:+,}{\"role\":\"user\",\"content\":\"$json\"}"
    answer=''; mode=''; halt=''; err=''; got_any=''
    printf '%s{"messages":[%s],"stream":true}' '' "$raw" > "$tmp/ask.json"
    trap 'halt=1' INT
    say ''
    while IFS= read -r line; do
      [ -z "$halt" ] || break
      case "$line" in
        *'"error":'*) [[ $line =~ $re_err ]] && err="${BASH_REMATCH[1]}"; [ -n "$err" ] || err=unknown;;
        'data: {'*)
          line="${line#*\"delta\":}"
          if [[ $line =~ $re_think ]]; then
            [ "$mode" = think ] || { printf '%s' "$dim"; mode=think; }
            show "${BASH_REMATCH[1]}"; got_any=1
          fi
          if [[ $line =~ $re_say ]] && [ -n "${BASH_REMATCH[1]}" ]; then
            think="${BASH_REMATCH[1]}"
            [ "$mode" != think ] || printf '%s\n\n' "$off"
            mode=say; answer="$answer$think"; show "$think"; got_any=1
          fi;;
      esac
    done < <(curl -sN --unix-socket "$sock" -H 'Content-Type: application/json' --data-binary @"$tmp/ask.json" http://mindyard/v1/chat/completions 2>/dev/null)
    printf '%s\n' "$off"
    if ! kill -0 "$pid" 2>/dev/null; then pid=''; stop "The model stopped. Your computer may be out of memory. Details for help: $home/last.log"; fi
    if [ -n "$err" ]; then
      case "$err" in *context*) say 'This chat is now longer than the model can hold. Type /new to start over.';; *) say 'The model could not answer that. Try again, or type /new.';; esac
    elif [ -n "$answer" ]; then talk="$raw,{\"role\":\"assistant\",\"content\":\"$answer\"}"
    elif [ -z "$halt" ] && [ -z "$got_any" ]; then say 'The model gave no answer. Try other words.'
    fi
    [ -z "$halt" ] || say "${dim}Stopped.${off}"
  done
  say "Saved in $home/models. Paste the same line to chat again."
  exit 0
}
mindyard; exit
