import type { HistoryRecord } from "../types";

// Answer history. localStorage for now; swap for Capacitor SQLite in Phase 4
// by writing another HistoryStore implementation. Callers only use this interface.
export interface HistoryStore {
  all(): Promise<HistoryRecord[]>;
  add(record: HistoryRecord): Promise<void>;
  clear(): Promise<void>;
}

const KEY = "twgame.history.v1";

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
