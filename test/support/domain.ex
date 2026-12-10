defmodule AshOperationsGithub.Test.Domain do
  @moduledoc "Test-only domain for the package's GitHub declarations."
  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource AshOperationsGithub.Test.Api
  end
end
