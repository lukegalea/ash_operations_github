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
      end
    end
  end
end
