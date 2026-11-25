// Shapes produced by r/twgame (new_round, summarize_progress). Keep in sync with R/rounds.R.

export type Mode = "which_function" | "call_it" | "hit_target";
export type Difficulty = 1 | 2 | 3;

export interface Tolerance {
  relative: boolean; // error measured as fraction of the true value
  full: number; // error at or below this = 100 points
  zero: number; // error at or above this = 0 points
}

export type RoundInput =
  | { type: "choice"; choices: string[] }
  | { type: "number"; unit: string; min: number; max: number; step: number };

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
  mode: Mode;
  topic: string;
  n: number;
  mean_points: number;
  pct_correct: number;
}

export const MODES: Record<Mode, { label: string; blurb: string }> = {
  which_function: { label: "Which function?", blurb: "Pick the tidywater function for the job." },
  call_it: { label: "Call it", blurb: "Estimate pH, alkalinity, or TOC after a dose." },
  hit_target: { label: "Hit the target", blurb: "Find the dose that reaches a target." },
};
