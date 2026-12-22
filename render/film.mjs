import { spawn } from "node:child_process";
import { once } from "node:events";
import { filmSpeed, readCut } from "./cut.mjs";
import { drawFrame, openStage, readFragment } from "./stage.mjs";

const [, , target = "film.mp4", widthText = "1920", samplesText = "16", firstText = "0", lastText = "59"] = process.argv;
const RATE = 60;
// seconds before and after the loop point during which shards fly close to the camera
const SHARDS = 1.35;
const MOST_SPEED = 4;
const width = Number(widthText);
const height = (width * 9) / 16;
const COLOR = "scale=in_range=full:in_color_matrix=bt601:out_range=tv:out_color_matrix=bt709,format=yuv420p";
const cut = readCut(readFragment());
const { browser, page } = await openStage(width, height);
const encoder = spawn(
  "ffmpeg",
  [
    ...["-v", "error", "-y", "-f", "image2pipe", "-c:v", "mjpeg", "-framerate", String(RATE), "-i", "-", "-vf", COLOR],
    ...["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"],
    ...["-c:v", "libx264", "-crf", "15", "-x264-params", "aq-mode=3:deblock=-1,-1", "-movflags", "+faststart", target],
  ],
  { stdio: ["pipe", "inherit", "inherit"] },
);

for (let frame = Number(firstText) * RATE; frame < Number(lastText) * RATE; frame += 1) {
  const image = await drawFrame(page, frame / RATE, samplesAt(frame / RATE), "image/jpeg");

  if (!encoder.stdin.write(image)) {
    await once(encoder.stdin, "drain");
  }

  if (frame % RATE === 0) {
    console.log(`second ${frame / RATE}`);
  }
}

encoder.stdin.end();
await once(encoder, "close");
await browser.close();

function samplesAt(clock) {
  const nearLoop = Math.min(clock, cut.duration - clock) < SHARDS;
  const speeds = [-1, 0, 1].map((offset) => filmSpeed(cut, clock + offset / RATE));
  const speed = Math.min(Math.max(...speeds, nearLoop ? 2 : 1), MOST_SPEED);

  return Math.round(Number(samplesText) * speed);
}
