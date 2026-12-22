# One marble, one shader

A 59-second film in a single WebGL 2 fragment shader. A glass marble travels through portals from world to world: a flower meadow, an ocean, a starry night, a cathedral, a clockwork, a neon city, the deep sea, an aurora and a black hole. It changes in every one of them.

There are no images, no textures, no 3D models and no animation in JavaScript. The page only tells the shader the time and the picture size, and the shader computes every pixel.

## Watch

Watch it live at https://mtrxpl.github.io/one-marble-one-shader/ or open `index.html`, best in Chrome on a computer. The first start takes up to half a minute, because the browser has to compile almost twelve thousand lines of GLSL. WebKit, the engine of Safari, runs it too. Firefox does not compile it.

| Key   | What it does                  |
| ----- | ----------------------------- |
| S     | sound on and off              |
| Space | pause and sharpen the picture |
| ← →   | two seconds back or forward   |
| 0–9   | jump from world to world      |
| F     | full screen                   |

## Change

The source is in `src/`, with one file per world. `node build.mjs` joins it into the one shader in `index.html`.

## Render

Needs Node and ffmpeg.

```sh
cd render
npm run setup
npm run film -- film.mp4 1920
```

Use `3840` instead of `1920` for 4K. Every frame of the film is the average of 16 to 64 pictures at slightly different moments, which gives motion blur and smooth edges. The film has no sound yet, this adds it:

```sh
ffmpeg -i film.mp4 -i ../soundtrack.m4a -c copy film-with-sound.mp4
```

## Sound

`soundtrack.py` synthesises the soundtrack with numpy and scipy and takes the timing from `src/cut.glsl`.

```sh
python soundtrack.py soundtrack.wav
```

## License

[MIT](LICENSE). Two formulas come from others, [THIRD-PARTY.md](THIRD-PARTY.md) names them.
