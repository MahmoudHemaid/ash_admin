// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

const GAP = 4;
const EDGE = 8;

// Popovers sit in the top layer, so they are placed by hand against what opened them. `align` is
// the side of the opener they line up with.
export function placePopover(menu, opener, align = "right") {
  const box = opener.getBoundingClientRect();
  menu.style.inset = "auto";
  if (align === "left") menu.style.left = `${box.left}px`;
  else menu.style.right = `${document.documentElement.clientWidth - box.right}px`;
  menu.style.top = `${box.bottom + GAP}px`;
}

// Once open its size is known: opens upwards when there is only room above, over what opened it when
// there is no room on either side, and stays inside the right edge of the window.
export function fitPopover(menu, opener) {
  const box = opener.getBoundingClientRect();
  const { right, bottom, height } = menu.getBoundingClientRect();

  if (bottom + EDGE > window.innerHeight && height + 2 * EDGE <= window.innerHeight) {
    const above = box.top > height + GAP + EDGE;
    menu.style.top = "auto";
    menu.style.bottom = `${above ? window.innerHeight - box.top + GAP : EDGE}px`;
  }
  const over = right - document.documentElement.clientWidth + EDGE;
  if (over > 0 && menu.style.left) menu.style.left = `${parseFloat(menu.style.left) - over}px`;
}
