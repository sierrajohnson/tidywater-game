import type { GameType } from "../types";

// Tiny drawings of each game's screen, used as icons on Home and the summary.
const C = {
  bg: "var(--bg)",
  card: "var(--card)",
  line: "var(--border)",
  muted: "var(--muted)",
  accent: "var(--accent)",
  good: "var(--good)",
  close: "var(--close)",
  miss: "var(--miss)",
};

function GutCheck() {
  return (
    <>
      <rect x="8" y="30" width="56" height="3" rx="1.5" fill={C.line} />
      {[8, 22, 36, 50, 64].map((x) => (
        <rect key={x} x={x - 0.75} y="26" width="1.5" height="11" fill={C.muted} />
      ))}
      {/* your pin */}
      <rect x="29.25" y="16" width="1.5" height="14" fill={C.accent} />
      <circle cx="30" cy="15" r="5" fill={C.accent} />
      {/* model answer flag */}
      <rect x="43.25" y="14" width="1.5" height="16" fill={C.good} />
      <path d="M44.75 14 h9 l-3 3.5 l3 3.5 h-9 Z" fill={C.good} />
      <rect x="18" y="42" width="36" height="4" rx="2" fill={C.line} />
    </>
  );
}

function Mystery() {
  const rows: string[][] = [
    [C.line, C.line, C.close, C.line],
    [C.good, C.line, C.good, C.close],
    [C.good, C.good, C.good, C.good],
  ];
  return (
    <>
      {rows.map((row, i) => (
        <g key={i}>
          <rect x="6" y={8 + i * 14} width="18" height="11" rx="2" fill={i === 2 ? C.good : C.line} />
          {row.map((fill, j) => (
            <rect key={j} x={27 + j * 10} y={8 + i * 14} width="8" height="11" rx="2" fill={fill} />
          ))}
        </g>
      ))}
    </>
  );
}

function Functions() {
  return (
    <>
      <rect x="6" y="6" width="60" height="14" rx="3" fill={C.bg} stroke={C.line} />
      <rect x="10" y="11" width="14" height="4" rx="2" fill={C.muted} />
      <rect x="27" y="9" width="16" height="8" rx="2" fill={C.close} />
      <rect x="46" y="11" width="15" height="4" rx="2" fill={C.muted} />
      {[0, 1, 2].map((i) => (
        <rect
          key={i}
          x="6"
          y={24 + i * 9.5}
          width="60"
          height="7.5"
          rx="3"
          fill={i === 1 ? C.good : C.card}
          stroke={i === 1 ? C.good : C.line}
        />
      ))}
      <rect x="10" y="26.5" width="22" height="2.5" rx="1.25" fill={C.muted} />
      <rect x="10" y="36" width="28" height="2.5" rx="1.25" fill="#fff" />
      <rect x="10" y="45.5" width="18" height="2.5" rx="1.25" fill={C.muted} />
    </>
  );
}

function CodeIt() {
  const lines: [number, number, string][] = [
    [10, 14, C.accent],
    [26, 22, C.muted],
    [10, 30, C.close],
    [14, 18, C.muted],
  ];
  return (
    <>
      <rect x="6" y="5" width="60" height="34" rx="4" fill={C.bg} stroke={C.line} />
      {lines.map(([x, w, fill], i) => (
        <rect key={i} x={x} y={10 + i * 7} width={w} height="3" rx="1.5" fill={fill} />
      ))}
      <rect x="6" y="42" width="26" height="9" rx="3" fill={C.accent} />
      <path d="M16 44.5 l5 2 l-5 2 Z" fill="#fff" />
      <rect x="36" y="42" width="30" height="9" rx="3" fill={C.card} stroke={C.line} />
      <rect x="40" y="45.5" width="18" height="2" rx="1" fill={C.muted} />
    </>
  );
}

const DRAW: Record<GameType, () => JSX.Element> = {
  gut_check: GutCheck,
  mystery: Mystery,
  functions: Functions,
  code_it: CodeIt,
};

export default function GamePreview({ game, size = 72 }: { game: GameType; size?: number }) {
  const Draw = DRAW[game];
  return (
    <svg className="game-preview" width={size} height={(size * 56) / 72} viewBox="0 0 72 56" aria-hidden="true">
      <rect x="0.5" y="0.5" width="71" height="55" rx="8" fill={C.card} stroke={C.line} />
      <Draw />
    </svg>
  );
}
