import { useEffect, useState } from "react";
import type { FnHelp } from "../types";

interface Props {
  rReady: boolean;
  initial: string; // function shown when the panel opens ("" = none)
  startOpen?: boolean;
  getHelp: (fn: string) => Promise<FnHelp>;
  listHelpFns: () => Promise<string[]>;
}

// Help pages come from the tidywater install in webR; cache them for the session.
const helpCache = new Map<string, FnHelp>();
let fnList: string[] | null = null;

export default function DocsPanel({ rReady, initial, startOpen = false, getHelp, listHelpFns }: Props) {
  const [open, setOpen] = useState(startOpen);
  const [fns, setFns] = useState<string[]>(fnList ?? []);
  const [query, setQuery] = useState(initial);
  const [help, setHelp] = useState<FnHelp | null>(null);
  const [status, setStatus] = useState("");

  useEffect(() => {
    if (!open || !rReady || fnList) return;
    listHelpFns()
      .then((x) => {
        fnList = x;
        setFns(x);
      })
      .catch(() => undefined);
  }, [open, rReady, listHelpFns]);

  async function look(fn: string) {
    const name = fn.trim().replace(/\(\s*\)$/, "");
    if (!name) return;
    const hit = helpCache.get(name);
    if (hit) {
      setHelp(hit);
      setStatus("");
      return;
    }
    setStatus("Loading…");
    try {
      const h = await getHelp(name);
      helpCache.set(name, h);
      setHelp(h);
      setStatus("");
    } catch {
      setHelp(null);
      setStatus(`No tidywater function called "${name}".`);
    }
  }

  useEffect(() => {
    if (open && rReady && !help && initial) void look(initial);
  }, [open, rReady]); // eslint-disable-line react-hooks/exhaustive-deps -- only on open / R ready

  if (!open) {
    return (
      <button className="docs-toggle" onClick={() => setOpen(true)}>
        📖 Function docs
      </button>
    );
  }

  return (
    <div className="docs">
      <div className="docs-head">
        <form
          className="numeric"
          onSubmit={(e) => {
            e.preventDefault();
            void look(query);
          }}
        >
          <input
            className="mono"
            list="docs-fns"
            value={query}
            onChange={(e) => {
              setQuery(e.target.value);
              if (fns.includes(e.target.value)) void look(e.target.value);
            }}
            placeholder="Look up a function, e.g. chemdose_ph"
            aria-label="Function to look up"
            autoComplete="off"
            autoCapitalize="off"
            spellCheck={false}
            disabled={!rReady}
          />
          <datalist id="docs-fns">
            {fns.map((f) => (
              <option key={f} value={f} />
            ))}
          </datalist>
          <button type="submit" disabled={!rReady || query.trim() === ""}>Look up</button>
        </form>
        <button className="link" onClick={() => setOpen(false)}>Hide docs</button>
      </div>
      {!rReady && <p className="meta">Docs load with R.</p>}
      {status && <p className="meta">{status}</p>}
      {help && (
        <>
          {help.text ? <pre className="docs-text">{help.text}</pre> : <pre className="code">{help.usage}</pre>}
          <a href={help.url} target="_blank" rel="noreferrer">
            {help.fn}() on the tidywater site
          </a>
        </>
      )}
    </div>
  );
}
