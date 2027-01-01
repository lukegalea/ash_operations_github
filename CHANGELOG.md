# Changelog

## Unreleased

- `work: true` adds thirteen reads of issues, comments, labels, pull requests and their files, reviews, branches
  and checks. Without it a resource has the same five as before.
- Five GitHub read operations, injected by `use AshOperationsGithub.Api`: `get_repository`, `list_branch_rules`,
  `get_repository_ruleset`, `get_organization_ruleset` and `get_branch_protection`.
- `AshOperationsGithub.Transport`: the HTTP client, with the token read from the application's configuration on
  every call.
- GitHub's REST API description vendored under `priv/vendor/github/` and pinned by sha-256.
