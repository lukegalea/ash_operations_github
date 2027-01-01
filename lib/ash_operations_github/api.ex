defmodule AshOperationsGithub.Api do
  @moduledoc """
  GitHub's declared operations, injected into a host resource as one
  `operations do ... end` block: one generic action and one code interface per
  operation, against the OpenAPI document vendored and pinned by sha-256 in this
  package (`priv/vendor/github/openapi.json`).

  The host declares the resource, its data layer, its domain and its policies; the
  macro adds the declarations. The host's `use Ash.Resource` must list
  `extensions: [AshOperations]`:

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

  | Operation | What it reads |
  |---|---|
  | `get_repository` | One repository, for its default branch |
  | `list_branch_rules` | The rules every ruleset applies to one branch |
  | `get_repository_ruleset` | One repository ruleset, for its bypass actors |
  | `get_organization_ruleset` | One organisation ruleset, for its bypass actors |
  | `get_branch_protection` | A branch's classic branch protection (`404`: none) |

  ## Issues, pull requests and checks

  `use AshOperationsGithub.Api, transport: AshOperationsGithub.Transport, work: true` adds these.
  They are opt-in, so a resource declared for settings alone gains no wider reach on an upgrade.

  | Operation | What it reads |
  |---|---|
  | `list_issues` | Issues, and pull requests too: those entries have a `"pull_request"` key |
  | `get_issue` | One issue |
  | `list_issue_comments` | The comments on an issue, or on a pull request's conversation |
  | `list_issue_events` | What happened to an issue: labels, state, assignees |
  | `list_labels` | A repository's labels |
  | `list_pull_requests` | Pull requests |
  | `get_pull_request` | One pull request |
  | `list_pull_request_files` | The files a pull request changes: at most 3,000, whatever the page |
  | `list_pull_request_reviews` | The reviews of a pull request |
  | `list_pull_request_review_comments` | The comments on a pull request's lines |
  | `get_branch` | One branch: its head, and the checks it requires, without administration access |
  | `list_check_runs_for_ref` | The check runs of a commit, branch or tag |
  | `get_combined_status_for_ref` | The older commit statuses, combined |

  Each list takes `per_page` (at most 100; GitHub's own default is 30) and `page`. The answer is
  the decoded body alone, without GitHub's `Link` header: ask for the next page until one comes
  back with fewer than `per_page` entries.

  Reads only. Every operation is a `get` and so idempotent: a 5xx or a timeout retries
  inside the transport, and a `429` honours `Retry-After` (`AshOperations.Retry`). No
  parameter carries a credential: the token belongs to the transport, a runtime secret
  read on every call.

  To re-pin the vendored spec: replace `priv/vendor/github/openapi.json`, review the
  diff against these declarations, and move `spec_sha256` in the same change.
  """

  @spec_sha256 "3569161757f7f0d7d106438b17f07e118885349f0311cf608a287dacae69fd98"

  defmacro __using__(opts) do
    transport = Keyword.fetch!(opts, :transport)
    work = if work?(opts), do: work_operations()

    quote location: :keep do
      operations do
        provider :github
        transport unquote(transport)
        spec {:priv, :ash_operations_github, "vendor/github/openapi.json"}
        spec_sha256 unquote(@spec_sha256)

        operation :get_repository, :get, "/repos/{owner}/{repo}" do
          description "One repository, for its default branch."
          param :owner, :string, in: :path
          param :repo, :string, in: :path
        end

        operation :list_branch_rules, :get, "/repos/{owner}/{repo}/rules/branches/{branch}" do
          description "The rules every ruleset applies to one branch."
          param :owner, :string, in: :path
          param :repo, :string, in: :path
          param :branch, :string, in: :path
        end

        operation :get_repository_ruleset, :get, "/repos/{owner}/{repo}/rulesets/{ruleset_id}" do
          description "One repository ruleset, for its bypass actors and enforcement."
          param :owner, :string, in: :path
          param :repo, :string, in: :path
          param :ruleset_id, :integer, in: :path
        end

        operation :get_organization_ruleset, :get, "/orgs/{org}/rulesets/{ruleset_id}" do
          description "One organisation ruleset, for its bypass actors and enforcement."
          param :org, :string, in: :path
          param :ruleset_id, :integer, in: :path
        end

        operation :get_branch_protection,
                  :get,
                  "/repos/{owner}/{repo}/branches/{branch}/protection" do
          description "One branch's classic branch protection; `404` means there is none."
          param :owner, :string, in: :path
          param :repo, :string, in: :path
          param :branch, :string, in: :path
        end

        unquote(work)
      end
    end
  end

  defp work?(opts) do
    case Keyword.get(opts, :work, false) do
      work? when is_boolean(work?) -> work?
      other -> raise ArgumentError, "work: must be true or false, got: #{Macro.to_string(other)}"
    end
  end

  defp work_operations do
    quote location: :keep do
      operation :list_issues, :get, "/repos/{owner}/{repo}/issues" do
        description "Issues and pull requests; a pull request has a `pull_request` key."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :state, :atom, constraints: [one_of: [:open, :closed, :all]]
        param :labels, {:array, :string}, explode: false
        param :sort, :atom, constraints: [one_of: [:created, :updated, :comments]]
        param :direction, :atom, constraints: [one_of: [:asc, :desc]]
        param :since, :utc_datetime
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :get_issue, :get, "/repos/{owner}/{repo}/issues/{issue_number}" do
        description "One issue."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :issue_number, :integer, in: :path
      end

      operation :list_issue_comments,
                :get,
                "/repos/{owner}/{repo}/issues/{issue_number}/comments" do
        description "The comments on an issue, or on a pull request's conversation."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :issue_number, :integer, in: :path
        param :since, :utc_datetime
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :list_issue_events, :get, "/repos/{owner}/{repo}/issues/{issue_number}/events" do
        description "What happened to an issue: labels, state, assignees."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :issue_number, :integer, in: :path
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :list_labels, :get, "/repos/{owner}/{repo}/labels" do
        description "A repository's labels."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :list_pull_requests, :get, "/repos/{owner}/{repo}/pulls" do
        description "Pull requests."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :state, :atom, constraints: [one_of: [:open, :closed, :all]]
        param :head, :string
        param :base, :string

        param :sort, :atom,
          constraints: [one_of: [:created, :updated, :popularity, :"long-running"]]

        param :direction, :atom, constraints: [one_of: [:asc, :desc]]
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :get_pull_request, :get, "/repos/{owner}/{repo}/pulls/{pull_number}" do
        description "One pull request."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :pull_number, :integer, in: :path
      end

      operation :list_pull_request_files,
                :get,
                "/repos/{owner}/{repo}/pulls/{pull_number}/files" do
        description "The files a pull request changes; GitHub lists at most 3,000."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :pull_number, :integer, in: :path
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :list_pull_request_reviews,
                :get,
                "/repos/{owner}/{repo}/pulls/{pull_number}/reviews" do
        description "The reviews of a pull request."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :pull_number, :integer, in: :path
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :list_pull_request_review_comments,
                :get,
                "/repos/{owner}/{repo}/pulls/{pull_number}/comments" do
        description "The comments on a pull request's lines."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :pull_number, :integer, in: :path
        param :sort, :atom, constraints: [one_of: [:created, :updated]]
        param :direction, :atom, constraints: [one_of: [:asc, :desc]]
        param :since, :utc_datetime
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :get_branch, :get, "/repos/{owner}/{repo}/branches/{branch}" do
        description "One branch: its head commit and the checks its protection requires."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :branch, :string, in: :path
      end

      operation :list_check_runs_for_ref,
                :get,
                "/repos/{owner}/{repo}/commits/{ref}/check-runs" do
        description "The check runs of a commit, branch or tag."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :ref, :string, in: :path
        param :check_name, :string
        param :status, :atom, constraints: [one_of: [:queued, :in_progress, :completed]]
        param :filter, :atom, constraints: [one_of: [:latest, :all]]
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end

      operation :get_combined_status_for_ref,
                :get,
                "/repos/{owner}/{repo}/commits/{ref}/status" do
        description "The older commit statuses of a commit, branch or tag, combined."
        param :owner, :string, in: :path
        param :repo, :string, in: :path
        param :ref, :string, in: :path
        param :per_page, :integer, constraints: [min: 1, max: 100]
        param :page, :integer, constraints: [min: 1]
      end
    end
  end
end
