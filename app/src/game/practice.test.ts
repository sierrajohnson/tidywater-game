import { describe, expect, it } from "vitest";
import { practiceReport, weakSpotRounds, type Skill } from "./practice";
import type { HistoryRecord, Round } from "../types";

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

describe("weakSpotRounds", () => {
  const round = (mode: Round["mode"], topic: string, fn: string, difficulty: 1 | 2 | 3, i: number): Round => ({
    id: `${mode}-${topic}-${difficulty}-${i}`,
    mode,
    topic,
    difficulty,
    seed: i,
    prompt: `p${i}`,
    water: null,
    input: { type: "choice", choices: [fn, "x"] },
    answer: { value: fn },
    explanation: "",
    code: "",
    reference: { fn, url: "" },
    hint: null,
  });
  const bank = [
    round("which_function", "ph", "chemdose_ph", 1, 1),
    round("which_function", "ph", "chemdose_ph", 2, 2),
    round("fill_blank", "fns", "chemdose_ph", 2, 3),
    round("fill_blank", "slots", "chemdose_dbp", 3, 4), // only at level 3
    round("fill_blank", "args", "solvedose_ph", 2, 5), // not weak
    round("gut_check", "ph", "chemdose_ph", 2, 6), // other game
  ];
  const weak: Skill[] = [
    { key: "slots", label: "", fn: "define_water", n: 1, avg: 0 },
    { key: "use:chemdose_ph", label: "", fn: "chemdose_ph", n: 1, avg: 20 },
  ];

  it("takes turns across weak skills, prefers the level, and stays in the game's modes", () => {
    const out = weakSpotRounds(bank, weak, ["which_function", "fill_blank"], 2, 5);
    expect(out.map((r) => r.seed).sort()).toEqual([2, 3, 4]);
    expect(out[0].seed).toBe(4); // weakest skill first
  });

  it("is empty with no weak skills", () => {
    expect(weakSpotRounds(bank, [], ["which_function"], 1)).toEqual([]);
  });
});
