<!-- BEGIN ground-rules (last updated: 2026-11-29) -->

# Agentic Coding Context

## Table of Contents

- [About this section](#about-this-section)
- [Installing or updating](#installing-or-updating)
- [Before coding](#before-coding)
- [Writing code](#writing-code)
- [Finishing up](#finishing-up)
- [Replies](#replies)
- [Markdown](#markdown)

## About this section

These are ground rules for how to work, shared across repos.
The latest version lives at https://github.com/theowiik/agents.md.
Everything between the `BEGIN ground-rules` and `END ground-rules` markers belongs to it.
Repo-specific rules elsewhere in this file take priority over these.

## Installing or updating

Only do this when asked to.

If you have a shell, run this from the repo root instead of doing steps 1 to 3 by hand.
It copies the text without it passing through you, so it stays byte identical.

```sh
url=https://raw.githubusercontent.com/theowiik/agents.md/main/AGENTS.md
block=$(mktemp)
curl -fsSL "$url" | sed -n '/^<!-- BEGIN ground-rules/,/^<!-- END ground-rules -->$/p' > "$block"
if [ ! -s "$block" ]; then
  echo "Could not fetch the ground rules."
elif grep -q '^<!-- BEGIN ground-rules' AGENTS.md 2>/dev/null; then
  awk -v block="$block" '
    /^<!-- BEGIN ground-rules/ { while ((getline line < block) > 0) print line; skip = 1; next }
    /^<!-- END ground-rules -->$/ { skip = 0; next }
    !skip
  ' AGENTS.md > AGENTS.md.tmp && mv AGENTS.md.tmp AGENTS.md
elif [ -f AGENTS.md ]; then
  { cat "$block"; echo; cat AGENTS.md; } > AGENTS.md.tmp && mv AGENTS.md.tmp AGENTS.md
else
  cp "$block" AGENTS.md
fi
rm -f "$block"
```

1. Fetch https://raw.githubusercontent.com/theowiik/agents.md/main/AGENTS.md.
2. Take everything from the `BEGIN ground-rules` line to the `END ground-rules` line, including both lines.
   Copy it exactly, byte for byte.
   Don't reformat, translate, or change anything in it.
3. In the current repo's root:
   - If there is no `AGENTS.md`, create it with that text.
   - If `AGENTS.md` already has the markers, replace the text between them, including the marker lines.
   - If `AGENTS.md` exists without the markers, add the text at the top and keep everything else unchanged.
4. Don't change anything outside the markers, except in step 5.
5. If this is the first install (the markers were not there before), ask the user if they want existing docs converted to follow these rules.
   This includes the rest of `AGENTS.md` and other Markdown files in the repo, but never the text inside the markers.
   Only convert if they say yes, and only change formatting and language, not meaning.

## Before coding

- If something is unclear, ask instead of guessing.

## Writing code

- Only modify what was requested, don't "fix" or "improve" other stuff.
- Write the simplest code that solves the problem, with no extra features or abstractions "for later".
- Match the existing code style and conventions.
- Don't add dependencies without asking.
- Write code and documentation in English, unless told otherwise.

## Finishing up

- Check that your work actually works (run tests, build, or linter) before saying it's done.
- Don't commit, push, or delete things unless asked.

## Replies

- Keep replies simple and short.

## Markdown

- Use semantic line breaks in Markdown files: one sentence or thought per line.

<!-- END ground-rules -->

# This repo

## Public repo

- This repo is public, so never commit or push sensitive information.
  That means passwords, tokens, private keys, credentials files and personal details.
- Keep secrets in root-only files on the machine and only reference their path, like `station/nas.nix` does.

## Docs

- Start with `docs/src/layout.md`: the docs in `docs/src/` describe the repo.
- Keep docs (`README.md`, `docs/src/`) short and to the point: tables and commands, not prose.
- No "my setup" wording and no hardware specs.
- Never name the smiley; it's just "the smiley".
- Keep the docs up to date: when a change affects anything they describe, update them in the same change.
