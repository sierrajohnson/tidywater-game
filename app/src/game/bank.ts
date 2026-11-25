import type { Bank, Difficulty, Mode, Round } from "../types";

// Prebuilt rounds from scripts/build_bank.R, so the game is playable instantly and offline.
export async function loadBank(): Promise<Bank> {
  const res = await fetch("./bank/bank.json");
  if (!res.ok) throw new Error(`Could not load question bank (${res.status})`);
  return (await res.json()) as Bank;
}

export function pickFromBank(bank: Bank, mode: Mode, difficulty: Difficulty, seen: Set<string>): Round {
  const pool = bank.rounds.filter((r) => r.mode === mode && r.difficulty === difficulty);
  if (pool.length === 0) throw new Error(`No bank rounds for ${mode} / level ${difficulty}`);
  const fresh = pool.filter((r) => !seen.has(r.id));
  const from = fresh.length > 0 ? fresh : pool;
  return from[Math.floor(Math.random() * from.length)];
}
