defmodule AshOperationsGithub.Test.Api do
  @moduledoc "The GitHub operations, on the package's own test resource."
  use Ash.Resource,
    domain: AshOperationsGithub.Test.Domain,
    data_layer: Ash.DataLayer.Simple,
    extensions: [AshOperations]

  # Generic actions only and no rows; the gateway is a pure passthrough.
  resource do
    require_primary_key? false
  end

  use AshOperationsGithub.Api, transport: AshOperationsGithub.Transport, work: true
end
