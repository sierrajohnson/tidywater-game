import type { Round } from "../types";

// "Report a bug" opens a prefilled GitHub issue. Everything goes in the URL, so keep it short.
export const REPO_URL = "https://github.com/sierrajohnson/tidywater-game";
const MAX_BODY = 6000;

export interface ReportContext {
  game?: string; // e.g. "Gut check · hard"
  round?: Round;
  response?: string | number | null;
}

function describeRound(r: Round, response: string | number | null | undefined): string[] {
  const lines = [`- Round id: \`${r.id}\``, `- Prompt: ${r.prompt}`];
  const input = r.input;
  if (input.type === "choice") {
    if (input.snippet) lines.push("- Snippet:", "```r", input.snippet, "```");
    lines.push(`- Choices: ${input.choices.map((c) => `\`${c}\``).join(", ")}`);
  } else if (input.type === "text") {
    lines.push("- Snippet:", "```r", input.snippet, "```");
  } else if (input.type === "code") {
    lines.push("- Setup:", "```r", input.setup, "```");
  }
  if (r.water) {
    lines.push(`- Water: ${Object.entries(r.water).map(([k, v]) => `${k}=${v}`).join(", ")}`);
  }
  const unit = r.answer.unit ? ` ${r.answer.unit}` : "";
  lines.push(`- Model answer: \`${r.answer.value}\`${unit}`);
  if (response !== null && response !== undefined && response !== "") lines.push(`- My answer: \`${response}\``);
  return lines;
}

export function bugReportUrl(ctx: ReportContext = {}): string {
  const { game, round, response } = ctx;
  const parts = [
    "**What went wrong?**",
    "",
    "<!-- Describe the problem: wrong answer, confusing wording, crash... -->",
    "",
    "---",
    ...(game ? [`- Game: ${game}`] : []),
    ...(round ? describeRound(round, response) : []),
    `- Page: ${window.location.origin}${window.location.pathname}`,
    `- Browser: ${navigator.userAgent}`,
  ];
  let body = parts.join("\n");
  if (body.length > MAX_BODY) body = `${body.slice(0, MAX_BODY)}\n…(truncated)`;
  const title = round ? `Problem with question ${round.id}` : "Bug report";
  const q = new URLSearchParams({ title, body, labels: "bug" });
  return `${REPO_URL}/issues/new?${q.toString()}`;
}
