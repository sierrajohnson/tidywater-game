import type { Bank, Difficulty, Mode, Round } from "../types";

// Prebuilt rounds from scripts/build_bank.R, so the game is playable instantly and offline.
export async function loadBank(): Promise<Bank> {
  const res = await fetch("./bank/bank.json");
  if (!res.ok) throw new Error(`Could not load question bank (${res.status})`);
  return (await res.json()) as Bank;
}

/** A bank round not seen before (by id or prompt), falling back to any round. */
export function pickFromBank(
  bank: Bank,
  mode: Mode,
  difficulty: Difficulty,
  seen: Set<string>,
  topic?: string,
): Round {
  const all = bank.rounds.filter((r) => r.mode === mode && r.difficulty === difficulty);
  const byTopic = topic ? all.filter((r) => r.topic === topic) : all;
  const pool = byTopic.length > 0 ? byTopic : all;
  if (pool.length === 0) throw new Error(`No bank rounds for ${mode} / level ${difficulty}`);
  const fresh = pool.filter((r) => !seen.has(r.id) && !seen.has(roundKey(r)));
  const from = fresh.length > 0 ? fresh : pool;
  return from[Math.floor(Math.random() * from.length)];
}

/**
 * Seed for a live round. Chosen here because new_round() reseeds R: left to R, each seed
 * follows from the last one, so everyone who played the same challenge would get the same next rounds.
 */
export function randomSeed(): number {
  return 1 + Math.floor(Math.random() * 2147483646);
}

/** Identifies repeated content (same prompt + answer) across different seeds. */
export function roundKey(r: Round): string {
  return `${r.mode}|${r.prompt}|${r.answer.value}`;
}

/** Topic for the next round: one used least so far this game, so games mix topics. */
export function nextTopic(bank: Bank, mode: Mode, difficulty: Difficulty, played: Round[]): string | undefined {
  const topics = [...new Set(bank.rounds.filter((r) => r.mode === mode && r.difficulty === difficulty).map((r) => r.topic))];
  if (topics.length === 0) return undefined;
  const count = (t: string) => played.filter((r) => r.topic === t).length;
  const least = Math.min(...topics.map(count));
  const options = topics.filter((t) => count(t) === least);
  return options[Math.floor(Math.random() * options.length)];
}

export function findInBank(bank: Bank, id: string): Round | undefined {
  return bank.rounds.find((r) => r.id === id);
}
