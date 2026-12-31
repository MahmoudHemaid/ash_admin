# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Resource.Verifiers.VerifyBadgeColors do
  @moduledoc """
  Ensures that `badge_colors` names attributes with a fixed set of values, some of those values,
  and colors that exist.
  """

  use Spark.Dsl.Verifier

  alias AshAdmin.Components.Resource.Helpers.CompactValue
  alias Spark.Dsl.Verifier

  @colors [:amber, :blue, :green, :red]

  def verify(dsl_state) do
    dsl_state
    |> Verifier.get_option([:admin], :badge_colors, [])
    |> Enum.find_value(:ok, fn {name, colors} ->
      if message = problem(Ash.Resource.Info.attribute(dsl_state, name), name, colors),
        do: {:error, error(dsl_state, message)}
    end)
  end

  defp problem(attribute, name, colors) do
    values =
      if attribute && CompactValue.enum?(attribute), do: CompactValue.enum_values(attribute)

    cond do
      is_nil(values) ->
        "`#{inspect(name)}` is not an attribute with a fixed set of values."

      !Keyword.keyword?(colors) ->
        "The colors of `#{inspect(name)}` must be a keyword list, such as `[active: :green]`."

      (unknown = Keyword.keys(colors) -- values) != [] ->
        "`#{inspect(name)}` has no values #{inspect(unknown)}. Its values: #{inspect(values)}"

      (unknown = Enum.uniq(Keyword.values(colors)) -- @colors) != [] ->
        "Unknown colors #{inspect(unknown)}. The colors are: #{inspect(@colors)}"

      true ->
        nil
    end
  end

  defp error(dsl_state, message) do
    Spark.Error.DslError.exception(
      message: message,
      path: [:admin, :badge_colors],
      module: Verifier.get_persisted(dsl_state, :module)
    )
  end
end
