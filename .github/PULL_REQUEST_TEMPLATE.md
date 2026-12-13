<!--
Thanks for the PR. Couple of quick checks:

- One change per PR. Bundle a refactor with the bug fix it enables.
- `make check && make test` is green.
- If you added or changed a script verb, `src/script.kn` usage text and
  the dispatcher stay in sync.

Drop the comment markers and fill in the sections below.
-->

## Summary

What changed and why.

## How to verify

- [ ] `make check` and `make test` pass.
- [ ] End-to-end check on a real board (`route` / `drc` / `pack` / `render-png`).

## Notes for reviewers

Anything tricky, anything you want a second opinion on, anything you
deferred.
