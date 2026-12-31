# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Article.Version do
  @moduledoc false
  # Shaped like the resources AshPaperTrail generates
  use Ash.Resource,
    domain: AshAdmin.Test.ArticleDomain,
    data_layer: Ash.DataLayer.Ets,
    extensions: [AshAdmin.Resource]

  attributes do
    uuid_primary_key(:id)
    attribute(:version_source_id, :uuid, public?: true)
    attribute(:changes, :map, public?: true)
  end

  actions do
    defaults([:read])
  end

  def resource_version?, do: true
end
