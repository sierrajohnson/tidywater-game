import { useState } from "react";
import { mysteryTiles, type TileState } from "../game/score";
import type { MysteryEntry, Round } from "../types";

interface Props {
  round: Round & { input: Extract<Round["input"], { type: "mystery" }> };
  onDone: (guesses: string[]) => void;
}

const COLS: { key: keyof MysteryEntry; label: string }[] = [
  { key: "family", label: "Verb" },
  { key: "target", label: "Works on" },
  { key: "process", label: "Process" },
  { key: "returns", label: "Returns" },
  { key: "n_args", label: "Args" },
];

const ARROW: Record<TileState, string> = { match: "", miss: "", higher: " ↑", lower: " ↓" };

// Wordle-style: each guess shows which attributes match the hidden function.
export default function Mystery({ round, onDone }: Props) {
  const { catalog, max_guesses, clue, clue_after } = round.input;
  const answer = catalog.find((c) => c.fn === round.answer.value)!;
  const [guesses, setGuesses] = useState<MysteryEntry[]>([]);
  const [text, setText] = useState("");
  const [error, setError] = useState("");

  const solved = guesses.some((g) => g.fn === answer.fn);
  const over = solved || guesses.length >= max_guesses;
  const showClue = clue !== null && clue_after !== null && guesses.length >= clue_after;

  function guess() {
    const name = text.trim().replace(/\(\s*\)$/, "");
    const entry = catalog.find((c) => c.fn === name);
    if (!entry) {
      setError(`"${name}" isn't in the list. Pick a function from the suggestions.`);
      return;
    }
    if (guesses.some((g) => g.fn === entry.fn)) {
      setError("Already guessed.");
      return;
    }
    const next = [...guesses, entry];
    setGuesses(next);
    setText("");
    setError("");
    if (entry.fn === answer.fn || next.length >= max_guesses) onDone(next.map((g) => g.fn));
  }

  return (
    <div className="mystery">
      {showClue && <p className="clue">Clue: {clue}</p>}
      <div className="mystery-grid" role="table" aria-label="Your guesses">
        <div className="mystery-row head" role="row">
          <span role="columnheader">Function</span>
          {COLS.map((c) => (
            <span key={c.key} role="columnheader">{c.label}</span>
          ))}
        </div>
        {guesses.map((g) => {
          const t = mysteryTiles(g, answer);
          return (
            <div key={g.fn} className="mystery-row" role="row">
              <span role="cell" className={`tile ${t.fn}`}><code>{g.fn}</code></span>
              {COLS.map((c) => (
                <span key={c.key} role="cell" className={`tile ${t[c.key]}`}>
                  {String(g[c.key])}
                  {ARROW[t[c.key]]}
                </span>
              ))}
            </div>
          );
        })}
        {Array.from({ length: max_guesses - guesses.length }, (_, i) => (
          <div key={`empty-${i}`} className="mystery-row empty" role="row">
            <span role="cell" className="tile" />
            {COLS.map((c) => (
              <span key={c.key} role="cell" className="tile" />
            ))}
          </div>
        ))}
      </div>
      {!over && (
        <form
          className="numeric"
          onSubmit={(e) => {
            e.preventDefault();
            guess();
          }}
        >
          <input
            list={`fns-${round.id}`}
            value={text}
            onChange={(e) => setText(e.target.value)}
            placeholder="function name"
            aria-label="Your guess"
            autoComplete="off"
            autoCapitalize="off"
            spellCheck={false}
          />
          <datalist id={`fns-${round.id}`}>
            {catalog
              .filter((c) => !guesses.some((g) => g.fn === c.fn))
              .map((c) => (
                <option key={c.fn} value={c.fn} />
              ))}
          </datalist>
          <button className="primary" type="submit" disabled={text.trim() === ""}>
            Guess {guesses.length + 1}/{max_guesses}
          </button>
        </form>
      )}
      {error && <p className="error">{error}</p>}
      <p className="meta">↑ / ↓: the mystery function takes more / fewer arguments.</p>
    </div>
  );
}
