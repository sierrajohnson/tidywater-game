import type { Round } from "../types";

// Scoring lives here (not in R) so bank rounds can be played before webR has loaded.
// Numeric answers: 100 points within tolerance.full, sliding linearly to 0 at tolerance.zero.
export function scoreRound(round: Round, response: string | number): number {
  if (round.input.type === "choice") return response === round.answer.value ? 100 : 0;

  const tol = round.answer.tolerance;
  const truth = Number(round.answer.value);
  const guess = Number(response);
  if (!tol || !Number.isFinite(guess) || !Number.isFinite(truth)) return 0;

  const diff = Math.abs(guess - truth);
  const err = tol.relative ? diff / Math.max(Math.abs(truth), 1e-9) : diff;
  if (err <= tol.full) return 100;
  if (err >= tol.zero) return 0;
  return Math.round((100 * (tol.zero - err)) / (tol.zero - tol.full));
}
