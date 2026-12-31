# Contributing

Thanks for helping. Run what CI runs before opening a pull request (Elixir 1.20 or later):

```sh
mix deps.get
mix format --check-formatted
scripts/check-usage-rules
mix compile --warnings-as-errors
mix test
mix credo --strict
MIX_ENV=dev mix docs --warnings-as-errors
```

`scripts/check-usage-rules` fails when `usage-rules.md` names a module or task that does not exist, or when a change to
what `lib/` offers its callers (functions, options, actions, tasks) leaves the rules as they were. Update the rules in
the same pull request. Only when callers need no new rule, end the commit message with `Usage-rules: unchanged, <why>`.

Every commit and pull request is reviewed by CI before it merges. Pull requests may only
merge when every required check is green.
