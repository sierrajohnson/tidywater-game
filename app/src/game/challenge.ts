import { MODES, type Challenge, type Difficulty, type Mode } from "../types";

// Challenge links: the whole challenge (rounds + everyone's scores) lives in the URL
// fragment, so no server is needed. Round ids encode mode-topic-level-seed, so a
// round missing from the bank can be rebuilt in R. A future live-rooms backend can
// reuse the Challenge shape.

const MAX_PLAYERS = 12;

interface Wire {
  v: 1;
  m: Mode;
  d: Difficulty;
  r: string[];
  p: { n: string; s: number[]; g?: (number | null)[] }[];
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
    v: 1,
    m: c.mode,
    d: c.difficulty,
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
    const w = JSON.parse(fromBase64Url(code)) as Wire;
    if (w.v !== 1 || !(w.m in MODES) || ![1, 2, 3].includes(w.d) || !Array.isArray(w.r) || !Array.isArray(w.p)) {
      return null;
    }
    return {
      mode: w.m,
      difficulty: w.d,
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
  if (!m || !(m[1] in MODES)) return null;
  return { mode: m[1] as Mode, topic: m[2], difficulty: Number(m[3]) as Difficulty, seed: Number(m[4]) };
}

export function total(points: number[]): number {
  return points.reduce((a, b) => a + b, 0);
}
