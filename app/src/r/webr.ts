import { ChannelType, WebR } from "webr";

// The only module that talks to webR. Everything crosses as JSON strings via
// twgame's js_call(), so the rest of the app never touches R objects.

export type RStatus = "idle" | "loading" | "ready" | "error";
export type RCallable = "new_round" | "summarize_progress" | "check_code" | "help_fns" | "fn_help" | "explain_code";

// TODO(Phase 3): replace network installs with a bundled package library
// (rwasm::make_vfs_library + webr::mount) so first launch works offline.
const REPOS = ["https://brownandcaldwell-public.r-universe.dev", "https://repo.r-wasm.org"];
const GAME_DIR = "/home/web_user/twgame";

let webR: WebR | null = null;
let ready: Promise<void> | null = null;

export function startR(onStatus: (status: RStatus, detail?: string) => void): Promise<void> {
  if (ready) return ready;
  ready = (async () => {
    onStatus("loading", "Starting R");
    // PostMessage channel: no cross-origin isolation headers needed (works in Capacitor).
    webR = new WebR({ channelType: ChannelType.PostMessage });
    await webR.init();

    onStatus("loading", "Installing tidywater");
    const repos = REPOS.map((r) => `"${r}"`).join(", ");
    await webR.evalRVoid(`webr::install(c("jsonlite", "tidywater"), repos = c(${repos}))`);
    // Attach (not just load): tidywater internals look up lazy data such as `discons`.
    await webR.evalRVoid("suppressPackageStartupMessages(library(tidywater))");

    onStatus("loading", "Loading game code");
    const files = (await (await fetch("./r/manifest.json")).json()) as string[];
    await webR.FS.mkdir(GAME_DIR);
    for (const f of files) {
      const text = await (await fetch(`./r/${f}`)).text();
      await webR.FS.writeFile(`${GAME_DIR}/${f}`, new TextEncoder().encode(text));
    }
    await webR.evalRVoid(`for (f in list.files("${GAME_DIR}", full.names = TRUE)) source(f)`);
    onStatus("ready");
  })().catch((err: unknown) => {
    onStatus("error", String(err));
    ready = null;
    throw err;
  });
  return ready;
}

export async function callR<T>(fn: RCallable, args: object = {}): Promise<T> {
  if (!ready || !webR) throw new Error("R has not been started");
  await ready;
  const json = await webR.evalRString("js_call(fn, args_json)", {
    env: { fn, args_json: JSON.stringify(args) },
  });
  return JSON.parse(json) as T;
}
