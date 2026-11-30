import { useState } from "react";
import { RETRY_FACTOR, scoreRound } from "../game/score";
import { bugReportUrl } from "../game/report";
import type { ChallengePlayer, CodeCheck, Explanation, FnHelp, Round } from "../types";
import CodeEditor from "./CodeEditor";
import Explain from "./Explain";
import Mystery from "./Mystery";
import NumberLine from "./NumberLine";
import WaterTable from "./WaterTable";

interface Props {
  round: Round;
  tag: string; // e.g. "Gut check · hard"
  retry: boolean; // learning games: a wrong first answer gets a docs hint and another try
  index: number; // 0-based position in the game
  total: number; // rounds in the game
  score: number; // points so far this game
  friends: ChallengePlayer[];
  busy: boolean;
  rReady: boolean;
  checkCode: (code: string) => Promise<CodeCheck>;
  getHelp: (fn: string) => Promise<FnHelp>;
  listHelpFns: () => Promise<string[]>;
  explain: (code: string) => Promise<Explanation>;
  onAnswered: (points: number, response: string | number) => void;
  onNext: () => void;
  onHome: () => void;
}

function Snippet({ code, fill }: { code: string; fill?: string }) {
  const [before, after] = code.split("____");
  return (
    <pre className="code snippet">
      {before}
      <mark>{fill ?? "____"}</mark>
      {after}
    </pre>
  );
}

export default function Play(props: Props) {
  const { round, tag, retry, index, total, score, friends, busy, rReady, checkCode, getHelp, listHelpFns, explain, onAnswered, onNext, onHome } = props;
  const [text, setText] = useState("");
  const [pin, setPin] = useState<number | null>(null);
  const [response, setResponse] = useState<string | number | null>(null);
  const [points, setPoints] = useState<number | null>(null);
  const [showCode, setShowCode] = useState(false);
  const [miss, setMiss] = useState<{ value: string | number; hint: string } | null>(null); // wrong first try

  function finish(p: number, value: string | number) {
    if (points !== null) return;
    setResponse(value);
    setPoints(p);
    onAnswered(p, value);
  }
  function submit(value: string | number) {
    const p = scoreRound(round, value);
    if (miss) {
      finish(Math.round(p * RETRY_FACTOR), value);
      return;
    }
    // Learning games: a wrong first answer gets a hint from the docs and one more try.
    const hint = retry && p < 100 ? (round.hint?.choices?.[String(value)] ?? round.hint?.text ?? null) : null;
    if (hint) {
      setMiss({ value, hint });
      setText("");
      return;
    }
    finish(p, value);
  }

  const answered = points !== null;
  const input = round.input;
  const unit = round.answer.unit ? ` ${round.answer.unit}` : "";
  const isLast = index + 1 >= total;
  const fnLabel = (c: string) => (round.mode === "which_function" ? `${c}()` : c);
  const numeric = input.type === "line" || input.type === "number" || input.type === "code";

  return (
    <section className="play">
      <p className="meta">
        {tag} · round {index + 1}/{total} · {score} pts
      </p>
      <h2>{round.prompt}</h2>
      {round.water && <WaterTable water={round.water} />}

      {input.type === "choice" && (
        <>
          {input.snippet && <Snippet code={input.snippet} fill={answered ? String(response) : undefined} />}
          <div className="choices">
            {input.choices.map((c) => (
              <button
                key={c}
                disabled={answered || c === miss?.value}
                className={
                  answered ? (c === round.answer.value ? "right" : c === response || c === miss?.value ? "wrong" : "") : c === miss?.value ? "wrong" : ""
                }
                onClick={() => submit(c)}
              >
                <code>{fnLabel(c)}</code>
              </button>
            ))}
          </div>
        </>
      )}

      {input.type === "text" && (
        <>
          <Snippet code={input.snippet} fill={answered ? String(response) : text || undefined} />
          <form
            className="numeric"
            onSubmit={(e) => {
              e.preventDefault();
              if (text.trim() !== "") submit(text);
            }}
          >
            <input
              className="mono"
              value={text}
              disabled={answered}
              onChange={(e) => setText(e.target.value)}
              aria-label="Fill the blank"
              placeholder="type the missing piece"
              autoComplete="off"
              autoCapitalize="off"
              spellCheck={false}
            />
            <button className="primary" type="submit" disabled={answered || text.trim() === ""}>
              {miss ? "Try again" : "Submit"}
            </button>
          </form>
        </>
      )}

      {miss && !answered && (
        <div className="hint-box">
          <strong>
            Not quite{input.type === "text" ? <> (you typed <code>{String(miss.value)}</code>)</> : null}. A hint from the docs:
          </strong>
          <p>{miss.hint}</p>
          <div className="actions">
            <span className="meta">Try again for half points.</span>
            <button className="link" onClick={() => finish(0, miss.value)}>Show answer</button>
          </div>
        </div>
      )}

      {input.type === "line" && (
        <>
          <NumberLine
            min={input.min}
            max={input.max}
            step={input.step}
            unit={input.unit}
            markers={input.markers}
            value={pin}
            onChange={answered ? undefined : setPin}
            answer={answered ? Number(round.answer.value) : undefined}
            friends={
              answered
                ? friends.flatMap((f) => {
                    const g = f.guesses?.[index];
                    return g === null || g === undefined ? [] : [{ name: f.name, value: g }];
                  })
                : []
            }
          />
          {!answered && (
            <button className="primary" disabled={pin === null} onClick={() => pin !== null && submit(pin)}>
              Lock in
            </button>
          )}
        </>
      )}

      {input.type === "number" && (
        <form
          className="numeric"
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            if (text.trim() !== "") submit(Number(text));
          }}
        >
          <input
            type="number"
            inputMode="decimal"
            value={text}
            disabled={answered}
            onChange={(e) => setText(e.target.value)}
            aria-label="Your answer"
          />
          <span className="unit">{input.unit}</span>
          <button className="primary" type="submit" disabled={answered || text.trim() === ""}>
            Submit
          </button>
        </form>
      )}

      {input.type === "mystery" && (
        <Mystery
          round={round as Round & { input: typeof input }}
          onDone={(guesses) => submit(guesses.join(","))}
        />
      )}

      {input.type === "code" && (
        <CodeEditor
          round={round as Round & { input: typeof input }}
          rReady={rReady}
          check={checkCode}
          getHelp={getHelp}
          listHelpFns={listHelpFns}
          onDone={(p, value) => finish(p, value ?? "")}
        />
      )}

      {answered && (
        <div className={`feedback ${points! >= 80 ? "good" : points! > 0 ? "close" : "miss"}`}>
          <p className="points">{points} points</p>
          {numeric && (
            <p>
              Model answer: <strong>{round.answer.value}{unit}</strong>
              {response !== "" && input.type !== "line" && (
                <> (you: {typeof response === "number" ? Number(response.toPrecision(4)) : response}{unit})</>
              )}
            </p>
          )}
          {!numeric && (input.type === "mystery" ? points === 0 : points! < 100) && (
            <p>
              Answer: <code>{fnLabel(String(round.answer.value))}</code>
            </p>
          )}
          {friends.length > 0 && (
            <p className="meta">
              {friends.map((f) => `${f.name}: ${f.points[index] ?? "–"}`).join(" · ")}
            </p>
          )}
          <p>{round.explanation}</p>
          <button className="link" onClick={() => setShowCode(!showCode)}>
            {showCode ? "Hide" : "Show"} the R code
          </button>
          {showCode && <pre className="code">{round.code}</pre>}
          <Explain code={round.code} rReady={rReady} explain={explain} />
          <a href={round.reference.url} target="_blank" rel="noreferrer">
            {round.reference.fn}() reference
          </a>
          <div className="actions">
            <button className="primary" disabled={busy} onClick={onNext}>
              {busy ? "Building round…" : isLast ? "See results" : "Next"}
            </button>
            <button onClick={onHome}>Quit</button>
          </div>
        </div>
      )}
      <p className="report">
        <a href={bugReportUrl({ game: tag, round, response })} target="_blank" rel="noreferrer">
          🐞 Report a problem with this question
        </a>
      </p>
    </section>
  );
}
