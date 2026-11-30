import { useState } from "react";
import { challengeUrl, total } from "../game/challenge";
import { MODES, type Challenge, type ChallengePlayer, type Round, type RoundResult } from "../types";

interface Props {
  rounds: Round[];
  results: RoundResult[];
  challenge: Challenge | null; // friends who played these rounds before
  onAgain: () => void;
  onHome: () => void;
}

const NAME_KEY = "twgame.name";

function savedName(): string {
  try {
    return localStorage.getItem(NAME_KEY) ?? "";
  } catch {
    return "";
  }
}

export default function Summary({ rounds, results, challenge, onAgain, onHome }: Props) {
  const [name, setName] = useState(savedName);
  const [copied, setCopied] = useState(false);
  const mode = rounds[0].mode;
  const difficulty = rounds[0].difficulty;
  const max = 100 * rounds.length;
  const mine = results.map((r) => r.points);
  const friends = challenge?.players ?? [];

  const me: ChallengePlayer = {
    name: name.trim() || "Me",
    points: mine,
    ...(rounds[0].input.type === "line"
      ? { guesses: results.map((r) => (typeof r.response === "number" ? r.response : null)) }
      : {}),
  };
  const board = [...friends, me].sort((a, b) => total(b.points) - total(a.points));
  const link = challengeUrl({ mode, difficulty, roundIds: rounds.map((r) => r.id), players: [...friends, me] });

  async function share() {
    try {
      localStorage.setItem(NAME_KEY, name.trim());
    } catch {
      // ignore
    }
    const text = `I scored ${total(mine)}/${max} on tidywater game · ${MODES[mode].label} level ${difficulty}. Beat me:`;
    if (navigator.share) {
      try {
        await navigator.share({ title: "tidywater game challenge", text, url: link });
        return;
      } catch {
        // cancelled or unsupported: fall back to copying
      }
    }
    try {
      await navigator.clipboard.writeText(link);
      setCopied(true);
    } catch {
      window.prompt("Copy this challenge link:", link);
    }
  }

  return (
    <section className="summary">
      <p className="meta">
        {MODES[mode].label} · level {difficulty}
      </p>
      <h2 className="total">
        {total(mine)} <span>/ {max}</span>
      </h2>

      <table className="board">
        <thead>
          <tr>
            <th>Round</th>
            {board.map((p, i) => (
              <th key={`${p.name}-${i}`} className={p === me ? "me" : ""}>{p === me ? "You" : p.name}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rounds.map((r, i) => (
            <tr key={r.id}>
              <td title={r.prompt}>{i + 1}. {r.prompt.length > 48 ? `${r.prompt.slice(0, 46)}…` : r.prompt}</td>
              {board.map((p, j) => (
                <td key={j} className={p === me ? "me" : ""}>{p.points[i] ?? "–"}</td>
              ))}
            </tr>
          ))}
          <tr className="sum">
            <td>Total</td>
            {board.map((p, j) => (
              <td key={j} className={p === me ? "me" : ""}>{total(p.points)}</td>
            ))}
          </tr>
        </tbody>
      </table>

      <div className="challenge">
        <h3>Challenge friends</h3>
        <p className="meta">
          They get the same {rounds.length} rounds and see {friends.length ? "everyone's" : "your"} scores. Your name goes in the link.
        </p>
        <div className="numeric">
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder="Your name" maxLength={24} aria-label="Your name" />
          <button className="primary" onClick={() => void share()}>
            {copied ? "Link copied" : "Share challenge"}
          </button>
        </div>
      </div>

      <div className="actions">
        <button className="primary" onClick={onAgain}>New game</button>
        <button onClick={onHome}>Home</button>
      </div>
    </section>
  );
}
