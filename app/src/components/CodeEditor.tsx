import { useState, type KeyboardEvent } from "react";
import { scoreRound } from "../game/score";
import type { CodeCheck, FnHelp, Round } from "../types";
import DocsPanel from "./DocsPanel";

interface Props {
  round: Round & { input: Extract<Round["input"], { type: "code" }> };
  rReady: boolean;
  check: (code: string) => Promise<CodeCheck>;
  getHelp: (fn: string) => Promise<FnHelp>;
  listHelpFns: () => Promise<string[]>;
  onDone: (points: number, value: number | null) => void;
}

const MAX_TRIES = 3;
const TRY_FACTOR = [1, 0.7, 0.4];

// Player writes R; webR runs it via twgame::check_code(), which returns the value
// and hints. Up to 3 tries; later tries are worth less.
export default function CodeEditor({ round, rReady, check, getHelp, listHelpFns, onDone }: Props) {
  const [code, setCode] = useState(round.input.starter);
  const [tries, setTries] = useState(0);
  const [result, setResult] = useState<CodeCheck | null>(null);
  const [running, setRunning] = useState(false);
  const [done, setDone] = useState(false);
  const [docsHint, setDocsHint] = useState(false); // after a wrong try

  async function run() {
    setRunning(true);
    try {
      const res = await check(code);
      const raw = res.value === null ? 0 : scoreRound(round, res.value);
      const n = tries + 1;
      setTries(n);
      setResult(res);
      if (raw === 100 || n >= MAX_TRIES) {
        setDone(true);
        onDone(Math.round(raw * TRY_FACTOR[n - 1]), res.value);
      } else {
        setDocsHint(true); // open the docs on the function the task needs
      }
    } catch (e) {
      setResult({ ran: false, value: null, feedback: [`Couldn't run R: ${String(e)}`] });
    } finally {
      setRunning(false);
    }
  }

  function onKey(e: KeyboardEvent<HTMLTextAreaElement>) {
    if (e.key === "Tab" && !e.shiftKey) {
      e.preventDefault();
      const el = e.currentTarget;
      const { selectionStart: s, selectionEnd: t } = el;
      setCode(code.slice(0, s) + "  " + code.slice(t));
      requestAnimationFrame(() => el.setSelectionRange(s + 2, s + 2));
    } else if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) {
      e.preventDefault();
      if (!done && rReady && !running) void run();
    }
  }

  const unit = round.input.unit ? ` ${round.input.unit}` : "";

  return (
    <div className="code-it">
      <p className="meta">Already run for you:</p>
      <pre className="code">{round.input.setup}</pre>
      {docsHint && !done && (
        <p className="meta">Hint: the docs for {round.reference.fn}() are open below.</p>
      )}
      <DocsPanel
        key={docsHint ? "hint" : "start"}
        rReady={rReady}
        startOpen={docsHint}
        initial={docsHint || round.difficulty === 1 ? round.reference.fn : ""}
        getHelp={getHelp}
        listHelpFns={listHelpFns}
      />
      <textarea
        className="editor"
        value={code}
        onChange={(e) => setCode(e.target.value)}
        onKeyDown={onKey}
        disabled={done}
        spellCheck={false}
        autoCapitalize="off"
        autoCorrect="off"
        rows={Math.max(5, code.split("\n").length + 1)}
        aria-label="Your R code"
      />
      {!done && (
        <div className="actions">
          <button className="primary" disabled={!rReady || running} onClick={() => void run()}>
            {!rReady ? "Waiting for R…" : running ? "Running…" : `Run and check (${MAX_TRIES - tries} ${MAX_TRIES - tries === 1 ? "try" : "tries"} left)`}
          </button>
          {tries > 0 && (
            <button
              onClick={() => {
                setDone(true);
                onDone(0, result?.value ?? null);
              }}
            >
              Show answer
            </button>
          )}
        </div>
      )}
      {result && !done && (
        <div className="hints">
          <p>
            {result.value !== null ? `Your code returned ${Number(result.value.toPrecision(4))}${unit}. Not quite.` : "No number came back."}
          </p>
          <ul>
            {result.feedback.map((f) => (
              <li key={f}>{f}</li>
            ))}
          </ul>
        </div>
      )}
      {result && done && result.feedback.length > 0 && scoreRound(round, result.value ?? NaN) < 100 && (
        <ul className="hints">
          {result.feedback.map((f) => (
            <li key={f}>{f}</li>
          ))}
        </ul>
      )}
    </div>
  );
}
