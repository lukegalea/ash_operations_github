# AshOperationsGithub

<!-- package-card:overview:start -->

Read a GitHub repository's rulesets, branch protection, issues, pull requests and checks from an Ash resource, through AshOperations.

- **Status:** early. Five read operations, and thirteen more on request; git only, nothing tagged.
- **On the [spectrum](https://github.com/lukegalea/ash_enterprise/blob/main/docs/manifesto/08-models-observe-declarations-decide.md#the-spectrum):** a schema or a type. Each operation is declared and checked against a pinned copy of GitHub's API description when you compile.
- **Where it fits:** [the domain map](https://github.com/lukegalea/ash_enterprise/blob/main/docs/DOMAIN-MAP.md).

<!-- package-card:overview:end -->

## The idea in thirty seconds

One macro adds five GitHub reads to a resource of yours:

```elixir
defmodule MyApp.Compliance.GithubApi do
  use Ash.Resource,
    domain: MyApp.Compliance,
    data_layer: Ash.DataLayer.Simple,
    validate_domain_inclusion?: false,
    extensions: [AshOperations]

  resource do
    require_primary_key? false
  end

  use AshOperationsGithub.Api, transport: AshOperationsGithub.Transport
end
```

Give the transport a token at runtime, for example in `config/runtime.exs`:

```elixir
config :ash_operations_github, AshOperationsGithub.Transport,
  token: System.get_env("GITHUB_TOKEN")
```

Then call an operation. Your resource's policies and actor apply, and the call must say that it is live:

```elixir
{:ok, repository} =
  MyApp.Compliance.GithubApi.get_repository(%{owner: "example-org", repo: "site"},
    actor: actor,
    context: %{execution_context: :live}
  )
```

Without a token the call fails with reason `:not_configured` and nothing is sent. `:api` defaults to
`https://api.github.com`.

| Operation | What it reads |
|---|---|
| `get_repository` | One repository, for its default branch |
| `list_branch_rules` | The rules every ruleset applies to one branch |
| `get_repository_ruleset` | One repository ruleset, for its bypass actors |
| `get_organization_ruleset` | One organisation ruleset, for its bypass actors |
| `get_branch_protection` | A branch's classic branch protection (`404` means there is none) |

Add `work: true` to the `use` line for thirteen more, over issues, pull requests and checks:

| Operation | What it reads |
|---|---|
| `list_issues`, `get_issue` | Issues. The list has pull requests too: those entries have a `"pull_request"` key |
| `list_issue_comments`, `list_issue_events` | An issue's comments, and what happened to it |
| `list_labels` | A repository's labels |
| `list_pull_requests`, `get_pull_request` | Pull requests |
| `list_pull_request_files` | The files a pull request changes. GitHub lists at most 3,000: compare with the pull request's `changed_files` |
| `list_pull_request_reviews`, `list_pull_request_review_comments` | A pull request's reviews, and the comments on its lines |
| `get_branch` | One branch: its head, and the checks it requires, without administration access |
| `list_check_runs_for_ref`, `get_combined_status_for_ref` | A commit's check runs, and its older commit statuses |

The lists take `per_page` (at most 100) and `page`. Ask for the next page until one comes back with fewer
than `per_page` entries.

## Installation

Not on Hex, and there is no tagged release. As a git dependency:

```elixir
def deps do
  [
    {:ash_operations_github, github: "lukegalea/ash_operations_github", ref: "8f9430ac12f485c0b7ede6ca543da7a6ff007adf"}
  ]
end
```

It needs Elixir 1.20 or later; CI runs OTP 27 and 28. It pins `ash_operations` to one commit with `override: true`.
If your application declares `ash_operations` itself, put `override: true` on your entry.

## Works with

<!-- package-card:works-with:start -->

| With | You get | How it arrives | Where they join |
|---|---|---|---|
| `ash_operations` | The action, the retry table, typed errors and telemetry behind each operation. | required dependency | [code](lib/ash_operations_github/api.ex) |
| `ash_compliance` | Branch protection and ruleset readings collected as compliance evidence. | joined by the host, or by the other package | [code](lib/ash_operations_github/api.ex) |

<!-- package-card:works-with:end -->

## What it adds

<!-- package-card:surfaces:start -->

| Surface | Kind |
|---|---|
| [`use AshOperationsGithub.Api`](lib/ash_operations_github/api.ex) | macro: five read operations on your resource, thirteen more with `work: true` |
| [`AshOperationsGithub.Transport`](lib/ash_operations_github/transport.ex) | the HTTP client, with a runtime token |
| [`priv/vendor/github/openapi.json`](priv/vendor/github/openapi.json) | GitHub's API description, pinned by sha-256 |

<!-- package-card:surfaces:end -->

## See it working

<!-- package-card:journeys:start -->

A worked example that CI runs: [`test/transport_test.exs`](test/transport_test.exs).

<!-- package-card:journeys:end -->

## What it does not do

<!-- package-card:limits:start -->

- Reads only, and only the ones listed. It declares no write.
- It returns GitHub's decoded JSON answer as it is. Judging it is your code, or `ash_compliance`'s.
- It handles a bearer token you supply. It does not create or refresh GitHub App tokens.
- `list_branch_rules` declares no paging parameters, so it returns GitHub's first page only. The issue, pull request and check lists do, but `Link` headers are not returned.
- The vendored description is a fixed copy. Re-pinning it is a deliberate change.

<!-- package-card:limits:end -->

## Guides

- [Usage rules](usage-rules.md): how to declare the operations and configure the token.
- [The vendored API description](https://github.com/lukegalea/ash_operations_github/blob/main/priv/vendor/github/README.md): where it came from and how to re-pin it.
- [Changelog](CHANGELOG.md).

## Development

See [CONTRIBUTING.md](https://github.com/lukegalea/ash_operations_github/blob/main/CONTRIBUTING.md) for the checks CI runs, and [SECURITY.md](https://github.com/lukegalea/ash_operations_github/blob/main/SECURITY.md) to
report a problem.

## Licence

MIT. See [LICENSE](https://github.com/lukegalea/ash_operations_github/blob/main/LICENSE). The vendored `priv/vendor/github/openapi.json` is GitHub's REST API
description, which GitHub publishes under the MIT licence.
