import { useState } from "react";
import { challengeUrl, total } from "../game/challenge";
import { gameTag, type Game } from "../App";
import { LEVEL_DOWN, LEVEL_UP } from "../game/levels";
import { GAMES, type ChallengePlayer, type FunGame, type LearnInfo } from "../types";
import GamePreview from "./GamePreview";
import PracticeReport from "./PracticeReport";

interface Props {
  game: Game;
  onAgain: () => void;
  onPractice: () => void; // learning games: drill the weak spots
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

export default function Summary({ game, onAgain, onPractice, onHome }: Props) {
  const { rounds, results, challenge, levelChange } = game;
  const [name, setName] = useState(savedName);
  const [copied, setCopied] = useState(false);
  const [showReport, setShowReport] = useState(false);
  const info = GAMES[game.type];
  const tag = gameTag(game);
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
  const link =
    info.kind === "fun" && game.tier
      ? challengeUrl({ game: game.type as FunGame, tier: game.tier, roundIds: rounds.map((r) => r.id), players: [...friends, me] })
      : "";

  async function share() {
    try {
      localStorage.setItem(NAME_KEY, name.trim());
    } catch {
      // ignore
    }
    const text = `I scored ${total(mine)}/${max} on tidywater game · ${tag}. Beat me:`;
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
      <p className="meta summary-tag">
        <GamePreview game={game.type} size={44} />
        {tag}
      </p>
      <h2 className="total">
        {total(mine)} <span>/ {max}</span>
      </h2>

      {levelChange && (
        <div className={`level-change ${levelChange.to > levelChange.from ? "up" : levelChange.to < levelChange.from ? "down" : ""}`}>
          {levelChange.to > levelChange.from ? (
            <strong>Level up! You're now on level {levelChange.to}.</strong>
          ) : levelChange.to < levelChange.from ? (
            <strong>Back to level {levelChange.to} for some practice.</strong>
          ) : (
            <strong>Staying on level {levelChange.to}.</strong>
          )}
          <span>
            {(info as LearnInfo).levels[levelChange.to - 1]}.{" "}
            {[
              levelChange.to < 3 ? `${LEVEL_UP}+ points a round moves you up` : "",
              levelChange.to > 1 ? `under ${LEVEL_DOWN} moves you down` : "",
            ]
              .filter(Boolean)
              .join("; ")
              .replace(/^./, (c) => c.toUpperCase())}
            .
          </span>
        </div>
      )}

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

      {link && (
      <div className="challenge">
        <h3>Challenge friends</h3>
        <p className="meta">
          They get the same {rounds.length === 1 ? "round" : `${rounds.length} rounds`} and see {friends.length ? "everyone's" : "your"} scores. Your name goes in the link.
        </p>
        <div className="numeric">
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder="Your name" maxLength={24} aria-label="Your name" />
          <button className="primary" onClick={() => void share()}>
            {copied ? "Link copied" : "Share challenge"}
          </button>
        </div>
      </div>
      )}

      {showReport && <PracticeReport modes={info.modes} onPractice={onPractice} />}

      <div className="actions">
        <button className="primary" onClick={onAgain}>
          {game.practice ? "More weak-spot practice" : info.kind === "learn" ? "Keep going: next 5 rounds" : "Play again"}
        </button>
        {info.kind === "learn" && (
          <button onClick={() => setShowReport(!showReport)}>{showReport ? "Hide report" : "What I know"}</button>
        )}
        <button onClick={onHome}>Home</button>
      </div>
    </section>
  );
}
