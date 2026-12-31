// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { test } from "node:test";
import assert from "node:assert/strict";
import { parseDates, presets } from "../js/calendar.js";

test("reads one typed date, or two pasted together", () => {
  assert.deepEqual(parseDates(" 2026-11-05 "), ["2026-11-05"]);
  assert.deepEqual(parseDates("2026-11-05 – 2026-11-12"), ["2026-11-05", "2026-11-12"]);
});

test("ignores the time of a value copied from the table", () => {
  assert.deepEqual(parseDates("2026-11-05 09:30 UTC"), ["2026-11-05"]);
  assert.deepEqual(parseDates("2026-11-05T09:30:00Z"), ["2026-11-05"]);
});

test("an empty box means no limit", () => {
  assert.deepEqual(parseDates(""), []);
  assert.deepEqual(parseDates("  "), []);
});

test("rejects unfinished, impossible and unrelated text", () => {
  for (const text of ["2026-11", "2026-02-30", "2026-13-01", "05/11/2026", "from 2026-11-05"]) {
    assert.equal(parseDates(text), null, text);
  }
  assert.equal(parseDates("2026-11-05 2026-11-06 2026-11-07"), null);
});

test("quick choices cover whole months, across a year and in a leap year", () => {
  const range = (today, label) => presets(today).find(([name]) => name === label).slice(1);
  assert.deepEqual(range("2027-01-15", "Last month"), ["2026-12-01", "2026-12-31"]);
  assert.deepEqual(range("2028-02-10", "This month"), ["2028-02-01", "2028-02-29"]);
  assert.deepEqual(range("2026-03-31", "Last month"), ["2026-02-01", "2026-02-28"]);
  assert.deepEqual(range("2026-12-30", "Last 7 days"), ["2026-12-24", "2026-12-30"]);
});
