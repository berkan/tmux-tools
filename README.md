# tmux-tools

Keyboard tools for tmux, for reaching what is on the screen: complete from it,
jump to it, copy it, open it. They work in any program that takes typed keys,
and were made for typing into terminal agents (Claude Code, Codex, pi): quoting
their answers back, pulling a passage into the prompt, opening a file they
named.

| tool | what it does |
|---|---|
| `dabbrev` | completes the word before the cursor from the screen, like Emacs' `M-/`, and a small language for pulling in more: a line, a list item, a sentence, a passage, a snippet |
| `link` | in copy mode, acts on the link (OSC 8) or the thing under the cursor: open it, copy, paste or quote its full target |
| `jump-click` | jump to any place on screen by keyboard; in a prompt the program's own cursor moves there |
| `expand-region` | in copy mode, grow the selection to the next larger region (word, path, quotes, brackets, line, paragraph), like Emacs' expand-region |
| `quote-reply` | paste the newest copy as `re: "…" -- `, to quote an answer back to an agent |
| `electric-pair` | type brackets and quotes in pairs, like Emacs' `electric-pair-mode`: `(` gives `(\|)`, `)` or Tab steps over the one after the cursor, Backspace takes an empty pair |
| `scroll` | scroll a pane from the keyboard as the mouse wheel does, `M-[` up and `M-]` down: an agent's transcript, or the pane's history in copy mode |
| `gloss` | a click on a term of the pane's project (its vocabulary: a glossary, a domain model, or a regex) opens a small menu by it with the term's gloss; a second click in place opens it, say in a local server. A click on a thing of a kind you name by a regex (a session's id, a ticket) shows what a command says of it, with its actions |
| `slurp` | inside brackets or quotes, move the closer or opener out over the next word, or back in over the last, like paredit's slurp and barf: `(foo\|) bar` to `(foo\| bar)` |

## Requirements

- tmux 3.3 or newer; 3.4 for `link` to act on links (OSC 8), 3.5 for it to
  read them without leaving copy mode. Debian 12 has 3.3, Ubuntu 24.04 3.4;
  Ubuntu 22.04's 3.2 is too old. `tmux -V` says which you have.
- python3, 3.9 or newer (`quote-reply` and `scroll` are plain sh)

Some keys need the terminal to send them: [Terminal keys](#terminal-keys).

## Install

`./install --check` (after cloning, below) says whether your tmux and
python3 will do. When they will not, tmux-tools binds nothing and says why
when tmux starts.

### With install

```sh
git clone https://github.com/berkan/tmux-tools ~/.tmux/plugins/tmux-tools
~/.tmux/plugins/tmux-tools/install
```

It adds one line to the tmux config tmux reads (`~/.tmux.conf`, or
`~/.config/tmux/tmux.conf` when that is the one you have; `--conf FILE` for
another), and binds the tools in the tmux that is running, without sourcing
your config again. It then says what to try first. Run again, it changes
nothing; `./install --remove` takes the line out. To update: `git pull` in
the clone.

### With tpm

If you do not have [tpm](https://github.com/tmux-plugins/tpm) yet:

```sh
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

In `~/.tmux.conf` (made if you have none), the `run` line last:

```tmux
set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'berkan/tmux-tools'
# ... options for the tools here (Keys and options, below) ...
run '~/.tmux/plugins/tpm/tpm'
```

Then load it into the tmux that is running — `tmux source-file
~/.tmux.conf`, or start tmux afresh — and press `prefix I` (`C-b` then
Shift+I with tmux's own prefix) to fetch the plugins. `prefix U` updates.

### By hand

Clone the repository anywhere and add to the tmux config

```tmux
run-shell ~/path/to/tmux-tools/tmux-tools.tmux
```

then `tmux source-file ~/.tmux.conf` (or start tmux afresh). One tool alone:
each binds its own keys, so

```tmux
run-shell '~/path/to/tmux-tools/bin/tmux-dabbrev bind'
```

Set a tool's options (below) before the line that binds it.

### Try it

In a tmux pane, type the start of a word that is on the screen and press
`M-/` (Alt+/): it completes. `prefix C-j` then a character puts labels to
jump to. In copy mode (`prefix [`), `=` grows the selection. Tab, brackets and
quotes do more only in the agents named in `@dabbrev-tab-commands` and
`@electric-pair-commands`; in a shell they are as ever.
If `M-/` types a character instead, see [Terminal keys](#terminal-keys).

If nothing happens: `tmux list-keys | grep tmux-tools` should list the keys.
If it lists none, the config line was not read (source the config again) or
tmux-tools refused (it says why when tmux starts; `./install --check`).

### Choosing tools

```tmux
set -g @tmux-tools 'dabbrev link jump-click'    # unset: all of them; '' for none
```

`link` uses `dabbrev`'s idea of what a thing on screen is (an entity, below)
when `bin/tmux-dabbrev` is beside it, whether `dabbrev` is bound or not;
without it, `link` acts on links only.

## Keys and options

Each option is a tmux option, set with `set -g`. Defaults in brackets.

### Shared

| option | |
|---|---|
| `@tmux-tools-pairs` | the pairs of brackets and quotes, two characters each [``` ()[]{}""''`` ```]; e.g. ``` '()[]{}""''``<>' ```. electric-pair types them in pairs; dabbrev closes a completion typed after an opener with its pair, and puts `LEFT \|(` between one; expand-region takes the brackets among them (pairs of two different characters) as regions; slurp moves their ends |

### dabbrev

| key | does |
|---|---|
| `M-/` | the best completion; again, the next one; past the last, what was typed. After `` `code` ``, runs it: its output in place of it, `` `date +%F` `` → `2026-10-25` (below) |
| `Tab` (in the programs below) | the same first completion; again, the word that follows it on screen, and so on |
| `M-?` | take back the last press (a run's output too) |
| `M-$` | correct the spelling of the word before the cursor (`tihng` → `thing`), or of the nearest misspelled one further back on its row; again, or `M-/`, the next correction; past the last, the word as it was (below) |

| option | |
|---|---|
| `@dabbrev-key`, `@dabbrev-undo-key`, `@dabbrev-spell-key` | the keys [`M-/`, `M-?`, `M-$`] |
| `@dabbrev-tab-commands` | programs in which Tab completes, by `#{pane_current_command}`, each a regular expression for the whole name [`claude codex pi node agy gemini [0-9.]+`: Claude Code on macOS is named for its version]; `''` leaves Tab alone |
| `@dabbrev-order` | the order of words that rank alike [`middle`: nearest the middle of the screen]; also `frequent`, `cursor`, `top` |
| `@dabbrev-span-order` | the same for entities [`middle`] |
| `@dabbrev-entities` | what counts as one thing on screen [`coloured words camelcase capitalised`]: runs of text in a style of their own, the words in them and in a faint or grey line (`tmux` in a dim `Bash(tmux list-keys)`), CamelCase words, runs of Capitalised Words; `''` for none |
| `@dabbrev-entity-fallback` | `=word` with no entity starting so is text, its word completed as any (`=tm` → `=tmux`) [`text`]; `word`: the same without the `=` (`tmux`) |
| `@dabbrev-ruby-ranges` | `..` takes the end and `...` stops before it, as Ruby's ranges [on]; `off`: both take it |
| `@dabbrev-snippets` | the snippets file [`~/.config/tmux-dabbrev/snippets`] |
| `@dabbrev-sugars` | the sugar file [`~/.config/tmux-dabbrev/sugars`] |
| `@dabbrev-spaced-marks` | the marks whose argument may also be one space after them, as `^ The` or `\ some text` [none]; for marks that do not come before a space in ordinary text, such as `'^_\'` (with `-` `.` `=` `,`, prose like `- item` would be read as an operator) |
| `@dabbrev-eval-key` | the key that runs `` `code` `` [the same as `@dabbrev-key`, `M-/`]; another key is bound for it alone; `Tab`: Tab runs it |
| `@dabbrev-eval` | which `` `code` `` runs [`on`: any; with no engine named, `sh`]; `engines`: only with an engine named (`` `sh ls` ``); `off`: none |
| `@dabbrev-eval-timeout` | the seconds code may run [`5`]; then it is stopped, children and all |
| `@dabbrev-engines` | the engines file [`~/.config/tmux-dabbrev/engines`] |
| `@dabbrev-pipe-completion` | right after a completion (`_h` + Tab, then `\|(` + Tab), the pipe's LEFT is that completion, whole: `(hello world)` [on]; `off`: as anywhere else (below) |
| `@dabbrev-pipe-cursor` | where `LEFT \|(` leaves the cursor when the closer is after it already (electric-pair typed it): `(hello)\|` [`outside`]; `inside`: `(hello\|)` |
| `@dabbrev-sentence-stop` | `.The` takes the sentence with its `.` `!` `?` or `:` [off] |
| `@dabbrev-sentence-line-start` | where the input starts ends a sentence too, so that `One here \|.(` gives `(One here)` [on]; `off`: a `\|.` with no stop to go back past takes nothing |
| `@dabbrev-slash-open` | `on`: a completion that ends in `/` (a coloured `docs/`) ends there, without the space and not closed, as a folder does; typing on narrows it, and Tab completes what starts with it (`docs/design.md`) [off] |
| `@dabbrev-hints` | after each press, what `M-/` cycles to, in the status line: `M-/ 1/3: [docs/] · docs/design.md · docs/evidence/` [on: for 3 seconds]; a number: so many milliseconds; `off` |

Entities come before words. A completion after an opening quote or bracket
is closed with its pair (`"hel` → `"hello" `; the pairs of `@tmux-tools-pairs`),
unless the closer is after the cursor already, right after it or past spaces
(`"hel| "` → `"hello| "`), but not a quote that begins the next word.

### Spelling (dabbrev)

`M-$` checks the words left of the cursor on its row, the one the cursor is
in too, and corrects the last misspelled one; the text after it is typed
again, the cursor left where it was (after the word, when it was inside
it). Only words of letters (`it's`, each part of `well-known`), in quotes,
brackets or punctuation, are checked: not paths, identifiers, file names or
anything with a digit. The corrections are the checker's, in its order
(a word list's: one letter swapped, dropped, changed or added, then two),
and among them the words on screen it does not know (`dabbrev` for
`dabrev`), each before the checker's that are as far from the word or
farther; at most 8, and the hint shows them. After it, Tab completes
afresh.

| option | |
|---|---|
| `@dabbrev-spell-checker` | a command that speaks `ispell -a`, such as `aspell -a -l en_GB` or `hunspell -a -d en_GB`; `words`: the word list below [unset: `aspell -a`, else `hunspell -a`, the first installed, else the word list] |
| `@dabbrev-spell-words` | the word list, one a line [`/usr/share/dict/words`] |

A word list knows only the words it lists: macOS's (Webster's of 1934) has
few plurals or other inflections, so `things` is taken for a misspelling.
aspell is better (`brew install aspell`; `apt install aspell aspell-en`).

### link

In copy mode (copy-mode-vi), with nothing selected — as where `jump-click`
lands:

| key | does |
|---|---|
| `o`, `Enter` | open the link: a file or folder in `$VISUAL` (else `$EDITOR`, else vi) in a popup; another link with the opener |
| `y`, `p`, `r` | copy, paste, quote (`re: "…" -- `) the link's full target (a file link's path), or else the entity under the cursor |

With a selection they do what tmux does (`r` quotes it).

| option | |
|---|---|
| `@link-opener` | the command that opens web links [unset: `open`, else `xdg-open`]; `''`: none, the link is copied instead |

Claude Code shows a short path (`drafts/x.md`) for the file it links
(`file:///Users/me/notes/drafts/x.md`); `link` takes the full one.

### jump-click

| key | does |
|---|---|
| `prefix` then the key, a character, the label | jump there: a place the program's cursor can reach (red) moves that cursor (a click, or arrow keys); any other (blue) goes there in copy mode with a selection begun |

`^` as the character labels the start of each line. While selecting, a
second jump moves the selection's end. The back or forward key (below), in
place of the character, labels the places in the pane's history, the
nearest back first, then forward.

| option | |
|---|---|
| `@jump-click-key` | the key(s) after the prefix [`C-j`]; several separated by spaces |
| `@jump-click-back-key` | the key, without the prefix, that goes back through the places jumps went to, to where the first started [none] |
| `@jump-click-forward-key` | the key, without the prefix, that goes forward again, to where back came from [none] |
| `@jump-click-mark-keys` | other keys, without the prefix, that count as jumps, e.g. `C-a C-e` [none]: each notes where the cursor is, then goes on to the program as it is |

Each pane keeps a history of its jumps, as a browser does: where each
jump went, and where the first started. Back goes to where the last jump
went when the cursor has been moved since (typing there is not moving
it), else to where the one before
went, then the one before, and at the first, to where it started;
forward retraces them; a jump after back drops what was forward. Both move
the program's cursor the way a jump does. After a jump in copy mode, back
leaves copy mode. Each place is kept as a place in the input's text, as an
Emacs marker: its non-blank characters counted from the end away from the
cursor, so text typed at the cursor leaves it where it was (`Cmd+A`, text
typed at the start, back: the end of the line), and so do a newline typed,
the text wrapped anew, and the input moving (Claude Code's, as its box
grows or its transcript does). The history is the input's: when the
input's text is no longer mostly what it was (a new prompt, a shell's next
line), it is gone. Scrolling in copy mode moves nothing, and keeps it. A
respawned pane starts with none.

In jump-click's popup (the dimmed screen that waits for the character),
tmux passes on a key it knows by name (`M-g`, `C-M-g`), but not a user key
(`User1`), and tmux 3.4 not one with Shift and Ctrl or Alt (`C-M-S-g`): for
the history there, the back or forward key must be one it passes on
(Terminal keys, below).

A mark key must not be bound in tmux for anything else; it waits, a moment, for the cursor to move before the keys
after it go on, so the place is read from the text it left.

### expand-region

| key (copy mode) | does |
|---|---|
| `=` | grow the selection to the next larger region |
| `-` | shrink it back |

| option | |
|---|---|
| `@expand-region-expand-key`, `@expand-region-shrink-key` | the keys [`=`, `-`] |
| `@expand-region-rules` | a rules file [`~/.config/tmux-expand-region/rules`]; `tmux-expand-region rules` prints the rules in effect |

### electric-pair

In the programs below, without the prefix. tmux cannot see a program's
input, so it goes by what the screen shows either side of the cursor.

| key | does |
|---|---|
| an opener `(` `[` `{` | types the pair, the cursor between: `(\|)`, before a word too: `(\|)word`; not after `\` |
| a quote `"` `'` `` ` `` | the same, and not after a letter or digit either (`don't`) |
| an opener or quote whose other half is on the row already | types it alone: `\|hello world"` + `"` gives `"\|hello world"`, `\|hello)` + `(` gives `(\|hello)`; a quote when the row has an odd number of it (not escaped, nor an apostrophe), an opener when a closer after the cursor has no opener of its own; as Emacs' `electric-pair-preserve-balance`. Only the cursor's row is read, so a closer on another row is not seen |
| a closer, or a quote, with the same right after the cursor | steps over it |
| a closer right where dabbrev's Tab has just closed the completion with it | nothing, once: `(hel` + Tab gives `(hello) `, and a `)` typed out of habit is not a second |
| `BSpace` in an empty pair it typed | takes both |
| `Tab` with a closer right after the cursor | steps over it after a word: `(hello\|)` to `(hello)\|`; but after an operator, a snippet, a pipe, a path (`re: "=tm\|"`, `` `src/fo\|` ``) it completes, as dabbrev's Tab: `re: "tmux\|"`; elsewhere Tab does what it did (dabbrev's completion) |

| option | |
|---|---|
| `@tmux-tools-pairs` | the pairs (Shared, above) |
| `@electric-pair-commands` | programs it works in, as `@dabbrev-tab-commands` [the same]; `''` binds nothing |
| `@electric-pair-before-word` | `off`: an opener or quote before a letter or digit is typed alone, `(\|word`, for closing it by hand after the word [on: it pairs]; read at each press |
| `@electric-pair-tab` | `off`: Tab before a closer completes too [on: it steps over]; read at each press, so `tmux set -g @electric-pair-tab off` applies at once |

With Tab stepping over, `(hel|)` + Tab steps out rather than completing
`hel`; `M-/` completes it, or `(=hel|)` + Tab (an operator asks for a
completion). With it off, Tab completes there, ending against the closer,
`(hello|)`, and Tab again adds the next word; `)` steps out. Which it is,
after what, dabbrev decides (`tmux-dabbrev tab-step`), when the Tab
electric-pair binds around is dabbrev's; without dabbrev, Tab before a
closer steps over it. electric-pair binds Tab around whatever Tab was bound
to, so `tmux-tools.tmux` binds it after the other tools.

Typing stays quick: a closer, and Backspace but in an empty pair, are
decided by tmux itself, with no process (and an opener before a word, with
`@electric-pair-before-word` off); an opener or quote that may pair, or
Backspace in an empty pair, takes some 30–45 ms. Keys typed meanwhile
wait, in order. An opener or quote goes in before its closer is decided, so
keys typed just before it that the program has not shown yet do not mislead
it (`don't` typed fast).

### slurp

In the programs below, without the prefix, with the cursor inside a pair of
brackets or quotes (the innermost around it on its row), or on its opener, as
a block cursor shows `|"hello" world` (the cursor stays on the opener as it
moves):

| key | does |
|---|---|
| `C-)` | slurp forward: the closer moves past the next word, `(foo\|) bar` to `(foo\| bar)` |
| `C-(` | slurp backward: the opener moves before the word before, `foo (\|bar)` to `(foo \|bar)`; right after a pair, that pair: `hello""\|` to `"hello"\|`, and again for the word before that |
| `M-)` | barf forward: the closer moves before the last word, `(foo bar\|)` to `(foo) bar\|` |
| `M-(` | barf backward: the opener moves after the first word, `(foo bar\|)` to `foo (bar\|)` |

A word is a run of non-blanks, with a pair in it taken whole (`[a b]`); a
slurp stops at the end of the pair around (`(a "b\|" c)` slurps `c` and no
further), a barf leaves one word in. Punctuation at a word's end
(`. , ; : ! ? …`) is a step of its own forward: `(foo\|) bar, baz` slurps to
`(foo\| bar), baz`, then `(foo\| bar,) baz`; `(foo bar,)` barfs to
`(foo bar),`, then `(foo) bar,`. Backward it goes with its word. The cursor
stays on the character it was on.

| option | |
|---|---|
| `@tmux-tools-pairs` | the pairs (Shared, above) |
| `@slurp-commands` | programs it works in, as `@electric-pair-commands` [the same]; `''` binds nothing |
| `@slurp-keys`, `@slurp-barf-keys` | the keys, backward then forward [`C-( C-)`, `M-( M-)`]; `''` binds none |

tmux cannot see a program's input, so it reads the cursor's row and edits
it with keys: Left and Right to the end it moves, Backspace, the character
typed again, back to where the cursor was. It works on one row; before
changing anything it goes to both ends of the stretch it will change, and
when the cursor does not get there (the input begins or ends sooner, as
with a prompt before it or text on the next row), it goes back and leaves
the text as it was.

### scroll

A press scrolls as one turn of the wheel does. In copy mode it scrolls
that; in an app that has turned the mouse on (Claude Code, vim, htop) it
sends the app a wheel event; anywhere else, up enters copy mode and down
leaves it at the bottom. A key has no pointer, so the wheel turns at
`@scroll-at`: by default high in the pane, over an agent's transcript
rather than its input.

| option | |
|---|---|
| `@scroll-up-key` | the key, without the prefix, that scrolls up [`M-[`] |
| `@scroll-down-key` | the key that scrolls down [`M-]`] |
| `@scroll-lines` | lines a press scrolls in copy mode [5]; an app scrolls by its own wheel step |
| `@scroll-at` | where the wheel event is, a format giving `column;row` from 1 [the middle of the pane, a third of the way down] |

`ESC [` also begins the terminal's escape sequences. tmux tells them apart,
but over a slow link (ssh, mosh) one split at that point could be taken
for `M-[`.

### gloss

A click on a term, a word of the pane's vocabulary, opens a menu by it:

```
  ┌─Device──────────────────────────────────┐
  │ one of the person's machines, physical  │
  │ or virtual                              │
  ├─────────────────────────────────────────┤
  │ copy                                (y) │
  │ open                                (o) │
  └─────────────────────────────────────────┘
the Device runs here
```

It sits beside the row clicked, which stays in sight, with `open` next to
it: a click there opens the term (`@gloss-open`); `y` copies it; any other click,
Escape or `q` closes it. Near the top of the screen the menu goes below,
`open` first. With `@gloss-place under`, `open` is on the row clicked,
under the pointer, so that a second click in place opens the term; the
menu then hides some of the row. The click still reaches the program, as any click does; a
drag that starts on a term selects as ever. A double-click on a term opens
the menu rather than selecting the word (the menu's `copy` instead); on
any other word it is as it was.

The vocabulary is the pane's: a file found by walking up from the pane's
folder, `.glossary` unless `@gloss-file` names others, or the file
`@gloss-path` names, which may be set for a pane, window or session as
well as globally (`tmux set -p @gloss-path ~/dev/b/.glossary`). As it is,
a line a term, tab-separated: its name, a tab, its gloss; or its name alone,
a term with no gloss. A line starting `#` is a comment:

```
# NAME<tab>GLOSS
Device<tab>one of the person's machines, physical or virtual
NodeKind<tab>what a Node is:\n  core, or\n  #[fg=colour4]relay#[default]
Bare
```

In a gloss, `\n` is a line break, the spaces after it indenting the line
(kept where it wraps), `\t` a tab and `\\` a backslash; `#[...]` is a tmux
style (`#[fg=colour4]`, `#[bold]`, `#[italics]`, `#[default]` back), and any
other `#` shows as it is (`#{...}` and `#(...)` are not run). The menu shows
a gloss greyed, as tmux shows a menu's lines that are not actions; colours
too.

Any other file is read by `@gloss-command`, which prints a JSON object a
line: `{"name": "Device", "gloss": "...", "more": ["level: Devices"]}`, its
line breaks real ones (the `more` lines show under the gloss). Names are
single words, letters, digits and `_`, matched as written, case too, with
punctuation around them (`Device,`, `(Device)`); not `device` or `Devices`.

`@gloss-pattern` makes the words a regex matches terms too, with no gloss
unless the vocabulary has one: an extended regex for the word, without `^`
or `$`, e.g. `[A-Z][a-z]+([A-Z][a-z]+)+` for every WikiWord. It may be set
for a pane, window or session as well as globally, with or without a
vocabulary.

#### Kinds

A kind is a sort of thing a regex finds in a line, such as a session's id,
glossed when it is clicked by a command that says what it is now and what
can be done with it:

```
  ┌─claude · tmux-tools─────────────────────┐
  │ live, idle · started 3 Dec 09:12        │
  │ last active 11:40                       │
  │ recap: the kinds of gloss, tested       │
  ├─────────────────────────────────────────┤
  │ copy                                (y) │
  │ resume                              (r) │
  │ preview                             (p) │
  └─────────────────────────────────────────┘
resume 1c0ffee0-aaaa-4bbb-8ccc-0123456789ab
```

The kinds file (`@gloss-kinds`, `~/.config/tmux-gloss/kinds`), a kind a
line: its name, its regex, the command, separated by blanks (the regex has
none). `{}` in the command is the thing clicked, `{pane}` the pane:

```
# NAME   REGEX                                      COMMAND
session  [0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}  my-sessions gloss {}
session  [0-9a-f]{8}                                my-sessions gloss {}
uri      (sess://|hook://sess/)[A-Za-z0-9_./-]+     my-sessions gloss {}
```

The regex is matched in the whole line clicked, not in tmux's word (which
ends at `-`, `.` and `/`), so it may take any characters; tmux tests the
line with it as well, so it must be an extended regex that Python reads the
same way (no `\b`, `\d` or lookarounds). A thing is a match that is not
part of a longer word (`1c0ffee0` is not a short id inside a git hash), without
`.` `,` `;` `:` `!` `?` after it (`sess://a/b.` at a sentence's end). When
several cover the place clicked, the longest is taken (a whole id, not its
short beginning), whichever kind it is.

The command runs in the pane's folder and prints a JSON object, or nothing
when what it was given is not one of its things (no menu then):

```json
{"title": "claude · tmux-tools",
 "gloss": "live, idle · started 3 Dec 09:12\nlast active 11:40",
 "more": ["recap: the kinds of gloss, tested"],
 "actions": [{"label": "resume", "key": "r", "run": "my-sessions resume 1c0ffee0"},
             {"label": "preview", "key": "p", "popup": "my-sessions show 1c0ffee0 | less -R"}]}
```

`gloss` and `more` are as a command's vocabulary has them (real line
breaks, `#[...]` styles); the title is the thing itself when there is none.
A `run` action runs in the background, saying in the status line if it
fails; a `popup` action runs in a popup, a terminal of its own, for a
command that shows or asks something. Both run in the pane's folder. `copy`
(`y`) copies the thing. The menu waits for the command, up to 10 seconds,
so a slow one is felt at each click.

| option | |
|---|---|
| `@gloss-file` | the names of a vocabulary's file, looked for in the pane's folder and up [`.glossary`]; several separated by spaces, the first found in a folder taken |
| `@gloss-path` | a vocabulary's file, instead of the one found [unset] |
| `@gloss-dir-command` | a command that prints the folder a pane works in, `{pane}` its id, for a program that works elsewhere than the pane's folder (an agent in a git worktree); printing nothing, the pane's folder [unset] |
| `@gloss-command` | the command that reads one, `{}` the file [unset: the lines above] |
| `@gloss-pattern` | a regex: the words it matches are terms too [unset] |
| `@gloss-open` | the command `open` runs, `{name}` the term, `{}` its vocabulary's file, e.g. `open "http://127.0.0.1:8765/?concept={name}"` [unset: no `open`] |
| `@gloss-width` | where the gloss wraps [`60`] |
| `@gloss-place` | where the menu is: `beside` the row clicked, or `under` the pointer, `open` on the row [`beside`] |
| `@gloss-kinds` | the kinds file [`~/.config/tmux-gloss/kinds`] |
| `@gloss-style`, `@gloss-border-style` | the menu's style and its border's, e.g. `bg=terminal,fg=terminal` for the terminal's own colours (`default` keeps `menu-style`'s); tmux 3.4 on [unset: tmux's `menu-style`, `menu-border-style`] |

tmux tells a click on a term from any other itself, from a regex of the
pane's terms and `@gloss-pattern` (the pane option `@gloss-match`), so
other clicks cost nothing; it is made when a pane gets the focus, is split or
opened, and again when its file changes; after changing
`@gloss-pattern` or `@gloss-path`, `tmux-gloss refresh PANE` makes it at
once (otherwise the pane's next focus does). A click on a kind's thing
is told by the line's matching `@gloss-kind-match`, the kinds' regexes
together, made when tmux-gloss binds and when a pane is refreshed; a click
elsewhere on such a line runs `tmux-gloss` only to find nothing there. A vocabulary read by a command is kept, under
`~/.cache/tmux-gloss/`, until its file or the command changes.

### quote-reply

| option | |
|---|---|
| `@quote-reply-key` | the key after the prefix that pastes the newest copy as `re: "…" -- ` [none] |

## Personalising

### Snippets (dabbrev)

`,name` + Tab types the snippet; `,n` + `M-/` cycles those starting `n`, `,`
alone all of them. The file (`@dabbrev-snippets`), one a line:

```
# NAME  TEXT
re      re: "|" --\s
sig     Best,\nAda
```

`|` is where the cursor goes, `\n` a line break (pasted, so the program does
not take it as Enter), `\s` a space (for a trailing one), `\|` and `\\` a bar
and a backslash. Names are letters, digits and `_`. The file is read at each
`,name` completion, so edits apply at once.

### Running code (dabbrev)

`` `code` `` + `M-/` runs the code and puts what it prints in place of it,
backticks and all, the line breaks at its end left out (several lines go
in as a paste, not as Enter). Before the closing backtick, where electric-pair
leaves the cursor, `M-/` completes as anywhere: Tab or the backtick steps past
it, and `M-/` there runs the code. The first word may name an
engine, which runs the rest: `` `py 2**10` `` → `1024`, `` `js 1+2` `` → `3`;
with none named, `sh` runs it all (`@dabbrev-eval`). It runs in the pane's
folder, wherever tmux runs (inside the container, in ppi). On a failure the
code stays and the error shows in the status line; `M-?` or `M-/` again
takes a result back (not what the code did).

Built in: `sh` (`sh -c {}`), `js` (`node -p {}`), `py` (python3, `eval` of
the code, printed). The file (`@dabbrev-engines`) adds to them or replaces
them, one a line; `{}` is the code as one argument, without it the code goes
to the command's stdin:

```
# NAME  COMMAND
rb      ruby -e "p eval(ARGV[0])" {}
bc      bc -l
```

Code in a prompt is easy to run by accident: `M-/` right after a code
span (`` `git push --force` ``) runs it. `@dabbrev-eval engines` runs only spans
that name their engine. Only the cursor's row is read, so code must be on
one row.

### Sugar (dabbrev)

A mark of your own that stands for an operator, `%` its argument. Built in:
`_` is `^%..$` (the row that starts so). The file (`@dabbrev-sugars`):

```
# MARK  WHAT IT STANDS FOR
§       ^%..$$
```

A mark is one character that is not a letter, digit or one of `^ - . = , \ #`.

### Regions (expand-region)

The rules file (`@expand-region-rules`) adds to or replaces the built-in
rules, one a line:

```
# NAME  regex  PATTERN      each match a region (and each named group in it)
ticket  regex  [A-Z]+-\d+
-email                      drop the rule called email
```

## dabbrev's language

What is typed before the cursor is read for operators; with none, the last
word is completed from the screen. An operator's mark counts after anything
but a letter or digit (a space, a quote, a bracket, `/`), and its argument
touches it (or is one space after it, for the marks in
`@dabbrev-spaced-marks`). The same holds for `,name` and `\text`.

| typed | Tab gives |
|---|---|
| `wor` | a word on screen starting so; Tab again, the words after it |
| `^The oth` | the words at a line's start (`^#`, `^*` for headings and org items) |
| `_The oth` | the whole row that starts so |
| `-Which` | the whole list item that starts so |
| `.The` | the whole sentence that starts so (to `.` `!` `?` or `:`, without it: `@dabbrev-sentence-stop`) |
| `=Does` | an entity that starts so (`=` gives the longer first) |
| `2.` | the list item numbered 2 |
| `keep them ..cons` | from where `keep them` is on screen up to and with `consumes` |
| `^T..$$` | from a line starting `T` to the end of its block (a blank line) |
| `-F....` | from a list item starting `F` to the end of its sentence, without the full stop |
| `,re` | the snippet `re` |
| `_Sn \| ,re` | the row starting `Sn`, put in the snippet `re` |
| `hello \|(` | `(hello)`: between the pair, for each of `@tmux-tools-pairs` |
| `hello big world \|2(` | `hello (big world)`: a scope after the `\|` says how far back |

Ends after `..` (with the end) or `...` (up to it): a word, `$` (the line's
end), `$$` (the block's), `.` (the sentence's), `?`, `!`, `^Wh` (the next line
starting `Wh`), `-Wh` or `-` (the next list item).

Several in one press make a chain, joined by what you type between them
(spaces and `, ; :`): `1., 2.` gives both items with `, ` between; `,re=Does`
puts the entity in the snippet's quotes. `\text` is text as it is, up to the
next operator. All but the last take a one-word argument; a word of plain text
between them ends the chain.

`LEFT | ,name` puts LEFT into the snippet `name`, where its `|` is (with
none, at its end), the cursor after it all: `Snapshot | ,re` gives
`re: "Snapshot" -- `. LEFT is the operator or chain right before the `|`,
expanded (`^Sn | ,re`, `1. 2. | ,re`; `M-/` cycles it), or a `\text` (words
and all), or else the one word before the `|`, as typed. But right after a
completion it is the completion, whole, with the quotes or brackets it was
closed in (`@dabbrev-pipe-completion`).

`LEFT |(` puts LEFT between a pair the same way: `hello |(` gives `(hello)`,
`_Sn |"` the row in quotes, for each of `@tmux-tools-pairs`, the cursor
after the closer. When the closer is already after the cursor (electric-pair
typed it with the opener), the text ends against it and the cursor goes over
it, outside the pair; with `@dabbrev-pipe-cursor` `inside`, it stays before
it, so typing the closer steps over it.

A scope between the `|` and what follows it says how far back LEFT goes,
LEFT then being the text as typed; a count before the unit takes that many:

| after the `\|` | LEFT is |
|---|---|
| `3` | the last 3 words: blank to blank, a pair within one taken whole |
| `.`, `2.` | back to the start of the sentence, of the last 2 (past a `.` `!` `?` or `:` and a blank; one just ended counts); with none in the input, where the input starts, as `^` (`@dabbrev-sentence-line-start`) |
| `-` | the list item the input starts with, after its `-` `*` `+` or `1.` |
| `^` | back to where the input starts |

`hello big world |2(` gives `hello (big world)`, `One. Two more |.(` gives
`One. (Two more)`, `say hello |^"` gives `"say hello"`, and `| ,name` takes
one too (`|2 ,re`). Only the cursor's row is read. Where the input starts
(after `❯ ` in a prompt) only the program knows: when a scope gets back
to the row's first non-blank, its cursor is moved left as far as it goes,
and back, to find out.

An operator with nothing on screen to match is text: its word completes as
any (`^Howitzer`). `M-/` cycles the last operator's matches; `M-?` takes the
press back.

To see how something is read and what each part would take:

```
tmux-dabbrev explain '1., -Wh' [PANE]
```

## Terminal keys

The keys reach tmux only as the terminal sends them.

- for the keys with Alt (`M-/`, `M-[`, …): a terminal that sends Alt as Esc,
  as most on Linux do; on macOS, Option does so only when set to (in
  Ghostty `macos-option-as-alt`, or the keybinds that follow)
- for `dabbrev`'s `M-/`, `M-?` and `M-$`: a terminal that sends them. In Ghostty, to
  have Cmd+/ and Cmd+Shift+/ do it:

  ```
  keybind = cmd+/=text:\x1b/
  keybind = cmd+shift+/=text:\x1b?
  ```
- for `slurp`'s `C-(` and `C-)`: a terminal that sends them (as CSI u:
  Ghostty, kitty, WezTerm). In Ghostty, to slurp with Cmd+( and Cmd+) and
  barf with Option+( and Option+):

  ```
  keybind = cmd+shift+9=text:\x1b[40;5u
  keybind = cmd+shift+0=text:\x1b[41;5u
  keybind = alt+shift+9=text:\x1b(
  keybind = alt+shift+0=text:\x1b)
  ```

  Option+$ types `›` on macOS unless Option is Alt (`macos-option-as-alt`,
  which takes Option's other characters away too); to have it send `M-$`
  alone:

  ```
  keybind = opt+shift+4=text:\x1b$
  ```

- for `jump-click`'s back and forward keys: any keys the terminal sends,
  named in `@jump-click-back-key` and `@jump-click-forward-key`. To use
  them in jump-click's popup too, they must be keys tmux knows by name,
  without Shift (above). In Ghostty, for Cmd+Shift+G and Cmd+G as `C-M-b`
  (b: back) and `C-M-g` (CSI u):

  ```
  keybind = cmd+shift+g=csi:98;7u
  keybind = cmd+g=csi:103;7u
  ```

  ```
  set -g @jump-click-back-key C-M-b
  set -g @jump-click-forward-key C-M-g
  ```

- for `scroll`'s `M-[` and `M-]`: a terminal that sends them. On macOS,
  Option+[ types `“` unless Option is Alt; in Ghostty, to scroll with
  Cmd+[ and Cmd+] (which take Ghostty's own split switching):

  ```
  keybind = super+bracket_left=text:\x1b[
  keybind = super+bracket_right=text:\x1b]
  ```

## Tests

```
bash tests/dabbrev-logic.test.sh   # the language, no tmux: a second
bash tests/dabbrev.test.sh         # typing into a real pane: minutes
bash tests/link.test.sh
bash tests/jump-click.test.sh
bash tests/expand-region.test.sh
bash tests/electric-pair.test.sh
bash tests/slurp.test.sh
bash tests/scroll.test.sh
bash tests/gloss.test.sh
bash tests/entry.test.sh           # tmux-tools.tmux
bash tests/install.test.sh         # ./install
```

Each runs its own scratch tmux server and touches nothing of yours.

## Licence

MIT — see LICENSE.
