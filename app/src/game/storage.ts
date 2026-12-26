import type { HistoryRecord } from "../types";

// Answer history. localStorage for now; swap for Capacitor SQLite in Phase 4
// by writing another HistoryStore implementation. Callers only use this interface.
export interface HistoryStore {
  all(): Promise<HistoryRecord[]>;
  add(record: HistoryRecord): Promise<void>;
  clear(): Promise<void>;
}

const KEY = "twgame.history.v1";
const SEEN_KEY = "twgame.seen.v1";

/** Ids of bank rounds already dealt on this device, so a new visit doesn't repeat them. */
export function readSeen(): string[] {
  try {
    const ids: unknown = JSON.parse(localStorage.getItem(SEEN_KEY) ?? "[]");
    return Array.isArray(ids) ? ids.filter((x): x is string => typeof x === "string") : [];
  } catch {
    return [];
  }
}

export function addSeen(id: string): void {
  const ids = readSeen();
  if (ids.includes(id)) return;
  try {
    localStorage.setItem(SEEN_KEY, JSON.stringify([...ids, id]));
  } catch {
    // Storage unavailable: rounds may repeat on the next visit.
  }
}

export const localHistory: HistoryStore = {
  async all() {
    try {
      return JSON.parse(localStorage.getItem(KEY) ?? "[]") as HistoryRecord[];
    } catch {
      return [];
    }
  },
  async add(record) {
    const all = await this.all();
    all.push(record);
    try {
      localStorage.setItem(KEY, JSON.stringify(all));
    } catch {
      // Storage unavailable (private mode, quota): keep playing without saving.
    }
  },
  async clear() {
    try {
      localStorage.removeItem(KEY);
    } catch {
      // ignore
    }
  },
};
