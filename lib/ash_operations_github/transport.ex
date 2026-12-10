defmodule AshOperationsGithub.Transport do
  @moduledoc """
  GitHub's only HTTP client (Iron Law #20), over `AshOperations.Http`.

  `config/0` reads `Application.get_env(:ash_operations_github, #{inspect(__MODULE__)})` on every
  call, never at compile time: the token is a runtime secret of the host that owns the call,
  of the same class as the credential registry's key.

    * **Configured** (the host sets `:api` and `:token` in `config/runtime.exs`;
      `:api` defaults to `https://api.github.com`): the token goes out as a bearer
      token on every request, and is never logged and never a parameter of an
      operation.
    * **No token**: `{:error, :not_configured}`. The call fails before anything is sent;
      nothing is defaulted, and the caller records the criterion as unknown.

  Retry behaviour is the shared table (`AshOperations.Retry`); a deployment may pass
  `:max_attempts`, `:max_delay_ms`, `:base_backoff_ms` and a `:sleep` function (tests pass
  `req_options: [plug: {Req.Test, _}]` and a no-op `sleep`).
  """

  use AshOperations.Http

  @default_api "https://api.github.com"

  @impl AshOperations.Http
  def config do
    settings = Application.get_env(:ash_operations_github, __MODULE__) || []

    case Keyword.get(settings, :token) do
      token when is_binary(token) and token != "" ->
        {:ok,
         %{
           base_url: Keyword.get(settings, :api, @default_api),
           auth: {:bearer, token},
           headers: [
             {"accept", "application/vnd.github+json"},
             {"x-github-api-version", "2022-11-28"}
           ]
         }
         |> Map.merge(
           Map.new(
             Keyword.take(settings, [
               :req_options,
               :sleep,
               :base_backoff_ms,
               :max_attempts,
               :max_delay_ms
             ])
           )
         )}

      _ ->
        {:error, :not_configured}
    end
  end
end
