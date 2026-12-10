# AshOperationsGithub

GitHub's declared operations for [`AshOperations`](https://github.com/lukegalea/ash_operations):
the REST API's OpenAPI document vendored and pinned by sha-256, the provider's only HTTP
transport, and a resource macro that injects the declarations.

## Installation

```elixir
def deps do
  [
    {:ash_operations_github, github: "lukegalea/ash_operations_github"}
  ]
end
```

The package's `priv/vendor/github/openapi.json` is the GitHub REST API descriptions build at
commit `9fa2dcfc65b70d865e03c3b78d9a188d1cba4230` of `github/rest-api-description`
(2026-12-09, the `main` descriptions build that carries the rulesets), pinned by sha-256.
To re-pin: replace the file, read the diff against these declarations, and move
`spec_sha256` in the same change.

## License

MIT. See [LICENSE](https://github.com/lukegalea/ash_operations_github/blob/main/LICENSE).
