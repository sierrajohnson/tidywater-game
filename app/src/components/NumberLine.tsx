import { useRef, type KeyboardEvent, type PointerEvent } from "react";
import type { LineMarker } from "../types";

export interface FriendPin {
  name: string;
  value: number;
}

interface Props {
  min: number;
  max: number;
  step: number;
  unit: string;
  markers: LineMarker[];
  value: number | null; // the player's pin
  onChange?: (v: number) => void; // omit to lock the line
  answer?: number; // shown after locking in
  friends?: FriendPin[];
}

function niceStep(range: number): number {
  const raw = range / 6;
  const mag = 10 ** Math.floor(Math.log10(raw));
  const n = raw / mag;
  return (n < 1.5 ? 1 : n < 3.5 ? 2 : n < 7.5 ? 5 : 10) * mag;
}

function fmt(v: number, step: number): string {
  const decimals = Math.max(0, Math.min(3, -Math.floor(Math.log10(step) + 1e-9)));
  return v.toFixed(decimals);
}

// GeoGuessr-style number line: drag or tap to drop a pin, arrows to nudge.
export default function NumberLine({ min, max, step, unit, markers, value, onChange, answer, friends = [] }: Props) {
  const track = useRef<HTMLDivElement>(null);
  const pct = (v: number) => `${((Math.min(Math.max(v, min), max) - min) / (max - min)) * 100}%`;
  const locked = !onChange;

  function fromPointer(clientX: number) {
    const box = track.current?.getBoundingClientRect();
    if (!box || !onChange) return;
    const f = Math.min(Math.max((clientX - box.left) / box.width, 0), 1);
    const v = Math.round((min + f * (max - min)) / step) * step;
    onChange(Number(v.toFixed(6)));
  }

  function onPointerDown(e: PointerEvent<HTMLDivElement>) {
    if (locked) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    fromPointer(e.clientX);
  }

  function onKey(e: KeyboardEvent<HTMLDivElement>) {
    if (!onChange) return;
    const big = e.shiftKey ? 10 : 1;
    const cur = value ?? (min + max) / 2;
    if (e.key === "ArrowRight" || e.key === "ArrowUp") onChange(Math.min(max, Number((cur + step * big).toFixed(6))));
    else if (e.key === "ArrowLeft" || e.key === "ArrowDown") onChange(Math.max(min, Number((cur - step * big).toFixed(6))));
    else return;
    e.preventDefault();
  }

  const tickStep = niceStep(max - min);
  const ticks: number[] = [];
  for (let t = Math.ceil(min / tickStep) * tickStep; t <= max + 1e-9; t += tickStep) ticks.push(Number(t.toFixed(6)));

  return (
    <div className={`numberline ${locked ? "locked" : ""}`}>
      <div
        ref={track}
        className="nl-track"
        role="slider"
        tabIndex={locked ? -1 : 0}
        aria-label={`Your answer${unit ? ` in ${unit}` : ""}`}
        aria-valuemin={min}
        aria-valuemax={max}
        aria-valuenow={value ?? undefined}
        onPointerDown={onPointerDown}
        onPointerMove={(e) => e.buttons === 1 && !locked && fromPointer(e.clientX)}
        onKeyDown={onKey}
      >
        <div className="nl-bar" />
        {ticks.map((t) => (
          <div key={t} className="nl-tick" style={{ left: pct(t) }}>
            <span>{fmt(t, tickStep)}</span>
          </div>
        ))}
        {markers.map((m) => (
          <div key={`${m.label}-${m.value}`} className="nl-marker" style={{ left: pct(m.value) }} title={`${m.label}: ${m.value}`}>
            <span>{m.label}</span>
          </div>
        ))}
        {answer !== undefined && value !== null && (
          <div
            className="nl-gap"
            style={{ left: pct(Math.min(answer, value)), width: `calc(${pct(Math.max(answer, value))} - ${pct(Math.min(answer, value))})` }}
          />
        )}
        {friends.map((f) => (
          <div key={f.name} className="nl-pin nl-friend" style={{ left: pct(f.value) }} title={`${f.name}: ${f.value}`}>
            <span>{f.name}</span>
          </div>
        ))}
        {answer !== undefined && (
          <div className="nl-pin nl-answer" style={{ left: pct(answer) }}>
            <span>{fmt(answer, step)}</span>
          </div>
        )}
        {value !== null && (
          <div className="nl-pin nl-you" style={{ left: pct(value) }}>
            <span>{fmt(value, step)}</span>
          </div>
        )}
      </div>
      <p className="meta nl-readout">
        {value === null ? "Tap or drag on the line to drop your pin." : `Your pin: ${fmt(value, step)}${unit ? ` ${unit}` : ""}`}
        {answer !== undefined && value !== null && ` · off by ${fmt(Math.abs(answer - value), step)}`}
      </p>
    </div>
  );
}
