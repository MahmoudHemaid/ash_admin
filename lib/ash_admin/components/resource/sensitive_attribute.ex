# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.SensitiveAttribute do
  @moduledoc false
  use Phoenix.LiveComponent

  import AshAdmin.CoreComponents

  alias AshAdmin.Components.Resource.Helpers.CompactValue

  def mount(socket) do
    {:ok, assign(socket, viewed: false)}
  end

  def render(assigns) do
    # The value itself is only sent to the page once it is shown
    assigns =
      assign(assigns,
        present?: assigns.value not in [nil, ""],
        text: if(assigns.viewed, do: text(assigns.value))
      )

    ~H"""
    <div class="inline-flex max-w-full items-center gap-1">
      <span :if={@present? && !@viewed} class="tracking-widest" aria-label="Hidden value">••••••</span>
      <span
        :if={@present? && @viewed}
        title={@text}
        class="min-w-0 overflow-hidden text-ellipsis [&_[data-copy]]:hidden"
      >
        {render_slot(@inner_block)}
      </span>
      <CompactValue.copy_button :if={@text not in [nil, ""]} value={@text} />
      <button
        :if={@present?}
        type="button"
        phx-click="toggle_sensitive_attribute"
        phx-target={@myself}
        aria-label={if @viewed, do: "Hide value", else: "Show value"}
        class="inline-flex shrink-0 p-1 rounded text-slate-400 hover:text-slate-900 dark:hover:text-slate-100"
      >
        <.icon name={if @viewed, do: "hero-eye-slash", else: "hero-eye"} class="h-4 w-4" />
      </button>
    </div>
    """
  end

  defp text(value) when is_binary(value), do: if(String.valid?(value), do: value)
  defp text(%Ash.CiString{} = value), do: to_string(value)
  defp text(value) when is_number(value), do: to_string(value)
  defp text(_value), do: nil

  def handle_event("toggle_sensitive_attribute", _params, socket) do
    {:noreply, assign(socket, viewed: !socket.assigns.viewed)}
  end
end
