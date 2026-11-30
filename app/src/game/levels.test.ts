import { describe, expect, it } from "vitest";
import { nextLevel } from "./levels";

describe("nextLevel", () => {
  it("moves up after a strong game, down after a weak one, within 1-3", () => {
    expect(nextLevel(1, [100, 80, 70, 60, 50])).toBe(2);
    expect(nextLevel(3, [100, 100, 100, 100, 100])).toBe(3);
    expect(nextLevel(2, [0, 20, 40, 10, 0])).toBe(1);
    expect(nextLevel(1, [0, 0, 0, 0, 0])).toBe(1);
    expect(nextLevel(2, [50, 50, 50, 50, 50])).toBe(2);
    expect(nextLevel(2, [])).toBe(2);
  });
});
