import { writeFileSync } from "node:fs";
import { drawFrame, openStage } from "./stage.mjs";

const [, , target = "frame.png", timeText = "0", widthText = "3840", samplesText = "16"] = process.argv;
const width = Number(widthText);
const { browser, page } = await openStage(width, (width * 9) / 16);
writeFileSync(target, await drawFrame(page, Number(timeText), Number(samplesText), "image/png"));
await browser.close();
