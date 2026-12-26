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
  returns: string;
  n_args: number;
}

export type RoundInput =
  | { type: "choice"; choices: string[]; snippet?: string }
  | { type: "text"; snippet: string }
  | { type: "number"; unit: string; min: number; max: number; step: number }
  | { type: "line"; unit: string; min: number; max: number; step: number; markers: LineMarker[] }
  | { type: "code"; setup: string; starter: string; unit: string }
  | { type: "mystery"; max_guesses: number; catalog: MysteryEntry[] };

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
  hint: RoundHint | null; // docs-based hint for a second try (learning games)
}

/** What the docs say, shown after a wrong first answer: per wrong choice, or general text. */
export interface RoundHint {
  text: string | null;
  choices: Record<string, string> | null;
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
  fn?: string; // round.reference.fn (missing in records from before practice reports)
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

/** Fun games carry challenge links; their tier is chosen by the player. */
export type FunGame = "gut_check" | "mystery";
/** Learning games track the player's level instead. */
export type LearnGame = "functions" | "code_it";
export type GameType = FunGame | LearnGame;
export type Tier = "easy" | "hard";

export interface Challenge {
  game: FunGame;
  tier: Tier;
  roundIds: string[];
  players: ChallengePlayer[];
}

/** Labels for round modes (a game can mix modes; history stores the round's mode). */
export const MODE_LABELS: Record<Mode, string> = {
  gut_check: "Gut check",
  which_function: "Which function?",
  fill_blank: "Fill in the blank",
  mystery: "Mystery function",
  code_it: "Code it",
};

interface GameInfo {
  label: string;
  blurb: string;
  modes: Mode[]; // round modes dealt in this game
  needsR?: boolean;
}
export interface FunInfo extends GameInfo {
  kind: "fun";
  tiers: Record<Tier, { levels: Difficulty[]; label: string }>;
}
export interface LearnInfo extends GameInfo {
  kind: "learn";
  levels: [string, string, string];
}

export const GAMES: { [K in FunGame]: FunInfo } & { [K in LearnGame]: LearnInfo } = {
  gut_check: {
    kind: "fun",
    label: "Gut check",
    blurb: "Drop a pin on the number line. No code, just instinct.",
    modes: ["gut_check"],
    tiers: {
      easy: { levels: [1], label: "pH, alkalinity, hardness, organics after a dose or blend" },
      hard: { levels: [2, 3], label: "Doses, blends, chlorine, DBPs, carbon, CT, corrosion, aeration" },
    },
  },
  mystery: {
    kind: "fun",
    label: "Mystery function",
    blurb: "Find the hidden function in 6 guesses. Each guess shows what matches.",
    modes: ["mystery"],
    tiers: {
      easy: { levels: [1, 2], label: "Common and regular functions" },
      hard: { levels: [3], label: "Any function, mostly obscure" },
    },
  },
  functions: {
    kind: "learn",
    label: "Function practice",
    blurb: "Pick the right function and fill in the missing code.",
    modes: ["which_function", "fill_blank"],
    levels: ["Everyday tasks, pick from 3", "Look-alikes and near-misses", "Obscure functions; type it yourself"],
  },
  code_it: {
    kind: "learn",
    label: "Code it",
    blurb: "Write and run real tidywater code, with the docs at hand. Needs R loaded.",
    modes: ["code_it"],
    levels: ["Starter code given", "Blank editor", "Multi-step problems"],
    needsR: true,
  },
};

export const FUN_GAMES: FunGame[] = ["gut_check", "mystery"];
export const LEARN_GAMES: LearnGame[] = ["functions", "code_it"];

export function modeLabel(mode: string): string {
  return (MODE_LABELS as Record<string, string>)[mode] ?? mode;
}

/** Rounds per game. */
export function gameLength(game: GameType): number {
  return game === "mystery" ? 1 : 5;
}

/** Documentation for one tidywater function (fn_help in r/twgame/R/help.R). */
export interface FnHelp {
  fn: string;
  usage: string;
  text: string | null; // null when the installed package has no help files
  url: string;
}

/** explain_code() in r/twgame/R/explain.R: "Explain the code" and "Explain the chemistry". */
export interface ExplainArg {
  name: string | null;
  value: string | null; // null for "?fn" rounds (required arguments only)
  doc: string | null;
}
export interface ExplainCall {
  fn: string;
  title: string | null;
  url: string;
  setup: boolean; // define_water(): shown collapsed
  args: ExplainArg[];
}
export interface ExplainChemistry {
  fn: string;
  title: string | null;
  text: string | null;
  refs: string | null;
  chemicals: { name: string; why: string }[];
}
export interface Explanation {
  calls: ExplainCall[];
  chemistry: ExplainChemistry[];
}
