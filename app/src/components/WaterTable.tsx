const LABELS: Record<string, string> = {
  ph: "pH",
  temp: "Temperature (°C)",
  alk: "Alkalinity (mg/L as CaCO3)",
  tot_hard: "Hardness (mg/L as CaCO3)",
  toc: "TOC (mg/L)",
  doc: "DOC (mg/L)",
  uv254: "UV254 (1/cm)",
  ca: "Calcium (mg/L)",
};

export default function WaterTable({ water }: { water: Record<string, number> }) {
  return (
    <table className="water">
      <tbody>
        {Object.entries(water).map(([key, value]) => (
          <tr key={key}>
            <th scope="row">{LABELS[key] ?? key}</th>
            <td>{value}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
