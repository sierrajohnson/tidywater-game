import { describe, expect, it } from "vitest";
import { practiceReport } from "./practice";
import type { HistoryRecord } from "../types";

const rec = (mode: HistoryRecord["mode"], topic: string, fn: string | undefined, points: number, i: number): HistoryRecord => ({
  roundId: `${mode}-${topic}-1-${i}`,
  mode,
  topic,
  difficulty: 1,
  points,
  at: new Date(2026, 0, 1, 0, i).toISOString(),
  fn,
});

describe("practiceReport", () => {
  it("groups by skill, judges recent attempts, and ignores other games and old records", () => {
    const history = [
      rec("which_function", "ph", "chemdose_ph", 0, 1),
      rec("fill_blank", "fns", "chemdose_ph", 0, 2),
      rec("which_function", "ph", "chemdose_ph", 100, 3),
      rec("which_function", "ph", "chemdose_ph", 100, 4),
      rec("which_function", "ph", "chemdose_ph", 100, 5),
      rec("which_function", "ph", "chemdose_ph", 100, 6), // last 4 all 100
      rec("fill_blank", "args", "solvedose_ph", 50, 7),
      rec("fill_blank", "slots", "chemdose_dbp", 0, 8),
      rec("gut_check", "ph", "chemdose_ph", 0, 9), // other game
      rec("which_function", "ph", undefined, 0, 10), // pre-report record
    ];
    const r = practiceReport(history, ["which_function", "fill_blank"]);
    expect(r.know.map((s) => s.key)).toEqual(["use:chemdose_ph"]);
    expect(r.know[0]).toMatchObject({ n: 4, avg: 100 });
    expect(r.practice.map((s) => s.key)).toEqual(["slots", "args:solvedose_ph"]);
  });
});
