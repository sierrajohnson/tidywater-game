import { useState } from "react";
import { total } from "../game/challenge";
import { MODES, gameLength, type Challenge, type Difficulty, type Mode } from "../types";

interface Props {
  mode: Mode;
  difficulty: Difficulty;
  bankReady: boolean;
  rReady: boolean;
  busy: boolean;
  challenge: Challenge | null;
  challengeStatus: string; // e.g. "Waiting for R to rebuild 2 rounds"
  onStart: (mode: Mode, difficulty: Difficulty) => void;
  onPlayChallenge: () => void;
  onDismissChallenge: () => void;
  onStats: () => void;
}

export default function Home(props: Props) {
  const { bankReady, rReady, busy, challenge, challengeStatus, onStart, onPlayChallenge, onDismissChallenge, onStats } = props;
  const [m, setM] = useState<Mode>(props.mode);
  const [d, setD] = useState<Difficulty>(props.difficulty);
  const needsR = MODES[m].needsR && !rReady;

  return (
    <section className="home">
      <h1>Learn water chemistry with tidywater</h1>

      {challenge && (
        <div className="banner">
          <strong>
            {challenge.players.length === 1
              ? `${challenge.players[0].name} challenged you`
              : `${challenge.players.length} players challenged you`}
          </strong>
          <span>
            {MODES[challenge.mode].label} · level {challenge.difficulty} · best{" "}
            {Math.max(...challenge.players.map((p) => total(p.points)))}/{100 * challenge.roundIds.length}
          </span>
          {challengeStatus && <span className="meta">{challengeStatus}</span>}
          <div className="actions">
            <button className="primary" disabled={busy || challengeStatus !== ""} onClick={onPlayChallenge}>
              Accept challenge
            </button>
            <button onClick={onDismissChallenge}>Not now</button>
          </div>
        </div>
      )}

      <div className="modes">
        {(Object.keys(MODES) as Mode[]).map((key) => (
          <button key={key} className={`card ${m === key ? "selected" : ""}`} onClick={() => setM(key)}>
            <strong>{MODES[key].label}</strong>
            <span>{MODES[key].blurb}</span>
          </button>
        ))}
      </div>
      <div className="levels" role="radiogroup" aria-label="Level">
        {([1, 2, 3] as Difficulty[]).map((lvl) => (
          <button key={lvl} role="radio" aria-checked={d === lvl} className={d === lvl ? "selected" : ""} onClick={() => setD(lvl)}>
            <strong>Level {lvl}</strong>
            <span>{MODES[m].levels[lvl - 1]}</span>
          </button>
        ))}
      </div>
      <button className="primary" disabled={!bankReady || busy || needsR} onClick={() => onStart(m, d)}>
        {!bankReady ? "Loading…" : busy ? "Building round…" : needsR ? "Waiting for R to load…" : `Play ${gameLength(m)} rounds`}
      </button>
      <button className="link" onClick={onStats}>Your stats</button>
      <p className="disclaimer">
        Answers come from tidywater models, which vary in accuracy and applicability. For learning only.
      </p>
    </section>
  );
}
