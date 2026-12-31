// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { test } from "node:test";
import assert from "node:assert/strict";
import { placePopover, fitPopover } from "../js/popover.js";

globalThis.window = { innerHeight: 800 };
globalThis.document = { documentElement: { clientWidth: 1000 } };

const at = (box, style = {}) => ({ style, getBoundingClientRect: () => box });

test("opens below its button, lined up with the chosen side", () => {
  const button = at({ left: 300, right: 400, top: 100, bottom: 130 });
  const menu = at({});
  placePopover(menu, button);
  assert.deepEqual(menu.style, { inset: "auto", right: "600px", top: "134px" });

  const left = at({});
  placePopover(left, button, "left");
  assert.deepEqual(left.style, { inset: "auto", left: "300px", top: "134px" });
});

test("opens upwards when it would leave the window below and fits above", () => {
  const menu = at({ right: 400, bottom: 1034, height: 300 }, { top: "734px" });
  fitPopover(menu, at({ top: 700, bottom: 730 }));
  assert.deepEqual(menu.style, { top: "auto", bottom: "104px" });
});

test("covers its button when there is no room above either", () => {
  const menu = at({ right: 400, bottom: 834, height: 700 }, { top: "134px" });
  fitPopover(menu, at({ top: 100, bottom: 130 }));
  assert.deepEqual(menu.style, { top: "auto", bottom: "8px" });
});

test("stays below when it is higher than the window", () => {
  const menu = at({ right: 400, bottom: 1034, height: 900 }, { top: "134px" });
  fitPopover(menu, at({ top: 100, bottom: 130 }));
  assert.deepEqual(menu.style, { top: "134px" });
});

test("is moved back in when it would leave the window on the right", () => {
  const menu = at({ right: 1100, bottom: 300, height: 200 }, { left: "900px" });
  fitPopover(menu, at({ top: 70, bottom: 96 }));
  assert.equal(menu.style.left, "792px");
});
