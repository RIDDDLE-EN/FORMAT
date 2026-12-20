# Changelog

## 0.1.1

- Use declared regex field names as filenames with `--fields`; retain positional
  `field_N` names for unnamed expressions.
- Support YAML-style `name:` declarations with the regex on a more-indented next
  line, including blank lines and comments between the declaration and value.
- Reject duplicate explicit names and collisions with generated `field_N` names.
- Highlight field names and separators in Vim, and mark every duplicate
  declaration as an error with live updates while editing.
- Expand CLI, Vim, and Debian package integration tests and update the user guide
  and manual examples.
