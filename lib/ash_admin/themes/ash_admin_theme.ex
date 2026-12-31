# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Themes.AshAdminTheme do
  @moduledoc """
  The look of the tables: how Cinder renders them, their filters and their pagination.
  """
  use Cinder.Theme

  @input "h-9 border border-slate-200 dark:border-slate-700 rounded-md text-sm bg-white dark:bg-slate-950 text-slate-900 dark:text-slate-100 placeholder:text-slate-500 dark:placeholder:text-slate-400 focus:ring-2 focus:ring-slate-400/40 focus:border-slate-400 dark:focus:border-slate-500"

  # Table
  set :container_class, ""

  # Scrolls inside its card, so the header and the pagination stay in view. Isolated, so its sticky
  # cells never cover a menu that opens over the table.
  set :table_wrapper_class, "table-scroll relative isolate overflow-auto rounded-b-lg"

  set :table_class, "w-full table-fixed border-separate border-spacing-0 text-left text-[13px]"
  set :thead_class, ""
  set :header_row_class, ""

  set :th_class,
      "sticky top-0 z-10 h-9 px-3 first:pl-4 text-xs font-medium whitespace-nowrap bg-slate-50 dark:bg-slate-950 text-slate-500 dark:text-slate-400 border-b border-slate-200 dark:border-slate-800"

  set :tbody_class, ""
  set :row_class, "group/row hover:bg-slate-50 dark:hover:bg-slate-800"

  set :td_class,
      "h-10 px-3 first:pl-4 truncate tabular-nums text-slate-600 dark:text-slate-300 border-b border-slate-100 dark:border-slate-800 group-last/row:border-b-0 first:font-medium first:text-slate-900 dark:first:text-slate-100"

  # Simple loading and error states
  set :loading_class, "text-center py-4 text-slate-500 dark:text-slate-400"
  set :empty_class, "py-16 text-sm text-slate-500 dark:text-slate-400"
  set :error_container_class, "sticky left-1/2 w-fit -translate-x-1/2"
  set :error_message_class, "text-rose-600 dark:text-rose-400"

  # Pagination styling
  # Pagination
  set :pagination_wrapper_class, "px-4 py-3 border-t border-slate-200 dark:border-slate-800"

  set :pagination_container_class, "flex flex-wrap items-center justify-between gap-3"

  # Simple info styling
  set :pagination_info_class, "text-sm text-slate-500 dark:text-slate-400"
  set :pagination_count_class, ""
  # Clean navigation styling
  set :pagination_nav_class, "flex items-center gap-1"

  set :pagination_button_class,
      "inline-flex items-center justify-center min-w-[2rem] h-8 px-2 text-sm rounded-md text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 hover:text-slate-900 dark:hover:text-slate-100 transition-colors"

  set :pagination_current_class,
      "inline-flex items-center justify-center min-w-[2rem] h-8 px-2 text-sm font-medium rounded-md border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-slate-100"

  # Sorting styling - clean indicators that match AshAdmin's minimal style
  # Sorting
  set :sort_indicator_class, "inline-block ml-1"

  set :sort_arrow_wrapper_class,
      "text-slate-400 dark:text-slate-500 hover:text-slate-600 dark:hover:text-slate-300"

  set :sort_asc_icon_class, "h-3.5 w-3.5 text-slate-900 dark:text-slate-100 inline-block"
  set :sort_asc_icon_name, "hero-chevron-up"
  set :sort_desc_icon_class, "h-3.5 w-3.5 text-slate-900 dark:text-slate-100 inline-block"
  set :sort_desc_icon_name, "hero-chevron-down"
  set :sort_none_icon_class, "h-3.5 w-3.5 text-slate-400 dark:text-slate-500 inline-block"
  set :sort_none_icon_name, "hero-chevron-up-down"

  # Filter styling
  # Filters
  set :filter_container_class, "px-4 py-3 border-b border-slate-200 dark:border-slate-800"
  set :filter_header_class, "hidden"
  set :filter_title_class, "hidden"
  set :filter_count_class, "hidden"

  set :filter_clear_all_class,
      "text-sm text-slate-600 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200 font-medium"

  # Input wrapper and labels
  set :filter_inputs_class, "flex flex-wrap gap-x-6 gap-y-4 items-end"
  set :filter_input_wrapper_class, "min-w-0 space-y-2"
  set :filter_label_class, "block text-xs font-medium text-slate-600 dark:text-slate-400"

  set :filter_placeholder_class,
      "text-sm text-slate-400 dark:text-slate-500 italic px-3 py-2 border border-slate-200 dark:border-slate-700 rounded"

  set :filter_clear_button_class,
      "ml-2 text-slate-400 dark:text-slate-500 hover:text-slate-600 dark:hover:text-slate-300 text-sm"

  # Search box - left padding leaves room for the magnifier icon
  set :search_input_class, "w-full sm:w-72 pl-9 pr-3 " <> @input

  set :search_icon_class, "h-4 w-4 text-slate-400 dark:text-slate-500"

  set :filter_text_input_class, "w-full min-w-0 px-3 " <> @input
  set :filter_select_input_class, "w-full min-w-0 px-3 " <> @input
  set :filter_date_input_class, "w-full min-w-0 px-3 " <> @input
  set :filter_number_input_class, "w-full min-w-0 px-3 " <> @input

  # Range filter styling - inline layout for date/number ranges
  set :filter_range_container_class, "flex min-w-0 items-center gap-2"
  set :filter_range_input_group_class, "min-w-0 flex-1"
  set :filter_range_separator_class, "text-xs text-slate-400 dark:text-slate-500"
  # Select filter (dropdown interface)
  set :filter_select_container_class, "relative"

  set :filter_select_dropdown_class,
      "absolute z-10 mt-1 w-full bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700 rounded-md shadow-lg max-h-48 overflow-auto"

  set :filter_select_option_class,
      "px-3 py-1.5 hover:bg-slate-100 dark:hover:bg-slate-700 cursor-pointer flex items-center text-sm"

  set :filter_select_label_class,
      "text-sm text-slate-700 dark:text-slate-300 cursor-pointer select-none flex-1"

  set :filter_select_empty_class, "px-3 py-1.5 text-sm text-slate-500 dark:text-slate-400 italic"
  set :filter_select_placeholder_class, "text-slate-400 dark:text-slate-500"
  set :filter_select_arrow_class, "h-4 w-4 text-slate-400 dark:text-slate-500"
  # Boolean filter styling - compact radio buttons
  set :filter_boolean_container_class, "flex space-x-3 h-9 items-center"
  set :filter_boolean_option_class, "flex items-center space-x-1.5"

  set :filter_boolean_radio_class,
      "h-3.5 w-3.5 text-slate-600 dark:text-slate-400 focus:ring-slate-500 focus:ring-1"

  set :filter_boolean_label_class, "text-sm text-slate-600 dark:text-slate-400 cursor-pointer"

  set :filter_radio_group_container_class, "flex items-center gap-4 h-9"
  set :filter_radio_group_option_class, "flex items-center gap-1.5"

  set :filter_radio_group_radio_class,
      "table-choice h-4 w-4 border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-950 text-slate-800 focus:ring-0 focus:ring-offset-0 focus-visible:ring-2 focus-visible:ring-slate-400/50 cursor-pointer"

  set :filter_radio_group_label_class,
      "text-sm text-slate-600 dark:text-slate-400 cursor-pointer"

  # Loading component styling
  # Loading
  set :loading_overlay_class,
      "absolute inset-0 rounded-lg bg-white/75 dark:bg-slate-900/75 flex items-center justify-center"

  set :loading_container_class, "flex flex-col items-center"
  set :loading_class, "mt-2 text-sm text-slate-500 dark:text-slate-400"
  set :loading_spinner_class, "animate-spin h-8 w-8 text-slate-600 dark:text-slate-400"
  set :loading_spinner_circle_class, "opacity-25"
  set :loading_spinner_path_class, "opacity-75"
end
