import { useEffect, useRef, useState } from "react";
import Home from "./components/Home";
import Play from "./components/Play";
import Stats from "./components/Stats";
import { loadBank, pickFromBank } from "./game/bank";
import { localHistory } from "./game/storage";
import { callR, startR, type RStatus } from "./r/webr";
import type { Bank, Difficulty, Mode, Round } from "./types";

type Screen = "home" | "play" | "stats";

export default function App() {
  const [screen, setScreen] = useState<Screen>("home");
  const [mode, setMode] = useState<Mode>("call_it");
  const [difficulty, setDifficulty] = useState<Difficulty>(1);
  const [bank, setBank] = useState<Bank | null>(null);
  const [round, setRound] = useState<Round | null>(null);
  const [rStatus, setRStatus] = useState<RStatus>("idle");
  const [rDetail, setRDetail] = useState<string>("");
  const [error, setError] = useState<string>("");
  const [busy, setBusy] = useState(false); // a live round is being generated in R
  const seen = useRef(new Set<string>());

  // Bank first (instant play), then start webR in the background for live rounds.
  useEffect(() => {
    loadBank().then(setBank).catch((e: unknown) => setError(String(e)));
    startR((s, d) => {
      setRStatus(s);
      setRDetail(d ?? "");
    }).catch(() => undefined); // status already set to "error"; bank keeps the game playable
  }, []);

  async function nextRound(m: Mode = mode, d: Difficulty = difficulty) {
    if (busy) return;
    setError("");
    let r: Round | null = null;
    if (rStatus === "ready") {
      setBusy(true);
      try {
        r = await callR<Round>("new_round", { mode: m, difficulty: d });
      } catch (e) {
        console.warn("Live round failed, using bank", e);
      } finally {
        setBusy(false);
      }
    }
    if (!r && bank) r = pickFromBank(bank, m, d, seen.current);
    if (!r) {
      setError("No rounds available yet.");
      return;
    }
    seen.current.add(r.id);
    setRound(r);
    setScreen("play");
  }

  function start(m: Mode, d: Difficulty) {
    setMode(m);
    setDifficulty(d);
    void nextRound(m, d);
  }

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
          busy={busy}
          onStart={start}
          onStats={() => setScreen("stats")}
        />
      )}
      {screen === "play" && round && (
        <Play
          key={round.id}
          round={round}
          busy={busy}
          onAnswered={(points) =>
            localHistory.add({
              roundId: round.id,
              mode: round.mode,
              topic: round.topic,
              difficulty: round.difficulty,
              points,
              at: new Date().toISOString(),
            })
          }
          onNext={() => void nextRound()}
          onHome={() => setScreen("home")}
        />
      )}
      {screen === "stats" && <Stats rReady={rStatus === "ready"} onHome={() => setScreen("home")} />}
    </main>
  );
}
