import { describe, expect, it } from "vitest";
import { decodeChallenge, encodeChallenge, parseRoundId } from "./challenge";
import type { Challenge } from "../types";

describe("challenge links", () => {
  const c: Challenge = {
    mode: "gut_check",
    difficulty: 2,
    roundIds: ["gut_check-blend-2-17", "gut_check-dose-2-99"],
    players: [{ name: "Zoë", points: [80, 45], guesses: [7.4, null] }],
  };

  it("round-trips, including non-ASCII names", () => {
    expect(decodeChallenge(encodeChallenge(c))).toEqual(c);
  });

  it("rejects junk", () => {
    expect(decodeChallenge("not-base64!")).toBeNull();
    expect(decodeChallenge(btoa(JSON.stringify({ v: 1, m: "hack", d: 1, r: [], p: [] })))).toBeNull();
  });

  it("parses round ids for rebuilding in R", () => {
    expect(parseRoundId("code_it-blend_dose-3-42")).toEqual({ mode: "code_it", topic: "blend_dose", difficulty: 3, seed: 42 });
    expect(parseRoundId("call_it-ph-1-3")).toBeNull();
  });
});
