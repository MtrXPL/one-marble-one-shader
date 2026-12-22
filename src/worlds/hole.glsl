const float HOLE_RADIUS = 2.0;
const float HOLE_START = 125.0;
const vec3 HOLE_CENTER = DOOR_CENTER + vec3(0.0, 7.5, -HOLE_START);
// axis of the disc, tilted towards the door and to the side
const vec3 HOLE_AXIS = normalize(vec3(-0.3, 0.93862, 0.17));
const vec3 HOLE_NEAR = normalize(vec3(0.0, 0.0, 1.0) - HOLE_AXIS * HOLE_AXIS.z);
const mat3 HOLE_FRAME = mat3(cross(HOLE_AXIS, HOLE_NEAR), HOLE_AXIS, HOLE_NEAR);
const float HOLE_INNER = 4.8;
const float HOLE_OUTER = 27.0;
// angular speed of the gas at the inner edge
const float HOLE_SPIN = 2.0;
const vec3 HOLE_PLANET = vec3(25.2, -2.5, 56.4);
const float HOLE_PLANET_SIZE = 5.0;
const vec3 HOLE_BELT = normalize(vec3(0.45, 0.85, 0.3));
// length of the stream from the planet to the disc, as logarithm of the distances
const float HOLE_STREAM = 0.92;
const int HOLE_STEPS = 48;
const float HOLE_BEADS = 11.0;
// turning of the string of beads around the hole while it gets nearer by the factor e, linear and quadratic
const vec2 HOLE_SWIRL = vec2(0.7, 1.25);
// largest energy of a ray that the hole can still throw back
const float HOLE_LIMIT = 4.0 / 27.0;

// place of the marble in the frame of the hole
#define holeCore stateA.xyz
#define holeSize stateA.w
// distance from the axis, angle and height of the marble and the length of the string
#define holeSpiral stateB
#define holeTangent stateC.xyz
// distance between two beads along the string
#define holePitch stateC.w
#define holeBend stateD.xyz
#define holeFade stateD.w
#define holeLight stateE.xyz
// how far from the marble the beads are made of glass
#define holeGlass stateE.w
// height that the string gains per turn
#define holeLift stateF.x
// length of the glass part of the string
#define holeExtent stateF.y

vec3 holePolar(vec3 polar) {
  float level = cos(polar.y);

  return exp(polar.z) * vec3(level * sin(polar.x), sin(polar.y), level * cos(polar.x));
}

Camera holeCamera(float age) {
  vec3 start = (DOOR_CENTER - HOLE_CENTER) * HOLE_FRAME;
  vec3 speed = vec3(0.0, 0.0, -DOOR_SPEED) * HOLE_FRAME;
  float distant = dot(start, start);
  float nearing = dot(speed, start) / distant;
  float rise = start.y / sqrt(distant);
  vec3 leaving = vec3((start.z * speed.x - start.x * speed.z) / dot(start.xz, start.xz), speed.y / sqrt(distant) - rise * nearing, nearing);
  leaving.y /= sqrt(1.0 - rise * rise);
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(atan(start.x, start.z), asin(rise), 0.5 * log(distant), 0.0), vec4(0.02, 0.168, 4.68, 1.0), vec4(0.22, 0.13, 4.13, 2.0),
  vec4(0.85, 0.11, 3.36, 3.0), vec4(1.7, 0.105, 2.74, 4.0), vec4(2.5, 0.13, 2.45, 5.0), vec4(3.2, 0.16, 2.15, 6.2),
  vec4(3.65, 0.19, 1.5, 7.3)
  );
  vec3 polar = pathAt(keys, leaving, vec3(0.2, 0.0, -0.3), age);
  vec3 place = holePolar(polar);
  vec3 along = vec3(cos(polar.x), 0.0, -sin(polar.x));
  vec2 aim = vec2(0.1, 0.05) * window(age, 1.8, 3.6, 1.3) + vec2(0.16, 0.06) * window(age, 3.6, 4.6, 1.0);
  vec3 target = length(place) * (along * aim.x + vec3(0.0, aim.y, 0.0));
  vec3 upright = normalize(mix(vec3(0.0, 1.0, 0.0), HOLE_FRAME * normalize(vec3(0.0, 1.0, 0.0) - 0.12 * along), smoothstep(0.3, 3.2, age)));
  float focal = FOCAL * (1.0 - 0.4 * smoothstep(5.0, 7.2, age) * smoothstep(8.0, 7.6, age));

  vec3 ahead = mix(DOOR_CENTER - vec3(0.0, 0.0, HOLE_START), HOLE_CENTER + HOLE_FRAME * target, smoothstep(0.2, 2.6, age));

  return lookAt(HOLE_CENTER + HOLE_FRAME * place, ahead, upright, focal);
}

vec4 holeBead(float place, float age) {
  float rest = max(6.75 - 0.25 * place - age, 0.0);
  float falling = HOLE_RADIUS * (1.0 + rest * (2.6 - 0.1 * rest));
  float share = place / HOLE_BEADS;
  float early = share * holeSpiral.w;
  float shrink = mix(
    1.0 / (1.0 + early + 0.5 * early * early),
    min(falling / holeSpiral.x, 1.0 - 0.95 * share),
    smoothstep(3.15, 4.25, age)
  );
  float turn = -log(shrink);
  float angle = holeSpiral.y + turn * (HOLE_SWIRL.x + HOLE_SWIRL.y * turn);
  float height = holeSpiral.z * shrink + holeLift * turn * shrink * shrink;

  return vec4(
    holeSpiral.x * shrink * sin(angle),
    height,
    holeSpiral.x * shrink * cos(angle),
    (0.21 - 0.012 * place) * smoothstep(0.0, 0.15, rest)
  );
}

vec3 holeHue(float place) {
  return MARBLE_COLORS[int(mod(place - 1.0, 9.0))];
}

Marble holeBall(float age) {
  vec4 offsets[PATH_KEYS] = vec4[](
  vec4(BALL_START - DOOR_CENTER, 0.0), vec4(-0.2, -0.42, -3.6, 1.0), vec4(-0.7, -0.45, -2.9, 1.7), vec4(-1.0, -0.5, -2.9, 2.5),
  vec4(-1.2, -0.65, -3.7, 3.3), vec4(-0.9, -0.75, -4.4, 4.2), vec4(-0.3, -0.35, -3.8, 5.5), vec4(0.0, 0.0, -2.3, 7.2)
  );
  Camera camera = holeCamera(age);
  vec3 center = camera.origin + camera.turn * pathAt(offsets, vec3(0.0), vec3(0.0), age);
  holeCore = (center - HOLE_CENTER) * HOLE_FRAME;
  float lengths = mix(0.0, 0.012, smoothstep(1.0, 1.5, age));
  lengths = mix(lengths, 0.05, smoothstep(1.5, 2.1, age));
  lengths = mix(lengths, 0.13, smoothstep(2.0, 2.6, age));
  lengths = mix(lengths, 0.34, smoothstep(2.4, 3.2, age));
  lengths = mix(lengths, 1.7, smoothstep(2.9, 4.2, age));
  holeSpiral = vec4(length(holeCore.xz), atan(holeCore.x, holeCore.z), holeCore.y, lengths);
  holePitch = lengths / HOLE_BEADS;
  vec3 outward = vec3(sin(holeSpiral.y), 0.0, cos(holeSpiral.y)) * holeSpiral.x;
  vec3 around = vec3(outward.z, 0.0, -outward.x);
  float swirl = HOLE_SWIRL.x;
  holeLift = 5.0 + 0.35 * holeSpiral.x;
  holeTangent = HOLE_FRAME * (swirl * around - outward + vec3(0.0, holeLift - holeCore.y, 0.0));
  holeBend =
    HOLE_FRAME * ((1.0 - swirl * swirl) * outward + 2.0 * (HOLE_SWIRL.y - swirl) * around + vec3(0.0, holeCore.y - 4.0 * holeLift, 0.0));
  holeGlass = 1.9 * smoothstep(0.9, 1.7, age) * (1.0 - smoothstep(3.0, 3.4, age));
  holeSize = mix(BALL_RADIUS, 0.27, smoothstep(1.4, 2.6, age)) * (1.0 - 0.9 * smoothstep(6.5, 7.4, age));
  holeFade = 1.0 - smoothstep(6.85, 7.4, age);
  holeLight =
    mix(BALL_LIGHT * (1.0 + 0.6 * smoothstep(1.4, 3.0, age)), vec3(1.0, 0.05, 0.01), smoothstep(6.55, 7.15, age)) *
    (1.0 - smoothstep(7.1, 7.47, age));

  holeExtent = min(holeGlass, 5.3 * holePitch * length(holeTangent));

  return Marble(center, age > 7.47 ? -MARBLE_HALO : max(holeSize, holeExtent + 0.12 * smoothstep(0.0, 0.1, holeExtent)), 1.45);
}

Part holeShape(vec3 point, float age) {
  Part joined = glassPart(
    length(point) - holeSize,
    holeSize * (1.0 + 0.2 * smoothstep(1.3, 1.7, age) * smoothstep(2.6, 2.2, age)),
    holeLight
  );

  joined.tint = mix(joined.tint, vec3(1.0, 0.12, 0.05), smoothstep(6.4, 7.0, age));
  joined.depth *= 1.0 - 0.35 * smoothstep(6.1, 6.7, age);
  joined.light *= 1.0 - 0.6 * smoothstep(6.1, 6.7, age);

  if (holeGlass < 0.001 || age < 0.3) {
    return joined;
  }

  vec3 along = normalize(holeTangent);
  float bound = segmentDistance(point, vec3(0.0), along * holeExtent) - 0.6;

  if (bound > 0.85) {
    joined.gap = bound;

    return joined;
  }

  for (int index = 1; index < 6; index += 1) {
    float place = float(index);
    float turn = place * holePitch;
    vec3 spot = holeTangent * turn + 0.5 * holeBend * turn * turn;
    float since = age - (index == 3 ? 2.0 : index == 1 || index == 5 ? 2.5 : 3.0);
    float recoil = since > 0.0 ? 0.3 * exp(-5.0 * since) * cos(20.0 * since) : 0.3 * smoothstep(-0.8, 0.0, since);
    float size = 0.2 * exp(-0.1 * place) * smoothstep(holeGlass, holeGlass - 0.5, length(spot));

    if (size < 0.01) {
      break;
    }

    vec3 offset = point - spot;
    offset -= along * dot(offset, along) * recoil / (1.0 + recoil);
    float link = 1.7 * holePitch * length(holeTangent);
    float neck = mix(link, 0.03, smoothstep(-0.05, 0.12, since));
    joined = joinParts(
      joined,
      glassPart(
        (length(offset) - size) * 0.85,
        size + 0.07 * link * smoothstep(3.15, 2.9, age),
        holeHue(place) * holeHue(place) * mix(1.8, 3.5, smoothstep(0.0, 0.4, since))
      ),
      max(neck, 0.03)
    );
  }

  return joined;
}

float holeRow(float depth, float around, float rows, float cells, float age, float seed) {
  float row = depth * rows;
  vec2 lines = floor(row) + vec2(0.0, 1.0);
  vec2 kick = hash4(lines.xyxy + vec4(seed, seed, seed + 31.0, seed + 31.0)).xy;
  vec2 cell = cells * (around - HOLE_SPIN / TAU * age * exp(-1.5 * lines / rows) * (0.94 + 0.12 * kick) + 17.0 * kick);
  vec2 low = floor(cell);
  vec2 blend = smoothstep(0.0, 1.0, cell - low);
  vec4 corners = hash4(vec4(mod(low, cells), mod(low + 1.0, cells)) + 61.7 * lines.xyxy + seed);
  vec2 values = mix(corners.xy, corners.zw, blend);

  return mix(values.x, values.y, rows > 20.0 ? smoothstep(0.3, 0.7, row - lines.x) : smoothstep(0.0, 1.0, row - lines.x));
}

vec3 holeHeat(float heat) {
  vec3 color = exp((0.95 - 1.0 / max(heat, 0.05)) * vec3(0.0, 0.8, 1.85));

  return color / maxComponent(color);
}

float holeShift(vec3 point, float reach, vec3 heading) {
  float orbit = min(sqrt(0.5 * HOLE_RADIUS / (reach - HOLE_RADIUS)), 0.6);
  float facing = dot(vec3(point.z, 0.0, -point.x) / reach, heading);

  return 1.3 * sqrt((1.0 - orbit * orbit) * (1.0 - HOLE_RADIUS / reach)) / (1.0 + orbit * facing);
}

vec4 holeGas(vec3 point, vec3 heading, float blur, bool close, float age) {
  float reach = length(point.xz);
  float around = atan(point.x, point.z) / TAU;
  float depth = log(reach / HOLE_INNER);
  float tall = holeRow(depth, around, 7.0, 9.0, age, 37.0);

  if (close) {
    point -= heading * 0.05 * reach * tall / max(abs(heading.y), 0.22);
    reach = length(point.xz);
    around = atan(point.x, point.z) / TAU;
    depth = log(reach / HOLE_INNER);
  }

  float broad = holeRow(depth, around, 2.4, 5.0, age, 3.0);
  float warp = holeRow(depth + 0.05 * sin(TAU * 2.0 * around - 3.0 * depth), around, 4.0, 8.0, age, 19.0);
  float curl = holeRow(depth, around, 13.0, 31.0, age, 23.0);
  depth += 0.2 * (warp - 0.5) + 0.035 * (curl - 0.5) + 0.03 * sin(TAU * 3.0 * around + 6.0 * depth - 0.6 * age);
  float grain = blur / reach;
  float fine = holeRow(depth, around, 24.0, 13.0, age, 53.0);
  float threads = mix(0.5, holeRow(depth, around, 72.0, 19.0, age, 71.0), smoothstep(0.8, 0.3, 72.0 * grain));
  float hairs = mix(0.5, holeRow(depth, around, 210.0, 37.0, age, 97.0), smoothstep(0.8, 0.3, 210.0 * grain));
  float grit = close && grain < 0.0016 ? holeRow(depth, around, 560.0, 90.0, age, 151.0) : 0.5;
  hairs = mix(hairs, grit, 0.55 * smoothstep(0.0016, 0.0007, grain));
  float knots = holeRow(depth, around, 75.0, 240.0, age, 113.0);
  float arms = 0.5 + 0.5 * sin(TAU * 2.0 * around + 5.0 * depth - 0.5 * age + 3.0 * broad);
  float body = 0.4 * tall + 0.35 * fine + 0.25 * threads + 0.3 * (broad - 0.5) + 0.2 * (arms - 0.5);
  float border =
    smoothstep(HOLE_INNER * 0.94, HOLE_INNER * 1.04, reach) * (1.0 - smoothstep(16.0, HOLE_OUTER, reach + 9.0 * (broad - 0.5)));
  float density = smoothstep(0.24, 0.6, body) * border;
  float strand = 0.45 * pow(1.0 - abs(2.0 * fine - 1.0), 3.0) * (0.25 + 1.5 * threads * threads);
  strand += 1.3 * pow(threads, 3.0) * (0.3 + fine);
  strand *= (0.1 + 2.3 * hairs * hairs) * (0.25 + 1.6 * smoothstep(0.3, 0.8, tall));

  float shift = holeShift(point, reach, heading);
  float fall = HOLE_INNER / reach;
  float ember = smoothstep(0.72, 0.95, knots) * smoothstep(0.5, 0.75, tall) * smoothstep(0.001, 0.0032, grain);
  float heat = 0.95 * pow(fall, 0.8) * pow(shift, 1.7) * (0.4 + 0.95 * min(strand, 1.3) + 0.4 * ember);
  float power =
    mix(13.0, 6.0, smoothstep(3.8, 6.0, age)) * pow(fall, 1.75) * pow(shift, 1.5) * (0.05 + 1.8 * strand + 3.0 * ember * threads);
  vec3 color = holeHeat(heat) * 1.1 * power / (1.0 + 0.5 * power);
  float cover = 1.0 - exp(-2.4 * density / max(abs(heading.y), 0.12));

  if (age > 3.0) {
    float turn = max(log(holeSpiral.x / reach), 0.0);
    float lag = fract((holeSpiral.y + turn * (HOLE_SWIRL.x + HOLE_SWIRL.y * turn)) / TAU - around);
    float place = (1.0 - exp(-turn)) * HOLE_BEADS / 0.95;
    float row = abs(fract(place + 0.5) - 0.5);
    float wake = smoothstep(0.0, 0.015, lag) * exp(-6.0 * lag) * step(0.5, place) * smoothstep(0.42, 0.05, row) * smoothstep(3.3, 4.0, age);
    wake *= smoothstep(6.9 - 0.25 * place, 6.4 - 0.25 * place, age);
    vec3 hue = holeHue(floor(place + 0.5));
    color += hue * hue * wake * (0.5 + 7.0 * strand);
  }

  return vec4(color * cover, cover);
}

vec4 holeWisp(vec3 point, vec3 heading, float travel, float age) {
  float reach = length(point.xz);
  float height = abs(point.y) / reach;

  if (height > 0.13 || reach < HOLE_INNER || reach > HOLE_OUTER) {
    return vec4(0.0);
  }

  float value = holeRow(log(reach / HOLE_INNER) + 0.8 * height, atan(point.x, point.z) / TAU + 0.4 * height, 6.0, 11.0, age, 131.0);
  float density =
    pow(value, 3.0) *
    exp(-height / 0.045) *
    smoothstep(0.13, 0.07, height) *
    smoothstep(HOLE_INNER, 1.3 * HOLE_INNER, reach) *
    smoothstep(HOLE_OUTER, 14.0, reach);
  float shift = holeShift(point, reach, heading);
  float cover = 1.0 - exp(-0.5 * density * travel);

  return vec4(
    holeHeat(0.55 * pow(HOLE_INNER / reach, 0.6) * shift) * 1.1 * pow(HOLE_INNER / reach, 1.4) * shift * shift * cover,
    0.7 * cover
  );
}

vec3 holeSky(vec3 direction, float blur) {
  float level = dot(direction, normalize(vec3(0.5, 0.8, -0.33)));
  float warp = fbm(direction * 2.3 + 5.0, 2);
  vec3 bent = direction + 0.55 * (warp - 0.5) * vec3(1.0, -0.8, 0.6);
  float cloud = fbm(bent * 3.1 + 4.0, 4);
  float dust = fbm(bent * 6.3 + 31.0, 3);
  float band = exp(-square((level + 0.3 * (cloud - 0.5)) / 0.23));
  float ridge = 1.0 - abs(2.0 * dust - 1.0);
  float dark = smoothstep(0.45, 0.63, dust + 0.12 * band);
  vec3 total = vec3(0.0);

  for (int layer = 0; layer < 3; layer += 1) {
    float scale = layer == 0 ? 17.0 : layer == 1 ? 45.0 : 95.0;
    vec3 point = direction * scale;
    vec3 seed = hash3(floor(point) + 17.0 * float(layer));
    float side = length(fract(point) - 0.15 - 0.7 * seed.zxy) / scale;
    float size = layer == 0 ? 0.0011 : 0.0006;
    float wide = size + 0.7 * blur;
    float flux = square(size / wide) * pow(seed.y, layer == 0 ? 10.0 : 8.0) * (layer == 0 ? 60.0 : 16.0 + 30.0 * band);
    vec3 tone = mix(vec3(0.4, 0.62, 1.0), vec3(1.0, 0.62, 0.35), smoothstep(0.35, 0.9, seed.z));
    total += tone * flux * (exp(-square(side / wide)) + (layer == 0 ? 0.03 * exp(-side / 0.006) : 0.0));
  }

  vec3 gas = mix(vec3(0.02, 0.07, 0.22), vec3(0.24, 0.05, 0.32), smoothstep(0.38, 0.62, warp));
  gas = mix(gas, vec3(0.04, 0.32, 0.36), smoothstep(0.0, 0.7, direction.x) * smoothstep(0.4, 0.6, cloud));
  gas = mix(gas, vec3(0.7, 0.16, 0.2), smoothstep(0.62, 0.8, cloud) * band);
  vec3 nebula = gas * (0.12 + 2.2 * square(smoothstep(0.38, 0.78, cloud))) * (0.35 + 1.1 * pow(ridge, 4.0));
  vec3 milk = vec3(0.5, 0.36, 0.3) * band * (0.12 + 0.7 * smoothstep(0.35, 0.75, cloud));

  return (total + milk + nebula) * mix(1.0, 0.1, dark * (0.45 + 0.55 * band)) + vec3(0.001, 0.0015, 0.004);
}

vec4 holeAdvance(vec4 path, float stride) {
  vec4 total = vec4(0.0);
  vec4 slope = vec4(0.0);

  for (int stage = 0; stage < 4; stage += 1) {
    vec4 now = path + slope * stride * (stage == 0 ? 0.0 : stage == 3 ? 1.0 : 0.5);
    slope = vec4(now.y, 1.5 * now.x * now.x - now.x, now.w, (3.0 * now.x - 1.0) * now.z);
    total += slope * (stage == 0 || stage == 3 ? 1.0 : 2.0);
  }

  return path + total * stride / 6.0;
}

vec2 holeClosest(vec3 gap, vec3 link, float sagging, vec3 heading, float stop) {
  float lean = dot(link, heading);
  float travel = dot(gap, heading);
  float share = saturate((lean * travel - dot(link, gap)) / max(dot(link, link) - lean * lean, 1e-5));

  vec3 across = normalize(cross(link, heading) + 1e-6);
  vec3 offset = gap + link * share - heading * clamp(travel + lean * share, 0.0, stop);
  offset -= across * across.y * sagging * dot(link, link) * share * (1.0 - share);

  return vec2(share, length(offset));
}

vec3 holeString(Ray near, float first, Ray far, bool bent, float age) {
  vec3 total = vec3(0.0);
  vec3 before = holeCore;
  float border = 1.0;

  if (age < 3.1) {
    border = smoothstep(
      1.2,
      0.6,
      holeClosest(holeCore - near.origin, holeBead(HOLE_BEADS, age).xyz - holeCore, 0.0, near.direction, first).y
    );
    border = max(border, smoothstep(2.8, 3.1, age));
  }

  if (border <= 0.0) {
    return total;
  }

  for (float place = 1.0; place <= min(HOLE_BEADS, 28.0 - 4.0 * age); place += 1.0) {
    vec4 bead = holeBead(place, age);
    bool behind = bent && dot(bead.xyz, near.direction) > 0.0;
    vec3 start = behind ? far.origin : near.origin;
    vec3 heading = behind ? far.direction : near.direction;
    float stop = behind ? FAR : first;
    vec3 offset = bead.xyz - start;
    float body = length(offset - heading * clamp(dot(offset, heading), 0.0, stop));
    vec2 thread = holeClosest(before - start, bead.xyz - before, -0.11 + 0.03 * sin(5.0 * age + 2.0 * place), heading, stop);

    if (min(body, thread.y) > 2.5) {
      before = bead.xyz;
      continue;
    }

    float glass = smoothstep(holeGlass - 0.5, holeGlass, distance(bead.xyz, holeCore));
    glass *= smoothstep(0.6, 2.2, distance(bead.xyz, before) / 0.2) * smoothstep(1.5, 1.9, age);
    float faded = saturate(1.0 - HOLE_RADIUS / length(bead.xyz));
    vec3 hue = holeHue(place);
    hue = mix(vec3(1.0, 0.04, 0.01), hue * hue, smoothstep(0.1, 0.5, faded)) * sqrt(faded);
    float size = bead.w;
    float shown = smoothstep(0.6, 0.0, dot(offset, heading) - stop);
    vec3 flare = hue * (0.6 * exp(-body / (0.8 * size + 0.01)) + 0.07 * exp(-body / 0.5) + 2.5 * smoothstep(size, 0.6 * size, body));
    flare += mix(hue, vec3(1.0), 0.6 * smoothstep(0.35, 0.6, faded)) * 5.0 * faded * exp(-square(body / (0.35 * size + 0.001)));
    total += flare * glass * shown * smoothstep(0.0, 0.05, size);
    float tail = square(smoothstep(0.15, 1.0, thread.x)) * smoothstep(2.4, 3.2, age);
    vec3 glow = mix(hue, vec3(1.0), 0.35) * (0.8 * exp(-square(thread.y / 0.011)) + 0.08 * exp(-thread.y / 0.06));
    glow += mix(hue, vec3(1.0), 0.3 * tail) * 1.6 * tail * exp(-square(thread.y / (0.7 * size * tail + 0.012)));
    total += glow * shown * smoothstep(0.0, 0.05, size) * smoothstep(1.7, 2.3, age) * faded;
    before = bead.xyz;
  }

  return total * border;
}

vec3 holeStreamPlace(float share) {
  float turn = share * HOLE_STREAM;
  float reach = length(HOLE_PLANET.xz) * exp(-turn);
  float angle = atan(HOLE_PLANET.x, HOLE_PLANET.z) + 0.4 * turn + 1.6 * turn * turn * turn * turn;

  return vec3(reach * sin(angle), HOLE_PLANET.y * (1.0 - share) + 9.0 * share * (1.0 - share), reach * cos(angle));
}

vec4 holeStream(vec3 origin, vec3 heading, float stop, float blur, float age) {
  float share = 0.0;
  float nearest = FAR;
  vec3 before = holeStreamPlace(0.0);

  if (holeClosest(before - origin, holeStreamPlace(1.0) - before, 0.0, heading, stop).y > 14.0) {
    return vec4(0.0);
  }

  for (float place = 1.0; place < 7.5; place += 1.0) {
    vec3 after = holeStreamPlace(place / 7.0);
    vec2 close = holeClosest(before - origin, after - before, 0.0, heading, stop);

    if (close.y < nearest) {
      nearest = close.y;
      share = (place - 1.0 + close.x) / 7.0;
    }

    before = after;
  }

  if (nearest > 4.0) {
    return vec4(0.0);
  }

  vec3 center = holeStreamPlace(share);
  vec3 along = normalize(holeStreamPlace(share + 0.01) - center);
  vec3 offset = center - origin;
  vec3 across = normalize(cross(along, heading));
  float travel = dot(offset, heading);
  float side = dot(offset, across);
  float stretch = share * 80.0;
  float width = mix(2.6, 0.7, smoothstep(0.0, 0.5, share)) + 0.9 * smoothstep(0.7, 1.0, share);
  width *= 0.75 + 0.5 * noise(vec2(stretch * 0.25 - 2.0 * age, 3.0));
  float spot = side / width;
  float flow = stretch - 7.0 * age;
  float swirl = side + 0.5 * width * (noise(vec2(flow * 0.3, side * 0.5)) - 0.5);
  float strands = noise(vec2(flow * 0.35, swirl * 5.0)) * 0.6 + noise(vec2(flow * 0.9, swirl * 14.0)) * 0.4;
  vec2 grid = vec2(flow * 1.1, swirl * 5.0);
  vec2 cell = floor(grid);
  vec3 seed = hash3(cell + 7.0);
  vec2 local = (fract(grid) - 0.3 - 0.4 * seed.xy) / vec2(1.1, 5.0);
  float spark = step(0.55, seed.z) * exp(-square(length(local * vec2(0.4, 1.0)) / (0.03 + blur)));
  float profile = exp(-spot * spot * 2.0);
  float ends = smoothstep(0.03, 0.12, share) * smoothstep(1.0, 0.85, share) * smoothstep(0.0, 2.0, travel) * step(travel, stop);
  vec3 color = holeHeat(0.26 + 0.2 * strands + 0.1 * share) * (0.1 + 2.2 * pow(strands, 3.0)) + vec3(1.0, 0.6, 0.3) * 3.0 * spark * seed.y;
  float cover = saturate(profile * smoothstep(0.25, 0.6, strands) * 0.9) * ends;

  return vec4(color * profile * ends, cover);
}

vec3 holePlanet(vec3 point, vec3 heading) {
  vec3 normal = normalize(point - HOLE_PLANET);
  vec3 sun = normalize(-HOLE_PLANET);
  float facing = dot(normal, sun);
  float rough = fbm(normal * 3.0 + 7.0, 5);
  float cracks = pow(1.0 - abs(2.0 * fbm(normal * 4.0 + 0.9 * rough, 4) - 1.0), 14.0);
  float level = dot(normal, HOLE_BELT);
  float stripes = noise(vec2(level * 11.0 + 1.6 * rough, 2.0)) * 0.6 + 0.4 * noise(level * 31.0 + 3.0 * rough);
  vec3 ground = mix(vec3(0.05, 0.12, 0.16), vec3(0.36, 0.28, 0.22), stripes) * (0.5 + rough);
  float day = smoothstep(-0.15, 0.7, facing);
  float pulled = smoothstep(-0.9, 0.9, dot(normal, normalize(sun + vec3(0.35, 0.3, 0.0))));
  vec3 color = ground * (vec3(1.5, 0.85, 0.45) * day + vec3(0.02, 0.035, 0.07));
  color += holeHeat(0.24 + 0.35 * pulled) * cracks * pulled * 6.0 + holeHeat(0.3) * square(pulled) * pulled * 0.8 * rough;
  float rim = pow(1.0 - saturate(-dot(normal, heading)), 3.5);

  return color + vec3(0.25, 0.55, 1.0) * rim * (0.08 + 1.1 * smoothstep(-0.4, 0.5, facing));
}

vec4 holeBelt(vec3 origin, vec3 heading, float stop, float blur) {
  float travel = dot(HOLE_PLANET - origin, HOLE_BELT) / dot(heading, HOLE_BELT);

  if (travel < 0.0 || travel > stop) {
    return vec4(0.0);
  }

  vec3 spot = origin + heading * travel - HOLE_PLANET;
  float reach = length(spot) / HOLE_PLANET_SIZE;

  if (reach < 1.3 || reach > 2.5) {
    return vec4(0.0);
  }

  vec3 sun = normalize(-HOLE_PLANET);
  float fine = smoothstep(0.012, 0.002, blur);
  float ice = mix(0.5, noise(spot * 9.0), fine) * mix(0.5, noise(spot * 31.0), fine) * 4.0;
  float bands = noise(reach * 23.0);
  float lines = 0.45 * bands + 0.3 * noise(reach * 71.0) + 0.25 * mix(0.5, noise(reach * 240.0), fine);
  float cover = smoothstep(0.3, 0.6, lines) * smoothstep(1.3, 1.42, reach) * smoothstep(2.5, 2.3, reach);
  float middle = dot(spot, sun);
  float shade = middle < 0.0 ? smoothstep(0.92, 1.05, length(spot - middle * sun) / HOLE_PLANET_SIZE) : 1.0;

  vec3 color = mix(vec3(0.95, 0.42, 0.22), vec3(0.85, 0.82, 0.86), smoothstep(0.25, 0.75, noise(reach * 11.0 + 5.0)));

  return vec4(color * (0.05 + 0.75 * shade) * (0.15 + 1.1 * lines * lines + 0.35 * ice * lines), 0.85) * cover;
}

vec3 holeJets(Ray near, float first, Ray far, bool bent, float age) {
  vec3 total = vec3(0.0);

  for (int line = 0; line < (bent ? 2 : 1); line += 1) {
    vec3 start = line == 0 ? near.origin : far.origin;
    vec3 heading = line == 0 ? near.direction : far.direction;
    float level = max(dot(heading.xz, heading.xz), 0.001);
    vec3 point = start + heading * clamp(-dot(start.xz, heading.xz) / level, 0.0, line == 0 ? first : FAR);
    float height = abs(point.y);
    float width = 0.12 + 0.035 * height;
    float pulse = 0.35 + 1.5 * pow(0.5 + 0.5 * sin(TAU * (0.11 * height - 2.0 * age)), 4.0);
    float side = length(point.xz);
    total +=
      vec3(0.25, 0.5, 1.0) *
      (exp(-square(side / width)) + 0.12 * exp(-side / (3.0 * width))) *
      pulse *
      exp(-height / 14.0) *
      smoothstep(1.5, 4.0, height) /
      sqrt(level);
  }

  return total * 0.5;
}

vec4 holeTrace(Ray ray, float limit, float age) {
  if (holeFade <= 0.0) {
    return vec4(0.0, 0.0, 0.0, limit < FAR ? 1.0 : 0.0);
  }

  vec3 origin = (ray.origin - HOLE_CENTER) * HOLE_FRAME;
  vec3 direction = ray.direction * HOLE_FRAME;
  float radius = max(length(origin), 1.03 * HOLE_RADIUS);
  vec3 outward = origin / radius;
  float rise = dot(direction, outward);
  vec3 tangent = direction - rise * outward + 1e-5;
  float across = max(length(tangent), 0.0005);
  tangent /= across;
  float start = HOLE_RADIUS / radius;
  vec4 path = vec4(start, -start * rise / across, 0.0, start / (across * across));
  float energy = path.y * path.y + path.x * path.x * (1.0 - path.x);
  bool caught = energy > HOLE_LIMIT ? path.y > 0.0 : path.x > 0.667;
  bool close = pixelWidth == 0.0 && age > 1.8;
  float solid = limit;
  bool earth = false;
  float longest = mix(0.28, 0.2, smoothstep(2.4, 3.2, age));

  if (age < 3.0) {
    vec2 span = sphereSpan(Ray(origin, direction), HOLE_PLANET, HOLE_PLANET_SIZE);
    earth = span.x > 0.0 && span.x < limit;
    solid = earth ? span.x : limit;
  }

  bool above = origin.y > 0.0;
  vec3 total = vec3(0.0);
  float clear = 1.0;
  vec3 before = origin;

  for (int visit = 0; visit < HOLE_STEPS; visit += 1) {
    float border = path.y <= 0.0 ? path.x : length(path.xy);

    if (path.x > 0.97 || clear < 0.01 || border < 0.06 || caught && path.x > 0.46) {
      break;
    }

    float stride = min(longest, 0.1 / (abs(path.y) + 0.01));
    float height = outward.y * cos(stride) + tangent.y * sin(stride);
    bool crossing = height > 0.0 != above;

    if (crossing) {
      stride = atan(abs(outward.y), abs(tangent.y));
      above = !above;
    }

    path = holeAdvance(path, stride);
    vec3 turned = outward * cos(stride) + tangent * sin(stride);
    tangent = tangent * cos(stride) - outward * sin(stride);
    outward = turned;
    vec3 point = outward * HOLE_RADIUS / path.x;
    float travelled = distance(point, origin);
    vec3 heading = normalize(tangent * path.x - outward * path.y);

    if (close) {
      vec4 wisp = holeWisp(mix(before, point, 0.5), heading, min(distance(before, point), solid) * smoothstep(1.8, 3.0, age), age);
      total += clear * wisp.rgb;
      clear *= 1.0 - wisp.a;
    }

    before = point;

    if (travelled > solid) {
      break;
    }

    if (crossing) {
      float reach = length(point.xz);

      if (reach > 0.9 * HOLE_INNER && reach < HOLE_OUTER + 5.0) {
        float blur = pixelWidth + pixelAngle * (HOLE_RADIUS * abs(path.z) / (path.x * path.x) + travelled);
        vec4 gas = holeGas(point, heading, blur, close, age);
        total += clear * gas.rgb;
        clear *= 1.0 - gas.a;
      }

      close = false;
    }
  }

  if (age < 3.4) {
    vec4 stream = holeStream(origin, direction, solid, pixelAngle * 30.0, age);
    total = total * (1.0 - stream.a) + stream.rgb;
    clear *= 1.0 - stream.a;
  }

  if (earth) {
    sceneReach = solid;
    total += clear * holePlanet(origin + direction * solid, direction);
    clear = 0.0;
  }

  if (age < 3.0) {
    vec4 belt = holeBelt(origin, direction, solid, pixelAngle);
    total = total * (1.0 - belt.a) + belt.rgb;
    clear *= 1.0 - belt.a;
  }

  if (earth) {
    return vec4(total, 0.0);
  }

  if (limit < FAR) {
    return vec4(total, clear) * vec4(vec3(holeFade), 1.0);
  }

  float strength = length(path.xy);
  float rest = atan(path.x, -path.y);
  rest += 1.5 * strength * (2.0 / 3.0 - cos(rest) + cos(rest) * cos(rest) * cos(rest) / 3.0) + 0.23 * PI * strength * strength * rest;
  vec3 leaving = outward * cos(rest) + tangent * sin(rest);
  float impact = HOLE_RADIUS / sqrt(energy);
  Ray far = Ray(impact * (outward * sin(rest) - tangent * cos(rest)), leaving);
  float first = rise < 0.0 ? -rise * radius : FAR;
  bool bent = !caught && rise < 0.0;

  if (!caught && clear > 0.01) {
    float spread = abs(path.z * cos(rest) + path.w * sin(rest)) / strength;
    total += clear * holeSky(leaving, pixelAngle * max(spread, 1.0));
  }

  if (age > 1.5) {
    total += holeString(Ray(origin, direction), first, far, bent, age);
  }

  if (!caught) {
    total += holeJets(Ray(origin, direction), first, far, bent, age);
  }

  return vec4(total * holeFade, 0.0);
}
