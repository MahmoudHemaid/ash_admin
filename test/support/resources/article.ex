# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT
defmodule AshAdmin.Test.Article do
  @moduledoc false
  use Ash.Resource,
    domain: AshAdmin.Test.ArticleDomain,
    data_layer: Ash.DataLayer.Ets,
    extensions: [AshAdmin.Resource]

  admin do
    badge_colors(status: [published: :green])
  end

  attributes do
    uuid_primary_key(:id)
    attribute(:title, :string, allow_nil?: false, public?: true)

    attribute(:status, :atom,
      constraints: [one_of: [:draft, :in_review, :published]],
      public?: true
    )

    attribute(:featured, :boolean, public?: true)
    attribute(:tags, {:array, :string}, public?: true)

    attribute(:channels, {:array, :atom},
      constraints: [items: [one_of: [:web, :app]]],
      public?: true
    )

    attribute(:words, :integer, public?: true)
    attribute(:author_id, :uuid, public?: true)
  end

  relationships do
    has_many(:paper_trail_versions, AshAdmin.Test.Article.Version,
      destination_attribute: :version_source_id
    )
  end

  actions do
    default_accept(:*)
    defaults([:read, :destroy, create: :*, update: :*])

    update :publish do
      accept([])
      change(set_attribute(:status, :published))
    end
  end

  admin do
    label_field(:title)
  end
end
