defmodule AshOperationsGithub.Test.SettingsApi do
  @moduledoc "The macro as a host that reads settings only declares it."
  use Ash.Resource,
    domain: AshOperationsGithub.Test.Domain,
    data_layer: Ash.DataLayer.Simple,
    extensions: [AshOperations]

  resource do
    require_primary_key? false
  end

  use AshOperationsGithub.Api, transport: AshOperationsGithub.Transport
end
