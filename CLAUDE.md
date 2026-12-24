@AGENTS.md

# Pirate RPG

Original draft swashbuckling RPG. Godot 4.8, landscape 1280×720, Compatibility, touch first. See docs/HANDOFF.md for exact checkpoint, gates and next work. Start with AGENTS.md. Keep the independent comparison blind.

## Claude-only notes
- `.claude/settings.json` runs `.claude/hooks/guard.py` before every Bash/Write/Edit call. A blocked
  call comes back with the reason; fix the cause, don't work around it.
- In that hook `--force-with-lease` is allowed; the Git pre-push hook still blocks any push that
  rewrites the remote branch, so plan on merging, not rewriting.
- Commit and push in separate Bash calls: a commit and push in one line is checked before the commit exists.
