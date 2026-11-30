import { useEffect, useState } from "react";
import { KNOW_AT, docsUrl, practiceReport, type PracticeReport as Report } from "../game/practice";
import { localHistory } from "../game/storage";
import type { Mode } from "../types";

// "Here's what you know, here's what to practice", from every round of this game played on this device.
export default function PracticeReport({ modes, onPractice }: { modes: Mode[]; onPractice?: () => void }) {
  const [report, setReport] = useState<Report | null>(null);

  useEffect(() => {
    void localHistory.all().then((h) => setReport(practiceReport(h, modes)));
  }, [modes]);

  if (!report) return <p className="meta">Building your report…</p>;
  const empty = report.know.length === 0 && report.practice.length === 0;

  return (
    <div className="practice-report">
      <h3>Your report</h3>
      <p className="meta">
        From your recent rounds on this device. A skill counts as known at {KNOW_AT}+ points on average over its last few tries.
      </p>
      {empty && <p>Play a few more rounds to build your report.</p>}
      {report.know.length > 0 && (
        <>
          <h4 className="know">✓ What you know</h4>
          <ul>
            {report.know.map((s) => (
              <li key={s.key}>
                {s.label} <span className="meta">· {s.avg} avg over {s.n}</span>
              </li>
            ))}
          </ul>
        </>
      )}
      {report.practice.length > 0 && (
        <>
          <h4 className="practice">↻ What to practice</h4>
          <ul>
            {report.practice.map((s) => (
              <li key={s.key}>
                {s.label} <span className="meta">· {s.avg} avg over {s.n}</span>{" "}
                <a href={docsUrl(s.fn)} target="_blank" rel="noreferrer">
                  read {s.fn}() docs
                </a>
              </li>
            ))}
          </ul>
          {onPractice && (
            <button className="primary practice-btn" onClick={onPractice}>
              Practice my weak spots
            </button>
          )}
        </>
      )}
    </div>
  );
}
