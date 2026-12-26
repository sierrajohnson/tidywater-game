import { describe, expect, it } from "vitest";
import type { Bank, Round } from "../types";
import { parseRoundId } from "./challenge";
import { pickFromBank, randomSeed } from "./bank";

const round = (n: number) =>
  ({ id: `gut_check-ph-1-${n}`, mode: "gut_check", topic: "ph", difficulty: 1, seed: n, prompt: `Round ${n}`, answer: { value: n } }) as Round;
const bank = { rounds: [1, 2, 3].map(round) } as Bank;

describe("pickFromBank", () => {
  it("skips rounds already seen, then falls back to any", () => {
    const seen = new Set(["gut_check-ph-1-1", "gut_check-ph-1-3"]);
    for (let i = 0; i < 20; i++) expect(pickFromBank(bank, "gut_check", 1, seen).seed).toBe(2);
    seen.add("gut_check-ph-1-2");
    expect(bank.rounds).toContain(pickFromBank(bank, "gut_check", 1, seen));
  });
});

describe("randomSeed", () => {
  it("gives varied seeds that fit an R integer and a round id", () => {
    const seeds = Array.from({ length: 200 }, randomSeed);
    expect(new Set(seeds).size).toBeGreaterThan(195);
    for (const s of seeds) {
      expect(Number.isInteger(s) && s >= 1 && s <= 2147483647).toBe(true);
      expect(parseRoundId(`gut_check-ph-1-${s}`)?.seed).toBe(s);
    }
  });
});
