import { FUN_GAMES, MODE_LABELS, type Challenge, type Difficulty, type FunGame, type Mode, type Tier } from "../types";

// Challenge links: the whole challenge (rounds + everyone's scores) lives in the URL
// fragment, so no server is needed. Round ids encode mode-topic-level-seed, so a
// round missing from the bank can be rebuilt in R. A future live-rooms backend can
// reuse the Challenge shape.

const MAX_PLAYERS = 12;

interface WirePlayer {
  n: string;
  s: number[];
  g?: (number | null)[];
}
interface Wire {
  v: 2;
  g: FunGame;
  t: Tier;
  r: string[];
  p: WirePlayer[];
}
// Links shared before games had tiers: mode + level 1-3.
interface WireV1 {
  v: 1;
  m: string;
  d: number;
  r: string[];
  p: WirePlayer[];
}

function toBase64Url(text: string): string {
  const bytes = new TextEncoder().encode(text);
  let bin = "";
  bytes.forEach((b) => (bin += String.fromCharCode(b)));
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function fromBase64Url(s: string): string {
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/"));
  return new TextDecoder().decode(Uint8Array.from(bin, (c) => c.charCodeAt(0)));
}

export function encodeChallenge(c: Challenge): string {
  const wire: Wire = {
    v: 2,
    g: c.game,
    t: c.tier,
    r: c.roundIds,
    p: c.players.slice(-MAX_PLAYERS).map((p) => ({
      n: p.name.slice(0, 24),
      s: p.points,
      ...(p.guesses ? { g: p.guesses } : {}),
    })),
  };
  return toBase64Url(JSON.stringify(wire));
}

export function decodeChallenge(code: string): Challenge | null {
  try {
    const w = JSON.parse(fromBase64Url(code)) as Wire | WireV1;
    let game: FunGame;
    let tier: Tier;
    if (w.v === 2) {
      game = w.g;
      tier = w.t;
    } else if (w.v === 1) {
      game = w.m as FunGame;
      tier = w.d === 1 ? "easy" : "hard";
    } else {
      return null;
    }
    if (!FUN_GAMES.includes(game) || !["easy", "hard"].includes(tier) || !Array.isArray(w.r) || !Array.isArray(w.p)) {
      return null;
    }
    return {
      game,
      tier,
      roundIds: w.r.map(String),
      players: w.p.map((p) => ({
        name: String(p.n).slice(0, 24),
        points: (p.s ?? []).map(Number),
        guesses: p.g?.map((x) => (x === null ? null : Number(x))),
      })),
    };
  } catch {
    return null;
  }
}

export function challengeUrl(c: Challenge): string {
  const { origin, pathname } = window.location;
  return `${origin}${pathname}#c=${encodeChallenge(c)}`;
}

/** Challenge in the current URL fragment, if any. */
export function readChallengeFromUrl(): Challenge | null {
  const m = /[#&]c=([A-Za-z0-9_-]+)/.exec(window.location.hash);
  return m ? decodeChallenge(m[1]) : null;
}

/** Parse "mode-topic-level-seed" so a round can be rebuilt with new_round(). */
export function parseRoundId(id: string): { mode: Mode; topic: string; difficulty: Difficulty; seed: number } | null {
  const m = /^([a-z_]+)-([a-z_]+)-([123])-(\d+)$/.exec(id);
  if (!m || !(m[1] in MODE_LABELS)) return null;
  return { mode: m[1] as Mode, topic: m[2], difficulty: Number(m[3]) as Difficulty, seed: Number(m[4]) };
}

export function total(points: number[]): number {
  return points.reduce((a, b) => a + b, 0);
}
