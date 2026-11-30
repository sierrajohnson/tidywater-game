import { useEffect, useState } from "react";
import { localHistory } from "../game/storage";
import { callR } from "../r/webr";
import { modeLabel, type ProgressRow } from "../types";

// Summary is computed in R (twgame::summarize_progress), like Rlinguo's stats tab.
export default function Stats({ rReady, onHome }: { rReady: boolean; onHome: () => void }) {
  const [rows, setRows] = useState<ProgressRow[] | null>(null);
  const [total, setTotal] = useState(0);

  useEffect(() => {
    void (async () => {
      const history = await localHistory.all();
      setTotal(history.length);
      if (!rReady || history.length === 0) return;
      const slim = history.map(({ mode, topic, points }) => ({ mode, topic, points }));
      setRows(await callR<ProgressRow[]>("summarize_progress", { history: slim }));
    })().catch((e: unknown) => console.warn("Stats failed", e));
  }, [rReady]);

  return (
    <section className="stats">
      <h2>Your stats</h2>
      <p>{total} rounds played.</p>
      {!rReady && total > 0 && <p className="meta">Stats appear once R has loaded.</p>}
      {rows && rows.length > 0 && (
        <table>
          <thead>
            <tr>
              <th>Mode</th>
              <th>Topic</th>
              <th>Rounds</th>
              <th>Avg points</th>
              <th>% correct</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={`${r.mode}-${r.topic}`}>
                <td>{modeLabel(r.mode)}</td>
                <td>{r.topic}</td>
                <td>{r.n}</td>
                <td>{r.mean_points}</td>
                <td>{r.pct_correct}</td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
      <div className="actions">
        <button onClick={onHome}>Home</button>
        <button
          onClick={() => {
            if (confirm("Delete all saved progress?")) {
              void localHistory.clear().then(() => {
                setRows(null);
                setTotal(0);
              });
            }
          }}
        >
          Reset progress
        </button>
      </div>
    </section>
  );
}
