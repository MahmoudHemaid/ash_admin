// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { placePopover, fitPopover } from "./popover.js";

const OPENER = "[data-hover-list]";
const DELAY = 100; // Long enough to pass over without opening, and to move into the box

let box = null;
let opener = null;
let timer = null;

// Lists every value of a cell that only had room for the first few. The box lives outside the
// page's own markup, so an update of the table neither moves nor drops it.
function open(button) {
  clearTimeout(timer);
  if (opener === button) return;
  close();
  opener = button;
  box = document.createElement("div");
  box.popover = "manual";
  box.className =
    "m-0 max-h-60 max-w-[18rem] overflow-y-auto rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 p-2.5 shadow-xl shadow-slate-900/10 dark:shadow-black/40";
  const list = document.createElement("div");
  list.className = "flex flex-wrap gap-1.5";
  for (const value of JSON.parse(button.dataset.hoverList)) {
    const tag = document.createElement("span");
    tag.className =
      "max-w-full break-words px-2 text-xs leading-5 font-medium rounded-full border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-200";
    tag.textContent = value;
    list.append(tag);
  }
  box.append(list);
  document.body.append(box);
  placePopover(box, button, "left");
  box.showPopover();
  fitPopover(box, button);
}

function close() {
  clearTimeout(timer);
  box?.remove();
  box = opener = null;
}

const inside = (target) => box?.contains(target) || opener?.contains(target);
const later = (action) => {
  clearTimeout(timer);
  timer = setTimeout(action, DELAY);
};

export function listenForHoverLists() {
  document.addEventListener("mouseover", (event) => {
    const button = event.target.closest?.(OPENER);
    if (button) later(() => open(button));
    else if (inside(event.target)) clearTimeout(timer);
    else if (box) later(close);
    else clearTimeout(timer);
  });
  document.addEventListener("focusin", (event) => {
    if (event.target.matches?.(OPENER)) open(event.target);
  });
  document.addEventListener("focusout", (event) => event.target === opener && close());
  // Runs before LiveView's own click handling, so a tap does not also open the row
  window.addEventListener(
    "click",
    (event) => {
      const button = event.target.closest?.(OPENER);
      if (button) {
        event.stopPropagation();
        open(button);
      } else if (box && !inside(event.target)) close();
    },
    true,
  );
  document.addEventListener("keydown", (event) => event.key === "Escape" && close());
  window.addEventListener("scroll", (event) => box && !box.contains(event.target) && close(), true);
  window.addEventListener("phx:page-loading-start", close);
}
