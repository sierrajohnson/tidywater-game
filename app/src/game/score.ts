import type { MysteryEntry, Round } from "../types";

// Scoring lives here (not in R) so bank rounds can be played before webR has loaded.
// Every round scores 0-100.
//  choice / text: exact match (text ignores surrounding quotes, spaces and a trailing "()").
//  mystery: response is the guesses joined by ","; fewer guesses = more points.
//  number / code: linear from 100 at tolerance.full to 0 at tolerance.zero.
//  line (number line): 100 within tolerance.full, then decays smoothly with distance.
export function scoreRound(round: Round, response: string | number): number {
  const input = round.input;
  if (input.type === "choice") return response === round.answer.value ? 100 : 0;
  if (input.type === "text") {
    return normalizeText(String(response)) === normalizeText(String(round.answer.value)) ? 100 : 0;
  }
  if (input.type === "mystery") {
    const guesses = String(response).split(",").filter(Boolean);
    const at = guesses.indexOf(String(round.answer.value));
    if (at < 0) return 0;
    return Math.round((100 * (input.max_guesses - at)) / input.max_guesses);
  }

  const tol = round.answer.tolerance;
  const truth = Number(round.answer.value);
  const guess = typeof response === "string" && response.trim() === "" ? NaN : Number(response);
  if (!tol || !Number.isFinite(guess) || !Number.isFinite(truth)) return 0;

  const diff = Math.abs(guess - truth);
  const err = tol.relative ? diff / Math.max(Math.abs(truth), 1e-9) : diff;
  if (err <= tol.full) return 100;
  if (tol.curve === "exp") {
    const p = 100 * Math.exp((-3 * (err - tol.full)) / Math.max(tol.zero - tol.full, 1e-9));
    return p < 1 ? 0 : Math.round(p);
  }
  if (err >= tol.zero) return 0;
  return Math.round((100 * (tol.zero - err)) / (tol.zero - tol.full));
}

/** Learning games: a right answer on the second try (after a docs hint) is worth this share. */
export const RETRY_FACTOR = 0.5;

export function normalizeText(s: string): string {
  return s
    .trim()
    .replace(/\(\s*\)$/, "")
    .replace(/^["'`](.*)["'`]$/, "$1")
    .trim();
}

export type TileState = "match" | "miss" | "higher" | "lower";

/** How a mystery guess compares with the answer, attribute by attribute. */
export function mysteryTiles(guess: MysteryEntry, answer: MysteryEntry): Record<keyof MysteryEntry, TileState> {
  const eq = (k: keyof MysteryEntry): TileState => (guess[k] === answer[k] ? "match" : "miss");
  return {
    fn: eq("fn"),
    family: eq("family"),
    target: eq("target"),
    process: eq("process"),
    returns: eq("returns"),
    n_args: guess.n_args === answer.n_args ? "match" : guess.n_args < answer.n_args ? "higher" : "lower",
  };
}
