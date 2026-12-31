# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Resource.Transformers.ValidateTableColumns do
  @moduledoc "Validates that table columns are all either attributes, or `:one` cardinality relationships."
  use Spark.Dsl.Transformer
  alias Spark.Dsl.Transformer

  def transform(dsl_state) do
    relationships =
      dsl_state
      |> Ash.Resource.Info.relationships()
      |> Enum.filter(&(&1.cardinality == :one))

    valid_fields =
      dsl_state
      |> Ash.Resource.Info.attributes()
      |> Enum.concat(Ash.Resource.Info.calculations(dsl_state))
      |> Enum.concat(Ash.Resource.Info.aggregates(dsl_state))
      |> Enum.concat(relationships)
      |> Enum.map(& &1.name)

    bad_columns =
      dsl_state
      |> Transformer.get_option([:admin], :table_columns)
      |> List.wrap()
      |> Enum.reject(&(&1 in valid_fields))

    if Enum.empty?(bad_columns) do
      validate_layout!(dsl_state)
      {:ok, dsl_state}
    else
      raise """
      Invalid table columns: #{inspect(bad_columns)}
      Only attributes, has_one, or belongs_to relationships are allowed.
      Valid columns: #{inspect(valid_fields)}
      """
    end
  end

  @widths [:xs, :sm, :md, :lg, :xl]
  @alignments [:left, :center, :right]
  @max_pinned 3

  defp validate_layout!(dsl_state) do
    columns =
      Transformer.get_option(dsl_state, [:admin], :table_columns) ||
        Enum.map(Ash.Resource.Info.attributes(dsl_state), & &1.name)

    pinned = Transformer.get_option(dsl_state, [:admin], :table_pinned_columns) || []
    widths = Transformer.get_option(dsl_state, [:admin], :table_column_widths) || []
    alignments = Transformer.get_option(dsl_state, [:admin], :table_column_alignments) || []

    if length(pinned) > @max_pinned do
      raise "At most #{@max_pinned} columns can be pinned, got: #{inspect(pinned)}"
    end

    for {option, names} <- [
          table_pinned_columns: pinned,
          table_column_widths: Keyword.keys(widths),
          table_column_alignments: Keyword.keys(alignments)
        ],
        (unknown = names -- columns) != [] do
      raise "Invalid #{option}: #{inspect(unknown)}. Only table columns are allowed: #{inspect(columns)}"
    end

    for {label, options, allowed} <- [
          {"width", widths, @widths},
          {"alignment", alignments, @alignments}
        ],
        {name, value} <- options,
        value not in allowed do
      raise "Invalid #{label} for #{inspect(name)}: #{inspect(value)}. Use one of #{inspect(allowed)}"
    end
  end

  def after?(Ash.Resource.Transformers.BelongsToAttribute), do: true
  def after?(_), do: false
end
