import { describe, expect, it } from "vitest";
import type { Round, Tolerance } from "../types";
import { mysteryTiles, scoreRound } from "./score";

const base = {
  id: "t",
  mode: "gut_check",
  topic: "ph",
  difficulty: 1,
  seed: 1,
  prompt: "",
  water: null,
  explanation: "",
  code: "",
  reference: { fn: "chemdose_ph", url: "" },
} as const;

function numberRound(value: number | string, tolerance?: Tolerance): Round {
  return {
    ...base,
    input: { type: "number", unit: "mg/L", min: 0, max: 100, step: 0.1 },
    answer: { value, unit: "mg/L", tolerance },
  };
}

const choiceRound: Round = {
  ...base,
  mode: "which_function",
  input: { type: "choice", choices: ["chemdose_ph", "solvedose_ph"] },
  answer: { value: "chemdose_ph" },
};

describe("choice rounds", () => {
  it("scores 100 for the right choice and 0 otherwise", () => {
    expect(scoreRound(choiceRound, "chemdose_ph")).toBe(100);
    expect(scoreRound(choiceRound, "solvedose_ph")).toBe(0);
  });
});

describe("relative tolerance", () => {
  // Same tolerance R uses for TOC rounds: full credit within 10%, none at 35%.
  const r = numberRound(2, { relative: true, full: 0.1, zero: 0.35 });

  it("gives full credit within tolerance.full, on either side", () => {
    expect(scoreRound(r, 2)).toBe(100);
    expect(scoreRound(r, 2.2)).toBe(100);
    expect(scoreRound(r, 1.8)).toBe(100);
  });

  it("slides linearly between full and zero", () => {
    // error 0.225 is halfway between 0.1 and 0.35
    expect(scoreRound(r, 2.45)).toBe(50);
    expect(scoreRound(r, 1.55)).toBe(50);
  });

  it("gives 0 at or beyond tolerance.zero", () => {
    expect(scoreRound(r, 2.7)).toBe(0);
    expect(scoreRound(r, 10)).toBe(0);
  });

  it("accepts numeric strings from the input box", () => {
    expect(scoreRound(r, "2.05")).toBe(100);
  });

  it("handles a true value of zero without dividing by zero", () => {
    const z = numberRound(0, { relative: true, full: 0.1, zero: 0.35 });
    expect(scoreRound(z, 0)).toBe(100);
    expect(scoreRound(z, 0.5)).toBe(0);
  });
});

describe("absolute tolerance", () => {
  const r = numberRound(7.5, { relative: false, full: 0.1, zero: 0.5 });

  it("measures error in the answer's own units", () => {
    expect(scoreRound(r, 7.6)).toBe(100);
    expect(scoreRound(r, 7.7)).toBe(75);
    expect(scoreRound(r, 7.8)).toBe(50);
    expect(scoreRound(r, 8)).toBe(0);
  });
});

describe("invalid input", () => {
  const r = numberRound(2, { relative: true, full: 0.1, zero: 0.35 });

  it("scores 0 for non-numeric or non-finite responses", () => {
    expect(scoreRound(r, "abc")).toBe(0);
    expect(scoreRound(r, Number.NaN)).toBe(0);
    expect(scoreRound(r, Number.POSITIVE_INFINITY)).toBe(0);
  });

  it("scores 0 when the round has no tolerance", () => {
    expect(scoreRound(numberRound(2), 2)).toBe(0);
  });
});

describe("number line (exp curve)", () => {
  const r: Round = {
    ...base,
    input: { type: "line", unit: "", min: 3, max: 12, step: 0.05, markers: [] },
    answer: { value: 7, tolerance: { relative: false, full: 0.1, zero: 1.5, curve: "exp" } },
  };

  it("gives full credit within tolerance.full", () => {
    expect(scoreRound(r, 7.1)).toBe(100);
  });

  it("decays with distance but stays above 0 near tolerance.zero", () => {
    const near = scoreRound(r, 7.5);
    const far = scoreRound(r, 8.5);
    expect(near).toBeGreaterThan(far);
    expect(far).toBe(5);
    expect(scoreRound(r, 12)).toBe(0);
  });
});

describe("text rounds", () => {
  const r: Round = { ...base, mode: "fill_blank", input: { type: "text", snippet: "x(____)" }, answer: { value: '"naoh"' } };

  it("ignores quotes and spaces but not case", () => {
    expect(scoreRound(r, "naoh")).toBe(100);
    expect(scoreRound(r, " 'naoh' ")).toBe(100);
    expect(scoreRound(r, "NaOH")).toBe(0);
  });
});

describe("mystery rounds", () => {
  const entry = { fn: "chemdose_ph", family: "chemdose", target: "pH", process: "chemical addition", returns: "water", n_args: 30 };
  const r: Round = {
    ...base,
    mode: "mystery",
    input: { type: "mystery", max_guesses: 6, catalog: [entry], clue: null, clue_after: null },
    answer: { value: "chemdose_ph" },
  };

  it("scores fewer guesses higher", () => {
    expect(scoreRound(r, "chemdose_ph")).toBe(100);
    expect(scoreRound(r, "a,b,chemdose_ph")).toBe(67);
    expect(scoreRound(r, "a,b,c,d,e,f")).toBe(0);
  });

  it("compares tiles", () => {
    const t = mysteryTiles({ ...entry, fn: "chemdose_toc", target: "TOC", n_args: 9 }, entry);
    expect(t.family).toBe("match");
    expect(t.target).toBe("miss");
    expect(t.n_args).toBe("higher");
  });
});
