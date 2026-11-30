import type { HistoryRecord, Mode } from "../types";

// "What you know / what to practice" report for learning games, from local history.
// Rounds are grouped into skills (mode + topic + function); each skill is judged on
// its most recent attempts, so improving moves it from "practice" to "know".

export const KNOW_AT = 70; // average points over recent attempts
const RECENT = 4; // attempts per skill that count

/** tidywater reference page; mirrors help_url() in r/twgame/R/utils.R. */
export function docsUrl(fn: string): string {
  return `https://brownandcaldwell-public.github.io/tidywater/reference/${fn}.html`;
}

export interface Skill {
  key: string;
  label: string;
  fn: string;
  n: number; // attempts counted (most recent RECENT)
  avg: number;
}

export interface PracticeReport {
  know: Skill[];
  practice: Skill[]; // weakest first
}

export function skillOf(r: Pick<HistoryRecord, "mode" | "topic" | "fn">): Omit<Skill, "n" | "avg"> | null {
  const fn = r.fn;
  if (!fn) return null;
  if (r.mode === "which_function" || (r.mode === "fill_blank" && r.topic === "fns")) {
    return { key: `use:${fn}`, label: `When to use ${fn}()`, fn };
  }
  if (r.mode === "fill_blank") {
    if (r.topic === "args") return { key: `args:${fn}`, label: `${fn}() arguments`, fn };
    if (r.topic === "values") return { key: `values:${fn}`, label: `Option values for ${fn}()`, fn };
    if (r.topic === "slots") return { key: "slots", label: "Reading results with @slots", fn: "define_water" };
  }
  if (r.mode === "code_it") return { key: `code:${fn}`, label: `Writing ${fn}() code`, fn };
  return null;
}

export function practiceReport(history: HistoryRecord[], modes: Mode[]): PracticeReport {
  const groups = new Map<string, { skill: Omit<Skill, "n" | "avg">; points: number[] }>();
  const sorted = [...history].sort((a, b) => a.at.localeCompare(b.at));
  for (const r of sorted) {
    if (!modes.includes(r.mode)) continue;
    const skill = skillOf(r);
    if (!skill) continue;
    const g = groups.get(skill.key) ?? { skill, points: [] };
    g.points.push(r.points);
    groups.set(skill.key, g);
  }
  const skills: Skill[] = [...groups.values()].map(({ skill, points }) => {
    const recent = points.slice(-RECENT);
    return { ...skill, n: recent.length, avg: Math.round(recent.reduce((a, b) => a + b, 0) / recent.length) };
  });
  return {
    know: skills.filter((s) => s.avg >= KNOW_AT).sort((a, b) => b.avg - a.avg || a.label.localeCompare(b.label)),
    practice: skills.filter((s) => s.avg < KNOW_AT).sort((a, b) => a.avg - b.avg || a.label.localeCompare(b.label)),
  };
}
