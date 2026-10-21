// The marks (spec/marks.json) as each platform's code. Run it after changing
// them; test/marks.test.ts fails while the files are stale.
//   node spec/marks.ts
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..");
type Shape = [number, number][][];
export const marks: { marks: Record<string, Shape>; filled: Record<string, Shape> } = JSON.parse(readFileSync(join(here, "marks.json"), "utf8"));

const name = (k: string) => k.toUpperCase().replace(/-/g, "_");
const shape = (s: Shape) => JSON.stringify(s).replace(/,/g, ", ");

function ts(): string {
  const lines = [
    "// Generated from spec/marks.json by `node spec/marks.ts`: edit that file, not this one.",
    'import type { Shape } from "./morph";',
    "",
    ...Object.entries(marks.marks).map(([k, s]) => `export const ${name(k)}: Shape = ${shape(s)};`),
    "/** Filled: their lines close. */",
    ...Object.entries(marks.filled).map(([k, s]) => `export const ${name(k)}: Shape = ${shape(s)};`),
    "",
  ];
  return lines.join("\n");
}

const camel = (k: string) => k.replace(/-(\w)/g, (_, c) => c.toUpperCase());

function swift(): string {
  const pts = (s: Shape) => `[${s.map((l) => `[${l.map(([x, y]) => `.init(x: ${x}, y: ${y})`).join(", ")}]`).join(", ")}]`;
  return [
    "// Generated from spec/marks.json by `node spec/marks.ts`: edit that file, not this one.",
    "",
    "import CoreGraphics",
    "",
    "/// The marks components morph between, as polylines on a 24-point grid (MarkShape draws and morphs them).",
    "enum Marks {",
    ...Object.entries(marks.marks).map(([k, s]) => `    static let ${camel(k)}: [[CGPoint]] = ${pts(s)}`),
    "    /// Filled: their lines close.",
    ...Object.entries(marks.filled).map(([k, s]) => `    static let ${camel(k)}: [[CGPoint]] = ${pts(s)}`),
    "}",
    "",
  ].join("\n");
}

function kotlin(): string {
  const pts = (s: Shape) => `listOf(${s.map((l) => `listOf(${l.map(([x, y]) => `Offset(${x}f, ${y}f)`).join(", ")})`).join(", ")})`;
  return [
    "// Generated from spec/marks.json by `node spec/marks.ts`: edit that file, not this one.",
    "",
    "package com.morphscreen.ui",
    "",
    "import androidx.compose.ui.geometry.Offset",
    "",
    "/** The marks components morph between, as polylines on a 24-unit grid (Mark draws and morphs them). */",
    "internal object Marks {",
    ...Object.entries(marks.marks).map(([k, s]) => `    val ${camel(k)}: List<List<Offset>> = ${pts(s)}`),
    "    /** Filled: their lines close. */",
    ...Object.entries(marks.filled).map(([k, s]) => `    val ${camel(k)}: List<List<Offset>> = ${pts(s)}`),
    "}",
    "",
  ].join("\n");
}

export const outputs = () => ({
  [join(root, "sdk/web/src/marks.ts")]: ts(),
  [join(root, "sdk/swift/Sources/MorphScreen/Marks.swift")]: swift(),
  [join(root, "sdk/android/ui/src/commonMain/kotlin/com/morphscreen/ui/Marks.kt")]: kotlin(),
});

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  for (const [path, text] of Object.entries(outputs())) {
    writeFileSync(path, text);
    console.log(`wrote ${path.slice(root.length + 1)}`);
  }
}
