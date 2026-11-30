import type { Difficulty, LearnGame } from "../types";

// Learning games track the player's level (Duolingo style) instead of letting them pick.
// A strong game moves you up, a weak one moves you down. Stored per game in localStorage.

const KEY = "twgame.levels.v1";
export const LEVEL_UP = 70; // average points per round at or above this: up a level
export const LEVEL_DOWN = 30; // below this: down a level

type Levels = Partial<Record<LearnGame, Difficulty>>;

function read(): Levels {
  try {
    return JSON.parse(localStorage.getItem(KEY) ?? "{}") as Levels;
  } catch {
    return {};
  }
}

export function getLevel(game: LearnGame): Difficulty {
  const d = read()[game];
  return d === 1 || d === 2 || d === 3 ? d : 1;
}

/** True once the player has finished a game of this type. */
export function hasPlayed(game: LearnGame): boolean {
  return read()[game] !== undefined;
}

export function setLevel(game: LearnGame, level: Difficulty): void {
  try {
    localStorage.setItem(KEY, JSON.stringify({ ...read(), [game]: level }));
  } catch {
    // Storage unavailable: level just won't persist.
  }
}

/** Level after a finished game, from its average points per round. */
export function nextLevel(level: Difficulty, points: number[]): Difficulty {
  if (points.length === 0) return level;
  const avg = points.reduce((a, b) => a + b, 0) / points.length;
  if (avg >= LEVEL_UP) return Math.min(3, level + 1) as Difficulty;
  if (avg < LEVEL_DOWN) return Math.max(1, level - 1) as Difficulty;
  return level;
}
