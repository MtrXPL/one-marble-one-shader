import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

// order of the worlds in the film
const WORLDS = ["hall", "meadow", "ocean", "starry", "cathedral", "clockwork", "city", "abyss", "aurora", "hole", "marbles"];
const source = join(import.meta.dirname, "src");
const parts = ["common", "marble", "door", ...WORLDS.map((name) => join("worlds", name)), "glass", "cut", "main"];
const film = parts.map((name) => readFileSync(join(source, `${name}.glsl`), "utf8").trim()).join("\n\n");
const page = readFileSync(join(source, "page.html"), "utf8").replace("      FILM\n", () => `${film}\n`);
writeFileSync(join(import.meta.dirname, "index.html"), page);
console.log(`index.html: one fragment shader of ${film.split("\n").length} lines`);
