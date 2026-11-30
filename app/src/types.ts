// Shapes produced by r/twgame (new_round, check_code, summarize_progress).
// Keep in sync with r/twgame/R/rounds.R and friends.

export type Mode = "gut_check" | "which_function" | "fill_blank" | "mystery" | "code_it";
export type Difficulty = 1 | 2 | 3;

export interface Tolerance {
  relative: boolean; // error measured as fraction of the true value
  full: number; // error at or below this = 100 points
  zero: number; // linear: error at or above this = 0 points; exp: ~5 points here
  curve?: "linear" | "exp";
}

export interface LineMarker {
  value: number;
  label: string;
}

export interface MysteryEntry {
  fn: string;
  family: string;
  target: string;
  process: string;
  returns: string;
  n_args: number;
}

export type RoundInput =
  | { type: "choice"; choices: string[]; snippet?: string }
  | { type: "text"; snippet: string }
  | { type: "number"; unit: string; min: number; max: number; step: number }
  | { type: "line"; unit: string; min: number; max: number; step: number; markers: LineMarker[] }
  | { type: "code"; setup: string; starter: string; unit: string }
  | {
      type: "mystery";
      max_guesses: number;
      catalog: MysteryEntry[];
      clue: string | null;
      clue_after: number | null; // show the clue after this many guesses (0 = from the start)
    };

export interface Round {
  id: string;
  mode: Mode;
  topic: string;
  difficulty: Difficulty;
  seed: number;
  prompt: string;
  water: Record<string, number> | null;
  input: RoundInput;
  answer: { value: string | number; unit?: string; tolerance?: Tolerance };
  explanation: string;
  code: string;
  reference: { fn: string; url: string };
}

export interface CodeCheck {
  ran: boolean;
  value: number | null;
  feedback: string[];
}

export interface Bank {
  generated: string;
  tidywater: string;
  twgame: string;
  rounds: Round[];
}

export interface HistoryRecord {
  roundId: string;
  mode: Mode;
  topic: string;
  difficulty: Difficulty;
  points: number;
  at: string; // ISO timestamp
}

export interface ProgressRow {
  mode: string; // older history may hold retired modes
  topic: string;
  n: number;
  mean_points: number;
  pct_correct: number;
}

/** One answered round in a game. */
export interface RoundResult {
  roundId: string;
  points: number;
  response: string | number;
}

/** A friend's finished game, carried in a challenge link. */
export interface ChallengePlayer {
  name: string;
  points: number[];
  guesses?: (number | null)[]; // number-line pins, so friends' pins show on the reveal
}

export interface Challenge {
  mode: Mode;
  difficulty: Difficulty;
  roundIds: string[];
  players: ChallengePlayer[];
}

export const MODES: Record<Mode, { label: string; blurb: string; levels: [string, string, string]; needsR?: boolean }> = {
  gut_check: {
    label: "Gut check",
    blurb: "Drop a pin on the number line. No code needed, just instinct.",
    levels: ["pH, alkalinity, TOC after a dose", "Doses, blends, chlorine decay", "DBPs, LSI, aeration"],
  },
  which_function: {
    label: "Which function?",
    blurb: "Pick the tidywater function for the job.",
    levels: ["Everyday tasks", "Look-alike choices", "Obscure functions and fakes"],
  },
  fill_blank: {
    label: "Fill in the blank",
    blurb: "Complete the line of tidywater code.",
    levels: ["Pick from 3", "Pick from near-misses", "Type it yourself"],
  },
  mystery: {
    label: "Mystery function",
    blurb: "Find the hidden function in 6 guesses. Each guess shows what matches.",
    levels: ["Common functions, clue up front", "More functions, clue after 3", "Every function, no clue"],
  },
  code_it: {
    label: "Code it",
    blurb: "Write and run real tidywater code. Needs R loaded.",
    levels: ["Starter code given", "Blank editor", "Multi-step problems"],
    needsR: true,
  },
};

export function modeLabel(mode: string): string {
  return (MODES as Record<string, { label: string }>)[mode]?.label ?? mode;
}

/** Rounds per game. */
export function gameLength(mode: Mode): number {
  return mode === "mystery" ? 3 : 5;
}
