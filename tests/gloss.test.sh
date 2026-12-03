#!/usr/bin/env bash
# Tests for bin/tmux-gloss: a click on a term of the pane's vocabulary opens a
# menu with its gloss; a second click in place opens it. A scratch tmux server
# runs a program that prints some text (and, with the mouse on, logs the clicks
# it gets); a client of it runs in a pane of a second server, which is sent the
# mouse as a terminal sends it. Needs tmux and python3, no Docker.
#
#   bash tests/gloss.test.sh

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
GLOSS="$HERE/../bin/tmux-gloss"
SCRATCH="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/tmux-gloss-test.XXXXXX")" && pwd -P)"
export TMUX_TMPDIR="$SCRATCH" XDG_CACHE_HOME="$SCRATCH/cache" XDG_CONFIG_HOME="$SCRATCH/config"
unset TMUX
cleanup() {
    TMUX_TMPDIR="$SCRATCH/o" tmux kill-server 2>/dev/null || true
    tmux kill-server 2>/dev/null || true
    rm -rf "$SCRATCH"
}
trap cleanup EXIT

pass=0
fail=0
expect() {
    local name="$1" want="$2" got="$3"
    if [ "$got" = "$want" ]; then pass=$((pass + 1)); echo "  ✓ $name"
    else fail=$((fail + 1)); echo "  ✗ $name: want '$want', got '$got'"; fi
}

# A project with a vocabulary in the default form (.glossary: NAME, a tab,
# GLOSS), a folder inside it, and another project with none.
mkdir -p "$SCRATCH/proj/src" "$SCRATCH/other" "$SCRATCH/elsewhere"
printf '%s\n' '# NAME<tab>GLOSS' \
    $'Device\tone of the person\'s machines, physical or virtual' \
    $'NodeKind\twhat a Node is:\\n  core, or\\n  relay; #[fg=colour4]see#[default] Node #{pane_id} #(date)' \
    'Bare' \
    $'Not a name\twith spaces' \
    $'Has-dash\tnot a name either' \
    $'Long\tline\\n    an indented line long enough to wrap at the width, which is forty here' \
    > "$SCRATCH/proj/.glossary"
printf 'Widget\ta thing on a page\n' > "$SCRATCH/elsewhere/.glossary"

# The program: the lines given; with MOUSE=1 it turns the mouse on and logs
# each press and release it gets (SGR: "M" press, "m" release).
cat > "$SCRATCH/prog.py" <<'EOF'
import os, re, sys, tty
tty.setraw(0)
if os.environ.get('MOUSE'):
    os.write(1, b'\x1b[?1000h\x1b[?1006h')
os.write(1, ('\r\n'.join(sys.argv[2:]) + '\r\n').encode())
log = open(sys.argv[1], 'a', buffering=1)
while True:
    for m in re.finditer(r'\x1b\[<(\d+);(\d+);(\d+)([Mm])', os.read(0, 1024).decode()):
        log.write(f'{m[4]} {m[2]} {m[3]}\n')
EOF

tmux -f /dev/null new-session -d -x 80 -y 20 -c "$SCRATCH/proj/src" 'sleep 600'
tmux set -g mouse on
tmux set -s escape-time 0
PANE=$(tmux display -p '#{pane_id}')
expect "bind: nothing refused" "" "$("$GLOSS" bind 2>&1)"

# prog [DIR] LINE...: the pane runs the program in DIR, under LINEs.
prog() {
    local dir="$1"; shift
    : > "$SCRATCH/clicks"
    tmux respawn-pane -k -t "$PANE" -c "$dir" -e "MOUSE=${MOUSE:-}" python3 "$SCRATCH/prog.py" "$SCRATCH/clicks" "$@"
    sleep 0.4
    "$GLOSS" refresh "$PANE"
}
matches() { tmux set -p -t "$PANE" @w "$1"; tmux display -p -t "$PANE" '#{&&:#{@gloss-match},#{m/r:#{@gloss-match},#{@w}}}'; }

echo "the pane's vocabulary"
prog "$SCRATCH/proj/src" 'the Device runs'
expect "found above the pane's folder" "$SCRATCH/proj/.glossary" "$(tmux show -pqv -t "$PANE" @gloss-vocabulary)"
expect "  ... a term matches, with punctuation around it" "1 1" "$(matches Device) $(matches '(NodeKind),')"
expect "  ... not another case, nor a longer word" "0 0" "$(matches device) $(matches Devices)"
expect "  ... a name alone: a term with no gloss" "1" "$(matches Bare)"
expect "  ... a name with a space or a dash: none" "0 0 0 0" "$(matches Not) $(matches name) $(matches Has) $(matches Has-dash)"
prog "$SCRATCH/other" 'nothing here'
expect "none above: nothing matches" "0" "$(matches Device)"
tmux set -g @gloss-path "$SCRATCH/elsewhere/.glossary"
prog "$SCRATCH/other" 'a Widget'
expect "@gloss-path names one instead" "1 0" "$(matches Widget) $(matches Device)"
tmux set -gu @gloss-path
cat > "$SCRATCH/dir-cmd" <<EOF
#!/bin/sh
echo "\$1" > "$SCRATCH/dir-cmd.log"
cat "$SCRATCH/dir-cmd.out"
EOF
chmod +x "$SCRATCH/dir-cmd"
echo "$SCRATCH/proj" > "$SCRATCH/dir-cmd.out"
tmux set -g @gloss-dir-command "$SCRATCH/dir-cmd {pane}"
prog "$SCRATCH/other" 'a Device'
expect "@gloss-dir-command: the folder it prints for the pane, not the pane's own" "1 $PANE" \
    "$(matches Device) $(cat "$SCRATCH/dir-cmd.log")"
: > "$SCRATCH/dir-cmd.out"
"$GLOSS" refresh "$PANE"
expect "  ... printing nothing: the pane's own" "0" "$(matches Device)"
tmux set -gu @gloss-dir-command
cat > "$SCRATCH/vocab-cmd" <<EOF
#!/bin/sh
echo "\$1" >> "$SCRATCH/vocab-cmd.log"
printf '%s\n' '{"name": "Gadget", "gloss": "from the command", "more": ["level: Things"]}'
EOF
chmod +x "$SCRATCH/vocab-cmd"
tmux set -g @gloss-file 'model.md .glossary'
tmux set -g @gloss-command "$SCRATCH/vocab-cmd {}"
printf 'whatever\n' > "$SCRATCH/other/model.md"
prog "$SCRATCH/other" 'a Gadget'
expect "@gloss-file and @gloss-command: another file, read by a command" "1 $SCRATCH/other/model.md" \
    "$(matches Gadget) $(cat "$SCRATCH/vocab-cmd.log")"
"$GLOSS" refresh "$PANE"
expect "  ... once, until the file changes" 1 "$(wc -l < "$SCRATCH/vocab-cmd.log" | tr -d ' ')"
rm "$SCRATCH/other/model.md"
tmux set -gu @gloss-file
tmux set -gu @gloss-command

echo "a gloss's lines: the menu's command"
tmux set -g @gloss-width 40
prog "$SCRATCH/proj/src" 'the Device'
lines() { "$GLOSS" menu "$PANE" client "$1" 4 12; python3 -c '
import shlex, sys
words = shlex.split(open(sys.argv[1]).read())
items = words[words.index("--") + 1:]
for i in range(0, len(items)):
    if items[i].startswith("-"): print(items[i][1:].removeprefix("#[nodim]"))' "$XDG_CACHE_HOME/tmux-gloss/menu-${PANE#%}.tmux"; }
# dims WORD: each line of its gloss, N if shown at full strength, D if dim
# (tmux dims a disabled item, which the gloss's lines are).
dims() { "$GLOSS" menu "$PANE" client "$1" 4 12; python3 -c '
import shlex, sys
words = shlex.split(open(sys.argv[1]).read())
items = words[words.index("--") + 1:]
print("".join("N" if i.startswith("-#[nodim]") else "D" for i in items if i.startswith("-")))' "$XDG_CACHE_HOME/tmux-gloss/menu-${PANE#%}.tmux"; }
expect "\\n a line break, the spaces after it kept; #[style] passed, any other # shown as it is" \
"what a Node is:
  core, or
  relay; #[fg=colour4]see#[default] Node ##{pane_id} ##(date)" "$(lines NodeKind)"
expect "  ... a line wrapped keeps its indentation" \
"line
    an indented line long enough to wrap
    at the width, which is forty here" "$(lines Long)"
expect "  ... no gloss: says so" "(no gloss)" "$(lines Bare)"
expect "  ... a gloss at full strength; more lines, and no gloss, dim" "NNN D" "$(dims NodeKind) $(dims Bare)"
args() { "$GLOSS" menu "$PANE" client Device 4 12; python3 -c '
import shlex, sys
words = shlex.split(open(sys.argv[1]).read())
print(" ".join(w for i, w in enumerate(words[:words.index("--")]) if w in ("-s", "-S") or words[i - 1] in ("-s", "-S")))' \
    "$XDG_CACHE_HOME/tmux-gloss/menu-${PANE#%}.tmux"; }
expect "the menu in tmux's menu-style" "" "$(args)"
tmux set -g @gloss-style 'bg=default,fg=default'
tmux set -g @gloss-border-style 'fg=colour8'
expect "  ... or @gloss-style's and @gloss-border-style's" "-s bg=default,fg=default -S fg=colour8" "$(args)"
tmux set -gu @gloss-style
tmux set -gu @gloss-border-style
tmux set -gu @gloss-width

echo "@gloss-pattern: terms by a regex"
tmux set -g @gloss-pattern '[A-Z][a-z]+([A-Z][a-z]+)+'
prog "$SCRATCH/other" 'a SprocketCog'
expect "words it matches are terms, with punctuation around" "1 1 0 0" \
    "$(matches SprocketCog) $(matches '(GearBox),') $(matches Sprocket) $(matches sprocketCog)"
expect "  ... with no gloss" "(no gloss)" "$(lines GearBox)"
prog "$SCRATCH/proj/src" 'the Device'
expect "  ... beside a vocabulary's" "1 1" "$(matches GearBox) $(matches Device)"
expect "  ... whose own gloss wins" "what a Node is:" "$(lines NodeKind | head -1)"
tmux set -p -t "$PANE" @gloss-pattern 'Gear[0-9]+'
"$GLOSS" refresh "$PANE"
expect "  ... a pane's own, instead of the global one" "1 0" "$(matches Gear12) $(matches GearBox)"
tmux set -pu -t "$PANE" @gloss-pattern
tmux set -gu @gloss-pattern

echo "a click on a term"
mkdir -p "$SCRATCH/o"
TMUX_TMPDIR="$SCRATCH/o" tmux -f /dev/null new-session -d -x 80 -y 21 "env -u TMUX TMUX_TMPDIR=$SCRATCH tmux attach"
TMUX_TMPDIR="$SCRATCH/o" tmux set -s escape-time 0
sleep 0.8
O() { TMUX_TMPDIR="$SCRATCH/o" tmux "$@"; }
screen() { O capture-pane -p; }
# click X Y (1-based, as the terminal reports them); drag X1 X2 Y
click() { O send-keys -l $'\e[<0;'"$1;$2M"; O send-keys -l $'\e[<0;'"$1;$2m"; sleep 0.6; }
drag() { O send-keys -l $'\e[<0;'"$1;$3M"; O send-keys -l $'\e[<32;'"$2;$3M"; O send-keys -l $'\e[<0;'"$2;$3m"; sleep 0.6; }
cat > "$SCRATCH/opener" <<EOF
#!/bin/sh
echo "\$*" > "$SCRATCH/opened"
EOF
chmod +x "$SCRATCH/opener"
tmux set -g @gloss-open "$SCRATCH/opener {name} {}"

MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' '' 'the Device runs here'
click 7 11
expect "a menu, its title the term" yes "$(screen | grep -qF '─Device─' && echo yes || echo no)"
expect "  ... with its gloss" yes "$(screen | grep -qF "one of the person's machines" && echo yes || echo no)"
expect "  ... above the row clicked, which stays as it was" "the Device runs here" "$(screen | sed -n 11p | sed 's/ *$//')"
expect "  ... its last item, open, next to it" yes "$(screen | sed -n 9p | grep -qF 'open' && echo yes || echo no)"
expect "the program got the click too" "M 7 11
m 7 11" "$(cat "$SCRATCH/clicks")"
click 7 9
expect "a click on open opens it, with the vocabulary's file" "Device $SCRATCH/proj/.glossary" "$(cat "$SCRATCH/opened" 2>/dev/null)"
expect "  ... and the menu is gone" no "$(screen | grep -qF '─Device─' && echo yes || echo no)"
rm -f "$SCRATCH/opened"
tmux set -g @gloss-place under
MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' '' 'the Device runs here'
click 7 11
expect "@gloss-place under: open on the row clicked" yes "$(screen | sed -n 11p | grep -qF 'open' && echo yes || echo no)"
click 7 11
expect "  ... so a second click in place opens it" "Device $SCRATCH/proj/.glossary" "$(cat "$SCRATCH/opened" 2>/dev/null)"
MOUSE=1 prog "$SCRATCH/proj/src" '' 'the Device on the second row'
click 7 2
expect "  ... near the top: below, open its first item, on the row clicked" "yes yes" \
    "$(screen | grep -qF '─Device─' && echo yes || echo no) $(screen | sed -n 2p | grep -qF 'open' && echo yes || echo no)"
O send-keys q; sleep 0.3
tmux set -gu @gloss-place

MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' '' 'a NodeKind here'
click 4 11
expect "a styled gloss, sourced: the style unseen, #{} and #() shown, not run" yes \
    "$(screen | grep -qF 'relay; see Node #{pane_id} #(date)' && echo yes || echo no)"
expect "  ... indented lines as written" yes "$(screen | grep -qF '│   core, or' && echo yes || echo no)"
O send-keys q; sleep 0.3
MOUSE=1 prog "$SCRATCH/proj/src" '' 'the Device on the second row'
click 7 2
expect "near the top: below the row, which stays as it was, open its first item" "the Device on the second row yes" \
    "$(screen | sed -n 2p | sed 's/ *$//') $(screen | sed -n 4p | grep -qF 'open' && echo yes || echo no)"
O send-keys q; sleep 0.3
expect "  ... q closes it" no "$(screen | grep -qF '─Device─' && echo yes || echo no)"
# A lone Escape is held a moment on its way through the two servers.
click 7 2; O send-keys Escape; sleep 1.2
expect "  ... Escape closes it" no "$(screen | grep -qF '─Device─' && echo yes || echo no)"

MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' 'the Device runs here'
click 2 6
expect "a click on another word: no menu" no "$(screen | grep -qF '┌' && echo yes || echo no)"
expect "  ... the program got it as ever" "M 2 6
m 2 6" "$(cat "$SCRATCH/clicks")"
prog "$SCRATCH/proj/src" '' '' '' '' '' 'the Device runs here'
drag 6 12 6
expect "a drag from a term: no menu" no "$(screen | grep -qF '┌' && echo yes || echo no)"
tmux send -t "$PANE" -X cancel 2>/dev/null || true

echo "kinds: things a regex finds, glossed by a command when clicked"
ID=1c0ffee0-aaaa-4bbb-8ccc-0123456789ab
cat > "$SCRATCH/kind-cmd" <<EOF
#!/bin/sh
echo "\$1 \$2 \$(pwd -P)" >> "$SCRATCH/kind-cmd.log"
[ "\$1" = "$ID" ] || exit 0
printf '%s\n' '{"title": "sess one", "gloss": "live, idle\\nstarted today", "more": ["recap: it works"], "actions": [{"label": "resume", "key": "r", "run": "echo resumed \$(pwd -P) > $SCRATCH/acted"}, {"label": "peek", "key": "p", "popup": "echo peeked; sleep 5"}]}'
EOF
chmod +x "$SCRATCH/kind-cmd"
mkdir -p "$SCRATCH/config/tmux-gloss"
printf '%s\n' '# NAME  REGEX  COMMAND' \
    "session  [0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}  $SCRATCH/kind-cmd {} {pane}" \
    > "$SCRATCH/config/tmux-gloss/kinds"
"$GLOSS" refresh "$PANE"
kind_gate() { tmux set -p -t "$PANE" @l "$1"; tmux display -p -t "$PANE" '#{&&:#{@gloss-kind-match},#{m/r:#{@gloss-kind-match},#{@l}}}'; }
expect "the kinds file: a line with one of them passes tmux's test" "1 0" \
    "$(kind_gate "see $ID here") $(kind_gate 'see 1c0ffee0 here')"
# klines WORD X LINE: the menu's title, its lines, and its items' labels and keys
klines() { "$GLOSS" menu "$PANE" client "$1" "$2" 12 "$3"; python3 -c '
import shlex, sys
words = shlex.split(open(sys.argv[1]).read())
if "--" not in words: sys.exit()
print(words[words.index("-T") + 1])
items = words[words.index("--") + 1:]
i = 0
while i < len(items):
    if items[i].startswith("-"): print(items[i][1:].removeprefix("#[nodim]")); i += 3
    elif items[i]: print(items[i], items[i + 1]); i += 3
    else: i += 1' "$XDG_CACHE_HOME/tmux-gloss/menu-${PANE#%}.tmux"; }
: > "$SCRATCH/kind-cmd.log"
prog "$SCRATCH/proj/src" "see $ID here"
expect "a click on any part of one: its title, gloss, more, then copy and its actions" "sess one
live, idle
started today
recap: it works
copy y
resume r
peek p" "$(klines aaaa 20 "see $ID here")"
expect "  ... the command given the match and the pane, in the pane's folder" "$ID $PANE $SCRATCH/proj/src" \
    "$(cat "$SCRATCH/kind-cmd.log")"
# klines_at Y WORD X LINE: as klines, clicked on row Y
klines_at() { local y="$1"; shift; "$GLOSS" menu "$PANE" client "$1" "$2" "$y" "$3"; python3 -c '
import shlex, sys
words = shlex.split(open(sys.argv[1]).read())
items = words[words.index("--") + 1:]
i = 0
while i < len(items):
    if items[i].startswith("-"): print(items[i][1:].removeprefix("#[nodim]")); i += 3
    elif items[i]: print(items[i], items[i + 1]); i += 3
    else: i += 1' "$XDG_CACHE_HOME/tmux-gloss/menu-${PANE#%}.tmux"; }
expect "  ... near the top, below the row: the actions first, next to it, the gloss's lines in their order" "peek p
resume r
copy y
live, idle
started today
recap: it works" "$(klines_at 1 aaaa 20 "see $ID here")"
expect "  ... a click beside it on the line: no menu" "" "$(klines see 1 "see $ID here")"
expect "  ... after a wide character, columns counted as cells" "sess one" \
    "$(klines aaaa 22 "日本 $ID here" | head -1)"
expect "  ... one the command prints nothing for: no menu" "" \
    "$(klines aaaa 20 "see 2c0ffee0-aaaa-4bbb-8ccc-0123456789ab here")"
printf '%s\n' "session  [0-9a-f]{8}  $SCRATCH/kind-cmd {} {pane}" \
    "uri  (sess://|hook://sess/)[A-Za-z0-9_./-]+  $SCRATCH/kind-cmd {} {pane}" \
    "session  [0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}  $SCRATCH/kind-cmd {} {pane}" \
    > "$SCRATCH/config/tmux-gloss/kinds"
"$GLOSS" refresh "$PANE"
: > "$SCRATCH/kind-cmd.log"
klines 1c0f 6 "see 1c0ffee0 here" >/dev/null
klines 1c0f 6 "see $ID here" >/dev/null
klines x 10 "see sess://claudecode/$ID. Then" >/dev/null
klines x 10 "or hook://sess/codex/1c0f/turn/3/prompt, too" >/dev/null
klines 1c0f 6 "at 1c0ffee0aaaa4bbb8ccc0123 in git" >/dev/null
klines 1c0f 6 "at x1c0ffee0 in git" >/dev/null
expect "  ... a short id; the longest match of any kind; a URI without the stop after it; none inside a longer word" \
"1c0ffee0
$ID
sess://claudecode/$ID
hook://sess/codex/1c0f/turn/3/prompt" "$(cut -d' ' -f1 "$SCRATCH/kind-cmd.log")"
printf '%s\n' "session  [0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}  $SCRATCH/kind-cmd {} {pane}" \
    > "$SCRATCH/config/tmux-gloss/kinds"
tmux set -g @gloss-kinds "$SCRATCH/nowhere"
"$GLOSS" refresh "$PANE"
expect "@gloss-kinds names another file (here none): none" "0" "$(kind_gate "see $ID here")"
tmux set -gu @gloss-kinds
"$GLOSS" refresh "$PANE"

MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' '' "see $ID here"
: > "$SCRATCH/clicks"
click 22 11
expect "a click on one: the menu" yes "$(screen | grep -qF '─sess one─' && echo yes || echo no)"
expect "  ... the program got the click too" "M 22 11
m 22 11" "$(cat "$SCRATCH/clicks")"
O send-keys r; sleep 0.8
expect "  ... an action's key runs it, in the pane's folder" "resumed $SCRATCH/proj/src" "$(cat "$SCRATCH/acted" 2>/dev/null)"
click 22 11; O send-keys p; sleep 0.8
expect "  ... a popup action shows in a popup" yes "$(screen | grep -qF 'peeked' && echo yes || echo no)"
O send-keys C-c; sleep 0.5
MOUSE=1 prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' '' "it's \"\$HOME\" #{pane_id} \\ $ID"
click 30 11
expect "  ... on a line with quotes, \$, #{} and \\ in it too" yes "$(screen | grep -qF '─sess one─' && echo yes || echo no)"
O send-keys q; sleep 0.3
click 2 11
expect "a click on another word of its line: no menu" no "$(screen | grep -qF '┌' && echo yes || echo no)"

echo "in copy mode"
prog "$SCRATCH/proj/src" '' '' '' '' '' '' '' '' '' 'the Device runs here'
tmux copy-mode -t "$PANE"
click 7 10
expect "a click on a term: the menu too" yes "$(screen | grep -qF '─Device─' && echo yes || echo no)"
O send-keys Escape; sleep 0.3

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
