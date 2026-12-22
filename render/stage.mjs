import { readFileSync } from "node:fs";
import { join } from "node:path";
import { chromium } from "playwright-core";

// share of a frame during which the shutter is open
const SHUTTER = 0.5;
const RATE = 60;

export function readFragment() {
  const page = readFileSync(join(import.meta.dirname, "..", "index.html"), "utf8");

  return page.split('type="x-shader/x-fragment">')[1].split("</script>")[0].trim();
}

export async function openStage(width, height) {
  const browser = await chromium.launch({
    headless: true,
    channel: "chromium",
    args: ["--use-angle=metal", "--enable-gpu", "--ignore-gpu-blocklist", "--disable-gpu-watchdog"],
  });
  const page = await browser.newPage();
  await page.setContent("<canvas></canvas>");
  await page.evaluate(prepareStage, { fragment: readFragment(), width, height, shutter: SHUTTER / RATE });

  return { browser, page };
}

export async function drawFrame(page, time, samples, type) {
  const image = await page.evaluate(({ time, samples, type }) => window.drawFrame(time, samples, type), { time, samples, type });

  return Buffer.from(image.split(",")[1], "base64");
}

function prepareStage({ fragment, width, height, shutter }) {
  const vertex =
    "#version 300 es\nvoid main() { gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0); }";
  const canvas = document.querySelector("canvas");
  canvas.width = width;
  canvas.height = height;
  const gl = canvas.getContext("webgl2", { antialias: false, preserveDrawingBuffer: true, powerPreference: "high-performance" });
  gl.getExtension("EXT_color_buffer_float");
  const program = gl.createProgram();

  for (const [type, source] of [
    [gl.VERTEX_SHADER, vertex],
    [gl.FRAGMENT_SHADER, fragment],
  ]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }

  gl.linkProgram(program);

  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(program) || "the shader does not compile");
  }

  gl.useProgram(program);
  gl.viewport(0, 0, width, height);
  gl.uniform2f(gl.getUniformLocation(program, "uResolution"), width, height);
  const time = gl.getUniformLocation(program, "uTime");
  const sample = gl.getUniformLocation(program, "uSample");
  const buffer = gl.createFramebuffer();
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA16F, width, height);
  gl.bindFramebuffer(gl.FRAMEBUFFER, buffer);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, gl.getParameter(gl.TEXTURE_BINDING_2D), 0);
  gl.blendFunc(gl.CONSTANT_ALPHA, gl.ONE_MINUS_CONSTANT_ALPHA);
  gl.enable(gl.BLEND);

  window.drawFrame = (moment, samples, type) => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, buffer);

    for (let index = 1; index <= samples; index += 1) {
      gl.blendColor(0, 0, 0, 1 / index);
      gl.uniform1i(sample, index);
      gl.uniform1f(time, moment + shutter * (((index * 0.618034) % 1) - 0.5));
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      gl.flush();
    }

    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, null);
    gl.blitFramebuffer(0, 0, width, height, 0, 0, width, height, gl.COLOR_BUFFER_BIT, gl.NEAREST);

    return canvas.toDataURL(type, 0.97);
  };
}
