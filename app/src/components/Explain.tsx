import { useState } from "react";
import type { ExplainCall, Explanation } from "../types";

interface Props {
  code: string; // the round's model R code
  rReady: boolean;
  explain: (code: string) => Promise<Explanation>;
}

type Tab = "code" | "chemistry";

// "Explain the code" (only the arguments this code uses, from the docs) and
// "Explain the chemistry" (what tidywater does behind the scenes), shown after answering.
export default function Explain({ code, rReady, explain }: Props) {
  const [tab, setTab] = useState<Tab | null>(null);
  const [data, setData] = useState<Explanation | null>(null);
  const [status, setStatus] = useState("");

  async function open(t: Tab) {
    if (tab === t) {
      setTab(null);
      return;
    }
    setTab(t);
    if (data) return;
    setStatus("Reading the docs…");
    try {
      setData(await explain(code));
      setStatus("");
    } catch (e) {
      setStatus(`Couldn't explain this code: ${String(e)}`);
    }
  }

  const hide: Record<Tab, string> = { code: "Hide code explanation", chemistry: "Hide chemistry" };
  const label = (t: Tab, text: string) => (!rReady ? `${text} (waiting for R)` : tab === t ? hide[t] : text);

  return (
    <div className="explain">
      <div className="explain-buttons">
        <button disabled={!rReady} className={tab === "code" ? "selected" : ""} onClick={() => void open("code")}>
          {label("code", "Explain the code")}
        </button>
        <button disabled={!rReady} className={tab === "chemistry" ? "selected" : ""} onClick={() => void open("chemistry")}>
          {label("chemistry", "Explain the chemistry")}
        </button>
      </div>
      {tab && status && <p className="meta">{status}</p>}
      {tab === "code" && data && <CodePanel calls={data.calls} />}
      {tab === "chemistry" && data && (
        <div className="explain-panel">
          {data.chemistry.map((c) => (
            <section key={c.fn}>
              <h4>
                <code>{c.fn}()</code> {c.title && <span className="meta">{c.title}</span>}
              </h4>
              {c.text && <p>{c.text}</p>}
              {c.chemicals.length > 0 && <p className="meta">About the chemicals in this code:</p>}
              {c.chemicals.length > 0 && (
                <ul>
                  {c.chemicals.map((ch) => (
                    <li key={ch.name}>
                      <strong>{ch.name}:</strong> {ch.why}
                    </li>
                  ))}
                </ul>
              )}
              {c.refs && <p className="meta">Sources: {c.refs}</p>}
            </section>
          ))}
        </div>
      )}
    </div>
  );
}

function CodePanel({ calls }: { calls: ExplainCall[] }) {
  const main = calls.filter((c) => !c.setup);
  const setup = calls.filter((c) => c.setup);
  return (
    <div className="explain-panel">
      {main.map((c, i) => (
        <CallBlock key={`${c.fn}-${i}`} call={c} />
      ))}
      {setup.length > 0 && (
        <details>
          <summary>
            Starting water: <code>define_water()</code> ({setup.reduce((n, c) => n + c.args.length, 0)} arguments)
          </summary>
          {setup.map((c, i) => (
            <CallBlock key={`setup-${i}`} call={c} />
          ))}
        </details>
      )}
    </div>
  );
}

function CallBlock({ call }: { call: ExplainCall }) {
  const required = call.args.every((a) => a.value === null);
  return (
    <section>
      <h4>
        <code>{call.fn}()</code> {call.title && <span className="meta">{call.title}</span>}
      </h4>
      {required && call.args.length > 0 && <p className="meta">Arguments you must give:</p>}
      <dl className="explain-args">
        {call.args.map((a, i) => (
          <div key={i}>
            <dt>
              <code>
                {a.name ?? "(unnamed)"}
                {a.value !== null && <> = {a.value}</>}
              </code>
            </dt>
            <dd>{a.doc ?? "—"}</dd>
          </div>
        ))}
      </dl>
      <a href={call.url} target="_blank" rel="noreferrer">
        Full {call.fn}() docs
      </a>
    </section>
  );
}
