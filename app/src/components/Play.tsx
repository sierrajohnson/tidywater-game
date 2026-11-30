import { useState } from "react";
import { scoreRound } from "../game/score";
import { MODES, type Round } from "../types";
import WaterTable from "./WaterTable";

interface Props {
  round: Round;
  busy: boolean;
  onAnswered: (points: number) => void;
  onNext: () => void;
  onHome: () => void;
}

export default function Play({ round, busy, onAnswered, onNext, onHome }: Props) {
  const [text, setText] = useState("");
  const [response, setResponse] = useState<string | number | null>(null);
  const [points, setPoints] = useState<number | null>(null);
  const [showCode, setShowCode] = useState(false);

  function submit(value: string | number) {
    if (points !== null) return;
    const p = scoreRound(round, value);
    setResponse(value);
    setPoints(p);
    onAnswered(p);
  }

  const answered = points !== null;
  const unit = round.answer.unit ? ` ${round.answer.unit}` : "";

  return (
    <section className="play">
      <p className="meta">
        {MODES[round.mode].label} · {round.topic} · level {round.difficulty}
      </p>
      <h2>{round.prompt}</h2>
      {round.water && <WaterTable water={round.water} />}

      {round.input.type === "choice" ? (
        <div className="choices">
          {round.input.choices.map((c) => (
            <button
              key={c}
              disabled={answered}
              className={answered ? (c === round.answer.value ? "right" : c === response ? "wrong" : "") : ""}
              onClick={() => submit(c)}
            >
              <code>{c}()</code>
            </button>
          ))}
        </div>
      ) : (
        <form
          className="numeric"
          // step is only a spinner increment; let any number through and let scoring judge it.
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            if (text.trim() !== "") submit(Number(text));
          }}
        >
          <input
            type="number"
            inputMode="decimal"
            min={round.input.min}
            max={round.input.max}
            step={round.input.step}
            value={text}
            disabled={answered}
            onChange={(e) => setText(e.target.value)}
            aria-label="Your answer"
          />
          <span className="unit">{round.input.unit}</span>
          <button className="primary" type="submit" disabled={answered || text.trim() === ""}>
            Submit
          </button>
        </form>
      )}

      {answered && (
        <div className={`feedback ${points! >= 80 ? "good" : points! > 0 ? "close" : "miss"}`}>
          <p className="points">{points} points</p>
          {round.input.type === "number" && (
            <p>
              Model answer: <strong>{round.answer.value}{unit}</strong> (you said {response}{unit})
            </p>
          )}
          <p>{round.explanation}</p>
          <button className="link" onClick={() => setShowCode(!showCode)}>
            {showCode ? "Hide" : "Show"} the R code
          </button>
          {showCode && <pre className="code">{round.code}</pre>}
          <a href={round.reference.url} target="_blank" rel="noreferrer">
            {round.reference.fn}() reference
          </a>
          <div className="actions">
            <button className="primary" disabled={busy} onClick={onNext}>
              {busy ? "Building round…" : "Next"}
            </button>
            <button onClick={onHome}>Home</button>
          </div>
        </div>
      )}
    </section>
  );
}
