import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

export default defineConfig({
  plugins: [react()],
  // Relative asset paths so the same build works when Capacitor serves it from disk.
  base: "./",
  // webR loads its own worker and wasm files; don't let Vite pre-bundle it.
  optimizeDeps: { exclude: ["webr"] },
});
