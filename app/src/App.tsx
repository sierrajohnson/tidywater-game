import { useEffect, useRef, useState } from "react";
import Home from "./components/Home";
import Play from "./components/Play";
import Stats from "./components/Stats";
import Summary from "./components/Summary";
import { findInBank, loadBank, nextTopic, pickFromBank, randomSeed, roundKey } from "./game/bank";
import { parseRoundId, readChallengeFromUrl, total } from "./game/challenge";
import { getLevel, nextLevel, setLevel } from "./game/levels";
import { practiceReport, weakSpotRounds } from "./game/practice";
import { addSeen, localHistory, readSeen } from "./game/storage";
import { callR, startR, type RStatus } from "./r/webr";
import {
  GAMES,
  LEARN_GAMES,
  gameLength,
  type Bank,
  type Challenge,
  type CodeCheck,
  type Difficulty,
  type FnHelp,
  type Explanation,
  type GameType,
  type LearnGame,
  type Mode,
  type Round,
  type RoundResult,
  type Tier,
} from "./types";

type Screen = "home" | "play" | "summary" | "stats";

export interface Game {
  type: GameType;
  tier: Tier | null; // fun games: chosen by the player
  level: Difficulty | null; // learning games: tracked by the app
  length: number;
  rounds: Round[]; // rounds dealt so far (all of them up front for a challenge)
  pos: number; // round on screen
  results: RoundResult[];
  challenge: Challenge | null;
  levelChange: { from: Difficulty; to: Difficulty } | null; // set when a learning game ends
  practice?: boolean; // weak-spots set: rounds picked from the report, level unchanged
}

function pick<T>(xs: T[]): T {
  return xs[Math.floor(Math.random() * xs.length)];
}

function readLevels(): Record<LearnGame, Difficulty> {
  return Object.fromEntries(LEARN_GAMES.map((g) => [g, getLevel(g)])) as Record<LearnGame, Difficulty>;
}

/** "Gut check · hard" or "Code it · level 2". */
export function gameTag(game: Pick<Game, "type" | "tier" | "level" | "practice">): string {
  const label = GAMES[game.type].label;
  if (game.practice) return `${label} · weak spots`;
  return game.tier ? `${label} · ${game.tier}` : `${label} · level ${game.level}`;
}

/** Weak skills per learning game, for the Home buttons. */
async function readWeak(): Promise<Record<LearnGame, number>> {
  const history = await localHistory.all();
  return Object.fromEntries(
    LEARN_GAMES.map((g) => [g, practiceReport(history, GAMES[g].modes).practice.length]),
  ) as Record<LearnGame, number>;
}

export default function App() {
  const [screen, setScreen] = useState<Screen>("home");
  const [bank, setBank] = useState<Bank | null>(null);
  const [game, setGame] = useState<Game | null>(null);
  const [levels, setLevels] = useState(readLevels);
  const [weak, setWeak] = useState<Record<LearnGame, number>>({ functions: 0, code_it: 0 });
  const [rStatus, setRStatus] = useState<RStatus>("idle");
  const [rDetail, setRDetail] = useState<string>("");
  const [error, setError] = useState<string>("");
  const [busy, setBusy] = useState(false); // a round is being generated in R
  const [challenge, setChallenge] = useState<Challenge | null>(() => readChallengeFromUrl());
  const [challengeRounds, setChallengeRounds] = useState<Round[] | null>(null);
  const [challengeStatus, setChallengeStatus] = useState("");
  const seen = useRef(new Set<string>(readSeen()));
  const rReady = rStatus === "ready";

  // Bank first (instant play), then start webR in the background for live rounds.
  useEffect(() => {
    loadBank().then(setBank).catch((e: unknown) => setError(String(e)));
    startR((s, d) => {
      setRStatus(s);
      setRDetail(d ?? "");
    }).catch(() => undefined); // status already set to "error"; bank keeps the game playable

    // A challenge link opened while the app is already open.
    const onHash = () => {
      const c = readChallengeFromUrl();
      if (c) {
        setChallenge(c);
        setChallengeRounds(null);
        setScreen("home");
      }
    };
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);

  // Weak-spot counts for Home, refreshed whenever Home is shown.
  useEffect(() => {
    if (screen === "home") void readWeak().then(setWeak);
  }, [screen]);

  // Rebuild a challenge's rounds: from the bank where possible, otherwise in R by seed.
  useEffect(() => {
    if (!challenge || !bank) return;
    let cancelled = false;
    const missing = challenge.roundIds.filter((id) => !findInBank(bank, id));
    if (missing.length > 0 && !rReady) {
      setChallengeStatus(
        rStatus === "error"
          ? "R failed to load, so this challenge can't be rebuilt."
          : `Waiting for R to load (rebuilds ${missing.length} round${missing.length > 1 ? "s" : ""})…`,
      );
      return;
    }
    setChallengeStatus("Preparing rounds…");
    void (async () => {
      try {
        const rounds: Round[] = [];
        for (const id of challenge.roundIds) {
          const hit = findInBank(bank, id);
          if (hit) {
            rounds.push(hit);
            continue;
          }
          const p = parseRoundId(id);
          if (!p) throw new Error(`Bad round id ${id}`);
          rounds.push(await callR<Round>("new_round", p));
        }
        if (!cancelled) {
          setChallengeRounds(rounds);
          setChallengeStatus("");
        }
      } catch (e) {
        if (!cancelled) setChallengeStatus(`Couldn't rebuild this challenge: ${String(e)}`);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [challenge, bank, rReady, rStatus]);

  async function dealRound(type: GameType, tier: Tier | null, level: Difficulty | null, played: Round[]): Promise<Round | null> {
    const info = GAMES[type];
    // Mixed games (Function practice) alternate round modes: use the one dealt least so far.
    const count = (m: Mode) => played.filter((r) => r.mode === m).length;
    const fewest = Math.min(...info.modes.map(count));
    const m = pick(info.modes.filter((x) => count(x) === fewest));
    const d: Difficulty = level ?? (info.kind === "fun" && tier ? pick(info.tiers[tier].levels) : 1);

    let r: Round | null = null;
    const inGame = new Set(played.map(roundKey));
    const topic = bank ? nextTopic(bank, m, d, played.filter((x) => x.mode === m)) : undefined;
    if (rReady) {
      setBusy(true);
      try {
        // Live rounds give endless variety; retry a couple of times to avoid repeats within a game.
        for (let i = 0; i < 4; i++) {
          r = await callR<Round>("new_round", { mode: m, difficulty: d, seed: randomSeed(), ...(topic ? { topic } : {}) });
          if (!inGame.has(roundKey(r))) break;
        }
      } catch (e) {
        console.warn("Live round failed, using bank", e);
        r = null;
      } finally {
        setBusy(false);
      }
    }
    if (!r && bank) {
      r = pickFromBank(bank, m, d, new Set([...seen.current, ...inGame]), topic);
      addSeen(r.id);
    }
    if (r) {
      seen.current.add(r.id);
      seen.current.add(roundKey(r));
    }
    return r;
  }

  async function startGame(type: GameType, tier: Tier | null) {
    if (busy) return;
    setError("");
    const level = GAMES[type].kind === "learn" ? getLevel(type as LearnGame) : null;
    const first = await dealRound(type, tier, level, []);
    if (!first) {
      setError("No rounds available yet.");
      return;
    }
    setGame({
      type,
      tier,
      level,
      length: gameLength(type),
      rounds: [first],
      pos: 0,
      results: [],
      challenge: null,
      levelChange: null,
    });
    setScreen("play");
  }

  // Up to 5 bank rounds that drill the skills in the report's "practice" list.
  async function startPractice(type: LearnGame) {
    if (busy || !bank) return;
    setError("");
    const report = practiceReport(await localHistory.all(), GAMES[type].modes);
    const rounds = weakSpotRounds(bank.rounds, report.practice, GAMES[type].modes, getLevel(type));
    if (rounds.length === 0) {
      setError("No weak spots to practice yet. Play a few more rounds first.");
      return;
    }
    rounds.forEach((r) => seen.current.add(r.id));
    setGame({
      type,
      tier: null,
      level: getLevel(type),
      length: rounds.length,
      rounds,
      pos: 0,
      results: [],
      challenge: null,
      levelChange: null,
      practice: true,
    });
    setScreen("play");
  }

  function playChallenge() {
    if (!challenge || !challengeRounds) return;
    setGame({
      type: challenge.game,
      tier: challenge.tier,
      level: null,
      length: challengeRounds.length,
      rounds: challengeRounds,
      pos: 0,
      results: [],
      challenge,
      levelChange: null,
    });
    dismissChallenge();
    setScreen("play");
  }

  function dismissChallenge() {
    setChallenge(null);
    setChallengeRounds(null);
    setChallengeStatus("");
    history.replaceState(null, "", window.location.pathname + window.location.search);
  }

  function recordAnswer(points: number, response: string | number) {
    if (!game) return;
    const round = game.rounds[game.pos];
    if (game.results.length > game.pos) return;
    setGame({ ...game, results: [...game.results, { roundId: round.id, points, response }] });
    void localHistory.add({
      roundId: round.id,
      mode: round.mode,
      topic: round.topic,
      difficulty: round.difficulty,
      points,
      at: new Date().toISOString(),
      fn: round.reference.fn,
    });
  }

  function finishGame(g: Game) {
    let levelChange: Game["levelChange"] = null;
    if (GAMES[g.type].kind === "learn" && g.level && !g.practice) {
      const to = nextLevel(g.level, g.results.map((r) => r.points));
      setLevel(g.type as LearnGame, to);
      setLevels(readLevels());
      levelChange = { from: g.level, to };
    }
    setGame({ ...g, levelChange });
    setScreen("summary");
  }

  async function next() {
    if (!game || busy) return;
    if (game.results.length >= game.length) {
      finishGame(game);
      return;
    }
    if (game.rounds.length > game.pos + 1) {
      setGame({ ...game, pos: game.pos + 1 }); // challenge: already dealt
      return;
    }
    const r = await dealRound(game.type, game.tier, game.level, game.rounds);
    if (!r) {
      setError("No rounds available.");
      return;
    }
    setGame({ ...game, rounds: [...game.rounds, r], pos: game.pos + 1 });
  }

  async function checkCode(code: string): Promise<CodeCheck> {
    const round = game!.rounds[game!.pos];
    if (round.input.type !== "code") throw new Error("Not a code round");
    return callR<CodeCheck>("check_code", { setup: round.input.setup, solution: round.code, code });
  }

  const getHelp = (fn: string) => callR<FnHelp>("fn_help", { fn });
  const listHelpFns = () => callR<string[]>("help_fns");
  const explain = (code: string) => callR<Explanation>("explain_code", { code });

  const showing = game ? game.rounds[game.pos] : null;
  const shownIndex = game ? game.pos : 0;

  return (
    <main className="app">
      <header className="topbar">
        <button className="link" onClick={() => setScreen("home")}>tidywater game</button>
        <span className={`rstatus rstatus-${rStatus}`} title={rDetail}>
          R: {rStatus === "loading" ? rDetail || "loading" : rStatus}
        </span>
      </header>

      {error && <p className="error">{error}</p>}

      {screen === "home" && (
        <Home
          levels={levels}
          weak={weak}
          onPractice={(g) => void startPractice(g)}
          bankReady={bank !== null}
          rReady={rReady}
          busy={busy}
          challenge={challenge}
          challengeStatus={challengeStatus}
          onStart={(t, tier) => void startGame(t, tier)}
          onPlayChallenge={playChallenge}
          onDismissChallenge={dismissChallenge}
          onStats={() => setScreen("stats")}
        />
      )}
      {screen === "play" && game && showing && (
        <Play
          key={`${shownIndex}-${showing.id}`}
          round={showing}
          tag={gameTag(game)}
          retry={GAMES[game.type].kind === "learn"}
          index={shownIndex}
          total={game.length}
          score={total(game.results.map((r) => r.points))}
          friends={game.challenge?.players ?? []}
          busy={busy}
          rReady={rReady}
          checkCode={checkCode}
          getHelp={getHelp}
          listHelpFns={listHelpFns}
          explain={explain}
          onAnswered={recordAnswer}
          onNext={() => void next()}
          onHome={() => setScreen("home")}
        />
      )}
      {screen === "summary" && game && (
        <Summary
          game={game}
          onAgain={() => void (game.practice ? startPractice(game.type as LearnGame) : startGame(game.type, game.tier))}
          onPractice={() => void startPractice(game.type as LearnGame)}
          onHome={() => setScreen("home")}
        />
      )}
      {screen === "stats" && <Stats rReady={rReady} onHome={() => setScreen("home")} />}
    </main>
  );
}
