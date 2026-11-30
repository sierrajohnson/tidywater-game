import { useEffect, useRef, useState } from "react";
import Home from "./components/Home";
import Play from "./components/Play";
import Stats from "./components/Stats";
import Summary from "./components/Summary";
import { findInBank, loadBank, nextTopic, pickFromBank, roundKey } from "./game/bank";
import { parseRoundId, readChallengeFromUrl, total } from "./game/challenge";
import { localHistory } from "./game/storage";
import { callR, startR, type RStatus } from "./r/webr";
import { gameLength, type Bank, type Challenge, type CodeCheck, type Difficulty, type Mode, type Round, type RoundResult } from "./types";

type Screen = "home" | "play" | "summary" | "stats";

interface Game {
  mode: Mode;
  difficulty: Difficulty;
  length: number;
  rounds: Round[]; // rounds dealt so far (all of them up front for a challenge)
  pos: number; // round on screen
  results: RoundResult[];
  challenge: Challenge | null;
}

export default function App() {
  const [screen, setScreen] = useState<Screen>("home");
  const [mode, setMode] = useState<Mode>("gut_check");
  const [difficulty, setDifficulty] = useState<Difficulty>(1);
  const [bank, setBank] = useState<Bank | null>(null);
  const [game, setGame] = useState<Game | null>(null);
  const [rStatus, setRStatus] = useState<RStatus>("idle");
  const [rDetail, setRDetail] = useState<string>("");
  const [error, setError] = useState<string>("");
  const [busy, setBusy] = useState(false); // a round is being generated in R
  const [challenge, setChallenge] = useState<Challenge | null>(() => readChallengeFromUrl());
  const [challengeRounds, setChallengeRounds] = useState<Round[] | null>(null);
  const [challengeStatus, setChallengeStatus] = useState("");
  const seen = useRef(new Set<string>());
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

  // Rebuild a challenge's rounds: from the bank where possible, otherwise in R by seed.
  useEffect(() => {
    if (!challenge || !bank) return;
    let cancelled = false;
    const missing = challenge.roundIds.filter((id) => !findInBank(bank, id));
    const needsR = missing.length > 0 || challenge.mode === "code_it";
    if (needsR && !rReady) {
      setChallengeStatus(
        rStatus === "error"
          ? "R failed to load, so this challenge can't be rebuilt."
          : `Waiting for R to load${missing.length ? ` (rebuilds ${missing.length} round${missing.length > 1 ? "s" : ""})` : ""}…`,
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

  async function dealRound(m: Mode, d: Difficulty, played: Round[]): Promise<Round | null> {
    let r: Round | null = null;
    const inGame = new Set(played.map(roundKey));
    const topic = bank ? nextTopic(bank, m, d, played) : undefined;
    if (rReady) {
      setBusy(true);
      try {
        // Live rounds give endless variety; retry a couple of times to avoid repeats within a game.
        for (let i = 0; i < 4; i++) {
          r = await callR<Round>("new_round", { mode: m, difficulty: d, ...(topic ? { topic } : {}) });
          if (!inGame.has(roundKey(r))) break;
        }
      } catch (e) {
        console.warn("Live round failed, using bank", e);
        r = null;
      } finally {
        setBusy(false);
      }
    }
    if (!r && bank) r = pickFromBank(bank, m, d, new Set([...seen.current, ...inGame]), topic);
    if (r) {
      seen.current.add(r.id);
      seen.current.add(roundKey(r));
    }
    return r;
  }

  async function startGame(m: Mode, d: Difficulty) {
    if (busy) return;
    setMode(m);
    setDifficulty(d);
    setError("");
    const first = await dealRound(m, d, []);
    if (!first) {
      setError("No rounds available yet.");
      return;
    }
    setGame({ mode: m, difficulty: d, length: gameLength(m), rounds: [first], pos: 0, results: [], challenge: null });
    setScreen("play");
  }

  function playChallenge() {
    if (!challenge || !challengeRounds) return;
    setGame({
      mode: challenge.mode,
      difficulty: challenge.difficulty,
      length: challengeRounds.length,
      rounds: challengeRounds,
      pos: 0,
      results: [],
      challenge,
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
    });
  }

  async function next() {
    if (!game || busy) return;
    if (game.results.length >= game.length) {
      setScreen("summary");
      return;
    }
    if (game.rounds.length > game.pos + 1) {
      setGame({ ...game, pos: game.pos + 1 }); // challenge: already dealt
      return;
    }
    const r = await dealRound(game.mode, game.difficulty, game.rounds);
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
          mode={mode}
          difficulty={difficulty}
          bankReady={bank !== null}
          rReady={rReady}
          busy={busy}
          challenge={challenge}
          challengeStatus={challengeStatus}
          onStart={(m, d) => void startGame(m, d)}
          onPlayChallenge={playChallenge}
          onDismissChallenge={dismissChallenge}
          onStats={() => setScreen("stats")}
        />
      )}
      {screen === "play" && game && showing && (
        <Play
          key={`${shownIndex}-${showing.id}`}
          round={showing}
          index={shownIndex}
          total={game.length}
          score={total(game.results.map((r) => r.points))}
          friends={game.challenge?.players ?? []}
          busy={busy}
          rReady={rReady}
          checkCode={checkCode}
          onAnswered={recordAnswer}
          onNext={() => void next()}
          onHome={() => setScreen("home")}
        />
      )}
      {screen === "summary" && game && (
        <Summary
          rounds={game.rounds}
          results={game.results}
          challenge={game.challenge}
          onAgain={() => void startGame(game.mode, game.difficulty)}
          onHome={() => setScreen("home")}
        />
      )}
      {screen === "stats" && <Stats rReady={rReady} onHome={() => setScreen("home")} />}
    </main>
  );
}
