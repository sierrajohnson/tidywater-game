import { useState } from "react";
import { MODES, type Difficulty, type Mode } from "../types";

interface Props {
  mode: Mode;
  difficulty: Difficulty;
  bankReady: boolean;
  busy: boolean;
  onStart: (mode: Mode, difficulty: Difficulty) => void;
  onStats: () => void;
}

export default function Home({ mode, difficulty, bankReady, busy, onStart, onStats }: Props) {
  const [m, setM] = useState<Mode>(mode);
  const [d, setD] = useState<Difficulty>(difficulty);

  return (
    <section className="home">
      <h1>Learn water chemistry with tidywater</h1>
      <div className="modes">
        {(Object.keys(MODES) as Mode[]).map((key) => (
          <button key={key} className={`card ${m === key ? "selected" : ""}`} onClick={() => setM(key)}>
            <strong>{MODES[key].label}</strong>
            <span>{MODES[key].blurb}</span>
          </button>
        ))}
      </div>
      <div className="levels" role="radiogroup" aria-label="Difficulty">
        {([1, 2, 3] as Difficulty[]).map((lvl) => (
          <button key={lvl} className={d === lvl ? "selected" : ""} onClick={() => setD(lvl)}>
            Level {lvl}
          </button>
        ))}
      </div>
      <button className="primary" disabled={!bankReady || busy} onClick={() => onStart(m, d)}>
        {!bankReady ? "Loading…" : busy ? "Building round…" : "Play"}
      </button>
      <button className="link" onClick={onStats}>Your stats</button>
      <p className="disclaimer">
        Answers come from tidywater models, which vary in accuracy and applicability. For learning only.
      </p>
    </section>
  );
}
