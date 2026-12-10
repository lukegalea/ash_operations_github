defmodule AshOperationsGithub.TransportTest do
  @moduledoc """
  The transport at the `Req.Test` boundary: what it sends (bearer token, the
  GitHub headers), what it refuses to send without a token, and one typed error
  per status class. Compilation of the test resource itself proves the vendored
  spec resolves from the package's `priv` directory, and that the declared
  operations exist in it.
  """

  use ExUnit.Case, async: false

  alias AshOperations.Error
  alias AshOperationsGithub.{Test.Api, Transport}

  setup do
    transport_settings()
    :ok
  end

  defp transport_settings(extra \\ []) do
    settings =
      Keyword.merge(
        [
          api: "https://api.github.test",
          token: "test-token",
          sleep: fn _ -> :ok end,
          base_backoff_ms: 0,
          req_options: [plug: {Req.Test, __MODULE__}, retry: false]
        ],
        extra
      )

    Application.put_env(:ash_operations_github, Transport, settings)
  end

  defp get(conn, status, headers \\ []) do
    send(self(), {:github, conn.request_path, Plug.Conn.get_req_header(conn, "authorization")})

    conn =
      Enum.reduce(headers, conn, fn {k, v}, c -> Plug.Conn.put_resp_header(c, k, v) end)

    conn
    |> Plug.Conn.put_resp_content_type("application/json")
    |> Plug.Conn.send_resp(status, ~s({"message": "synthetic"}))
  end

  defp call,
    do:
      Api.get_repository(%{owner: "example-org", repo: "site"},
        authorize?: false,
        context: %{execution_context: :live}
      )

  test "a configured token goes out as a bearer token with the GitHub headers" do
    Req.Test.stub(__MODULE__, fn conn ->
      send(
        self(),
        {:headers, Plug.Conn.get_req_header(conn, "accept"),
         Plug.Conn.get_req_header(conn, "x-github-api-version")}
      )

      get(conn, 200)
    end)

    assert {:ok, body} = call()
    assert body["message"] == "synthetic"
    assert_received {:github, "/repos/example-org/site", ["Bearer test-token"]}
    assert_received {:headers, ["application/vnd.github+json"], ["2022-11-28"]}
  end

  test "without a token the call fails before anything is sent" do
    transport_settings(token: nil)
    Req.Test.stub(__MODULE__, fn conn -> get(conn, 200) end)

    assert {:error, error} = call()
    assert %Error{reason: :not_configured} = Error.unwrap(error)
    refute_received {:github, _, _}
  end

  test "one typed reason per status class" do
    for {status, reason} <- [{401, :unauthorized}, {403, :forbidden}, {404, :not_found}] do
      Req.Test.stub(__MODULE__, fn conn -> get(conn, status) end)

      assert {:error, error} = call()
      assert %Error{reason: ^reason} = Error.unwrap(error)
    end
  end

  test "a 5xx retries and then fails with :server_error" do
    transport_settings(max_attempts: 2)
    count = :counters.new(1, [:atomics])

    Req.Test.stub(__MODULE__, fn conn ->
      :counters.add(count, 1, 1)
      get(conn, 500)
    end)

    assert {:error, error} = call()
    assert %Error{reason: :server_error} = Error.unwrap(error)
    assert :counters.get(count, 1) == 2
  end

  test "a 429 with a Retry-After beyond max_delay_ms records it and never sleeps" do
    transport_settings(
      max_attempts: 1,
      max_delay_ms: 1000,
      sleep: fn ms -> send(self(), {:slept, ms}) end
    )

    Req.Test.stub(__MODULE__, fn conn ->
      send(self(), {:github, conn.request_path, []})
      conn |> Plug.Conn.put_resp_header("retry-after", "120") |> Plug.Conn.send_resp(429, "{}")
    end)

    assert {:error, error} = call()
    assert %Error{reason: :rate_limited, retry_after_ms: 120_000} = Error.unwrap(error)
    refute_received {:slept, _}
  end
end
