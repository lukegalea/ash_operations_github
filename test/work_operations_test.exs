defmodule AshOperationsGithub.WorkOperationsTest do
  @moduledoc """
  The reads of issues, pull requests and checks: which resources get them, that
  each is what the vendored description says, and what goes on the wire.
  """

  # The transport reads the application's environment.
  use ExUnit.Case, async: false

  alias AshOperations.Error
  alias AshOperationsGithub.{Test.Api, Test.SettingsApi, Transport}

  @settings ~w(get_branch_protection get_organization_ruleset get_repository
               get_repository_ruleset list_branch_rules)a
  @work ~w(get_branch get_combined_status_for_ref get_issue get_pull_request list_check_runs_for_ref
           list_issue_comments list_issue_events list_issues list_labels
           list_pull_request_files list_pull_request_review_comments list_pull_request_reviews
           list_pull_requests)a

  setup do
    previous = Application.get_env(:ash_operations_github, Transport)

    on_exit(fn ->
      if previous,
        do: Application.put_env(:ash_operations_github, Transport, previous),
        else: Application.delete_env(:ash_operations_github, Transport)
    end)

    Application.put_env(:ash_operations_github, Transport,
      api: "https://api.github.test",
      token: "test-token",
      req_options: [plug: {Req.Test, __MODULE__}, retry: false]
    )

    Req.Test.stub(__MODULE__, fn conn ->
      send(self(), {:sent, conn.method, conn.request_path, URI.decode_query(conn.query_string)})
      Req.Test.json(conn, [])
    end)

    :ok
  end

  defp names(resource), do: resource |> operations() |> Enum.map(& &1.name) |> Enum.sort()

  defp operations(resource), do: AshOperations.Info.operations(resource)

  defp call(action, input) do
    Api
    |> Ash.ActionInput.for_action(action, Map.merge(%{owner: "example-org", repo: "site"}, input),
      context: %{execution_context: :live}
    )
    |> Ash.run_action(authorize?: false)
  end

  test "a resource gets them only when it asks" do
    assert names(SettingsApi) == @settings
    assert names(Api) == Enum.sort(@settings ++ @work)
  end

  test "work: takes true or false" do
    source = """
    defmodule AshOperationsGithub.Test.Misdeclared do
      require AshOperationsGithub.Api
      AshOperationsGithub.Api.__using__(transport: AshOperationsGithub.Transport, work: [:issues])
    end
    """

    assert_raise ArgumentError, ~r/work: must be true or false/, fn ->
      Code.eval_string(source)
    end
  end

  test "every operation is a read" do
    assert Enum.all?(operations(Api), &(&1.method == :get))
  end

  test "every parameter and every listed value is in the vendored description" do
    spec =
      :ash_operations_github
      |> Application.app_dir("priv/vendor/github/openapi.json")
      |> File.read!()
      |> Jason.decode!()

    for operation <- operations(Api), operation.name in @work do
      described =
        for param <- spec["paths"][operation.path]["get"]["parameters"], into: %{} do
          param = resolve(param, spec)
          {{param["name"], param["in"]}, resolve(param["schema"], spec)}
        end

      for param <- operation.params do
        key = {to_string(param.name), to_string(param.in)}
        assert Map.has_key?(described, key), "#{operation.name}: #{inspect(key)}"

        if values = param.constraints[:one_of] do
          assert Enum.sort(Enum.map(values, &to_string/1)) == Enum.sort(described[key]["enum"])
        end
      end
    end
  end

  defp resolve(%{"$ref" => "#/" <> path}, spec),
    do: spec |> get_in(String.split(path, "/")) |> resolve(spec)

  defp resolve(value, _spec), do: value

  test "filters go out as GitHub reads them" do
    assert {:ok, []} =
             call(:list_issues, %{
               state: :all,
               labels: ["bug", "good first issue"],
               since: ~U[2026-01-02 03:04:05Z],
               per_page: 100,
               page: 2
             })

    assert_received {:sent, "GET", "/repos/example-org/site/issues", query}

    assert query == %{
             "state" => "all",
             "labels" => "bug,good first issue",
             "since" => "2026-01-02T03:04:05Z",
             "per_page" => "100",
             "page" => "2"
           }
  end

  test "an argument left out is not sent" do
    assert {:ok, []} = call(:list_pull_requests, %{})
    assert_received {:sent, "GET", "/repos/example-org/site/pulls", query}
    assert query == %{}
  end

  test "a branch name with a slash stays one path segment" do
    assert {:ok, []} = call(:list_check_runs_for_ref, %{ref: "feat/reads"})
    assert_received {:sent, "GET", "/repos/example-org/site/commits/feat%2Freads/check-runs", _}
  end

  test "a pull request's files are read a page at a time" do
    assert {:ok, []} = call(:list_pull_request_files, %{pull_number: 7, per_page: 100, page: 2})
    assert_received {:sent, "GET", "/repos/example-org/site/pulls/7/files", query}
    assert query == %{"per_page" => "100", "page" => "2"}
    assert {:error, _} = call(:list_pull_request_files, %{pull_number: 7, per_page: 101})
    refute_received {:sent, _, _, _}
  end

  test "a branch is read by its name, not its protection settings" do
    assert {:ok, _} = call(:get_branch, %{branch: "release/1"})
    assert_received {:sent, "GET", "/repos/example-org/site/branches/release%2F1", _}
  end

  test "a value GitHub does not list, or a page over its limit, is refused before sending" do
    assert {:error, _} = call(:list_issues, %{state: "opened"})
    assert {:error, _} = call(:list_labels, %{per_page: 101})
    refute_received {:sent, _, _, _}
  end

  test "a label holding a comma is refused, since GitHub would read two" do
    assert {:error, error} = call(:list_issues, %{labels: ["a,b"]})
    assert %Error{provider_code: "invalid_query_param:labels"} = Error.unwrap(error)
    refute_received {:sent, _, _, _}
  end
end
