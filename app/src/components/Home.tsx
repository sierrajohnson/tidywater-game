import { total } from "../game/challenge";
import { hasPlayed } from "../game/levels";
import { bugReportUrl } from "../game/report";
import GamePreview from "./GamePreview";
import { FUN_GAMES, GAMES, LEARN_GAMES, gameLength, type Challenge, type Difficulty, type GameType, type LearnGame, type Tier } from "../types";

interface Props {
  levels: Record<LearnGame, Difficulty>;
  weak: Record<LearnGame, number>; // skills in each game's "what to practice" list
  onPractice: (game: LearnGame) => void;
  bankReady: boolean;
  rReady: boolean;
  busy: boolean;
  challenge: Challenge | null;
  challengeStatus: string; // e.g. "Waiting for R to rebuild 2 rounds"
  onStart: (game: GameType, tier: Tier | null) => void;
  onPlayChallenge: () => void;
  onDismissChallenge: () => void;
  onStats: () => void;
}

function rounds(game: GameType): string {
  const n = gameLength(game);
  return `${n} round${n > 1 ? "s" : ""}`;
}

export default function Home(props: Props) {
  const { levels, weak, onPractice, bankReady, rReady, busy, challenge, challengeStatus, onStart, onPlayChallenge, onDismissChallenge, onStats } = props;
  const blocked = (g: GameType) => !bankReady || busy || (GAMES[g].needsR === true && !rReady);
  const waitLabel = (g: GameType) =>
    !bankReady ? "Loading…" : busy ? "Building round…" : GAMES[g].needsR && !rReady ? "Waiting for R…" : null;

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
            {GAMES[challenge.game].label} · {challenge.tier} · best{" "}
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

      <h2 className="section-title">
        Learn <span>Your level goes up as you improve</span>
      </h2>
      <div className="games">
        {LEARN_GAMES.map((g) => {
          const info = GAMES[g];
          const level = levels[g];
          return (
            <div key={g} className="card game-card learn">
              <GamePreview game={g} />
              <div className="game-body">
                <strong>{info.label}</strong>
                <span>{info.blurb}</span>
                <div className="level-meter" aria-label={`Level ${level} of 3`}>
                  {[1, 2, 3].map((n) => (
                    <i key={n} className={n <= level ? "on" : ""} />
                  ))}
                  <em>
                    Level {level}: {info.levels[level - 1]}
                  </em>
                </div>
                <div className="learn-actions">
                  <button className="primary" disabled={blocked(g)} onClick={() => onStart(g, null)}>
                    {waitLabel(g) ?? (hasPlayed(g) ? `Continue: next ${rounds(g)}` : `Start: ${rounds(g)}`)}
                  </button>
                  {weak[g] > 0 && (
                    <button disabled={blocked(g)} onClick={() => onPractice(g)}>
                      Practice my weak spots ({weak[g]})
                    </button>
                  )}
                </div>
              </div>
            </div>
          );
        })}
      </div>

      <h2 className="section-title">
        Just for fun <span>Challenge friends with a link</span>
      </h2>
      <div className="games">
        {FUN_GAMES.map((g) => {
          const info = GAMES[g];
          const wait = waitLabel(g);
          return (
            <div key={g} className="card game-card fun">
              <GamePreview game={g} />
              <div className="game-body">
                <strong>{info.label}</strong>
                <span>{info.blurb}</span>
                <div className="tiers">
                  {(["easy", "hard"] as Tier[]).map((t) => (
                    <button key={t} className={t === "easy" ? "primary" : ""} disabled={blocked(g)} onClick={() => onStart(g, t)}>
                      <strong>{wait ?? (t === "easy" ? "Easy" : "Hard")}</strong>
                      <small>{info.tiers[t].label}</small>
                    </button>
                  ))}
                </div>
                <span className="meta">{rounds(g)} · then share your score</span>
              </div>
            </div>
          );
        })}
      </div>

      <div className="home-links">
        <button className="link" onClick={onStats}>Your stats</button>
        <a href={bugReportUrl()} target="_blank" rel="noreferrer">Report a bug</a>
      </div>
      <p className="disclaimer">
        Answers come from tidywater models, which vary in accuracy and applicability. For learning only.
      </p>
    </section>
  );
}
