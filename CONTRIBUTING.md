# Contributing

Thanks for helping. Run what CI runs before opening a pull request (Elixir 1.20 or later):

```sh
mix deps.get
mix format --check-formatted
mix compile --warnings-as-errors
mix test
mix credo --strict
MIX_ENV=dev mix docs --warnings-as-errors
```

Every commit and pull request is reviewed by CI before it merges. Pull requests may only
merge when every required check is green.
