# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.ArticleDomain do
  @moduledoc false
  use Ash.Domain,
    extensions: [AshAdmin.Domain]

  admin do
    name("Articles")
    show?(true)
  end

  resources do
    resource(AshAdmin.Test.Article)
    resource(AshAdmin.Test.Article.Version)
  end
end
