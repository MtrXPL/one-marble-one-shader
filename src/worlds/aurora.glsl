const vec3 AURORA_GREEN = vec3(0.03, 1.0, 0.24);
const vec3 AURORA_TEAL = vec3(0.0, 0.65, 0.75);
const vec3 AURORA_VIOLET = vec3(0.4, 0.06, 1.0);
const vec3 AURORA_PINK = vec3(1.0, 0.08, 0.42);
const vec3 AURORA_EMBER = vec3(1.0, 0.5, 0.2);
const vec3 AURORA_LAMP = vec3(1.0, 0.5, 0.16);
const vec3 AURORA_FROST = vec3(0.5, 0.86, 1.0);
const vec3 AURORA_HUES[4] = vec3[](AURORA_GREEN, vec3(0.05, 0.75, 0.95), AURORA_VIOLET, AURORA_PINK);
// horizontal drift of the field lines per unit of height, all rays run together in that direction
const vec2 AURORA_LEAN = vec2(-0.49, 0.12);
const vec2 AURORA_LAKE = vec2(0.0, -32.0);
const float AURORA_SHORE = 140.0;
// place of the cabin along the shore
const float AURORA_CABIN = -46.0;
const int AURORA_CURTAIN_STEPS = 13;
const int AURORA_PEAK_STEPS = 33;
const int AURORA_ICE_STEPS = 9;

// light that a white surface gets from the whole sky
#define auroraSky stateA.xyz
#define auroraStorm stateA.w
#define auroraCenter stateB.xyz
// length of the needles, 1 when fully grown
#define auroraNeedles stateB.w
// how far the six long and the six short splinters are out
#define auroraOpen stateC.xy
#define auroraFrost stateC.z
#define auroraCore stateC.w
#define auroraTurn mat3(stateD.xyz, stateE.xyz, stateF.xyz)
#define auroraSquash stateD.w
// brightness of the curtains
#define auroraPower stateE.w
// scale of the pattern in the sky, small when the bands are far apart
#define auroraSpread stateF.w
#define auroraImpacts stateG
#define auroraReach stateI.x
// 1 for the rest of a light path that has met the marble
#define auroraTouched stateJ.x
#define auroraCoreLight stateH.xyz
// moves the curtains across the sky, chosen so that one of them hangs overhead
#define auroraShift stateH.w

Door auroraDoor() {
  return Door(vec3(0.0, 2.15, -64.0), mat3(1.0));
}

float auroraLane(float along) {
  return 1.3 * sin(TAU * smoothstep(5.0, 60.0, -along));
}

vec3 auroraBase(float age) {
  float part = clamp(age, 0.0, 8.0) / 8.0;
  float along = -3.2 - 8.0 * age - 5.0 * sin(TAU * part) * square(sin(PI * part));

  return vec3(auroraLane(along), 0.0, along);
}

vec3 auroraOrbit(float age) {
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 3.2, 1.8, 0.0), vec4(0.02, 3.3, 0.5, 0.8), vec4(0.35, 2.7, 0.24, 1.6), vec4(1.2, 2.5, 0.42, 2.5), vec4(1.95, 3.0, 0.7, 3.5),
  vec4(1.75, 3.5, 1.0, 4.7), vec4(0.25, 4.6, 1.1, 6.2), vec4(0.0, 3.2, 2.15, 8.0)
  );

  return pathAt(keys, vec3(0.0), vec3(0.0), age);
}

Camera auroraCamera(float age) {
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(0.0, 0.8, 0.0, 0.8), vec4(0.0, 0.6, 0.0, 1.6), vec4(0.0, 1.2, 0.0, 2.5), vec4(0.0, 2.9, 0.0, 3.6),
  vec4(0.0, 4.7, 0.0, 4.7), vec4(0.0, 1.25, 0.0, 6.2), vec4(0.0, 2.15, 0.0, 8.0)
  );
  vec3 orbit = auroraOrbit(age);
  vec3 base = auroraBase(age);

  return lookAt(
    base + vec3(sin(orbit.x) * orbit.y, orbit.z, cos(orbit.x) * orbit.y),
    base + pathAt(keys, vec3(0.0), vec3(0.0), age),
    vec3(0.0, 1.0, 0.0),
    FOCAL
  );
}

float auroraSpring(float value) {
  float back = saturate(value) - 1.0;

  return 1.0 + back * back * (2.3 * back + 1.3);
}

float auroraHeight(float age) {
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.35, 0.0, 0.0, 2.0), vec4(1.12, 0.0, 0.0, 2.3), vec4(1.35, 0.0, 0.0, 2.9), vec4(3.2, 0.0, 0.0, 4.0), vec4(4.2, 0.0, 0.0, 4.6),
  vec4(4.0, 0.0, 0.0, 5.3), vec4(2.2, 0.0, 0.0, 6.5), vec4(1.8, 0.0, 0.0, 8.0)
  );

  if (age < 1.0) {
    float fall = max(age, 0.0);

    return BALL_START.y + fall * fall * (2.7 - 3.8 * fall);
  }

  if (age < 2.0) {
    float hop = fract((age - 1.0) / 0.5);

    return BALL_RADIUS + (age < 1.5 ? 0.22 : 0.05) * 4.0 * hop * (1.0 - hop);
  }

  return pathAt(keys, vec3(2.0, 0.0, 0.0), vec3(0.0), age).x;
}

float auroraWave(float position) {
  float part = 2.0 * fract(position) - 1.0;

  return 4.0 * part * (abs(part) - 1.0);
}

vec2 auroraSheet(vec2 foot, float age, float fine) {
  float flow = 0.048 * age;
  vec2 spot = foot * auroraSpread;
  spot = vec2(0.94 * spot.x - 0.34 * spot.y, 0.34 * spot.x + 0.94 * spot.y);
  spot.x += 0.4 * auroraWave(0.175 * spot.y + flow) + (0.05 + 0.1 * fine) * auroraWave(0.46 * spot.y - 1.5 * flow + 0.16);
  spot.y += 0.45 * auroraWave(0.27 * spot.x - 0.9 * flow + 0.32);
  spot.x += 0.17 * fine * auroraWave(0.59 * spot.y + 1.9 * flow);
  spot.y += 0.12 * fine * auroraWave(0.97 * spot.x - 2.3 * flow);

  return vec2(0.62 * spot.x + auroraShift, spot.y);
}

Marble auroraBall(float age) {
  vec3 center = auroraBase(age);
  center.y = auroraHeight(age);

  float since = max(age - 4.0, 0.0);
  float pulse = exp(-5.0 * fract(2.0 * age));
  auroraStorm = smoothstep(3.94, 4.08, age) * exp(-1.0 * since);
  auroraPower = 0.85 + 0.12 * pulse + 1.7 * auroraStorm + 0.3 * smoothstep(0.0, 0.8, since);
  auroraSpread = 1.25 - 0.5 * smoothstep(0.0, 1.6, since) - 0.012 * age;
  auroraSky = mix(vec3(0.03, 0.084, 0.078), vec3(0.055, 0.1, 0.09), auroraStorm) * auroraPower;

  float shrink = smoothstep(4.0, 4.14, age);
  auroraNeedles =
    auroraSpring((age - 2.0) / 0.45) * (0.78 + 0.22 * smoothstep(2.4, 3.6, age) - 0.12 * smoothstep(3.7, 3.98, age)) * (1.0 - shrink);
  auroraNeedles = age < 2.0 ? 0.0 : auroraNeedles;
  auroraOpen.x = auroraSpring((age - 4.0) / 0.5) * (1.0 - smoothstep(6.45, 6.9, age));
  auroraOpen.y = auroraSpring((age - 4.08) / 0.6) * (1.0 - smoothstep(5.95, 6.4, age));
  auroraOpen *= step(4.0, age);
  auroraFrost = smoothstep(1.4, 2.1, age) * (1.0 - smoothstep(4.0, 4.2, age));
  auroraCore = mix(BALL_RADIUS, 0.27, smoothstep(2.0, 2.3, age) * (1.0 - smoothstep(6.4, 7.2, age)));
  auroraSquash = 1.0 - 0.2 * window(age, 0.98, 1.02, 0.06) + 0.08 * window(age, 1.12, 1.16, 0.07);

  vec3 orbit = auroraOrbit(age);
  vec3 facing = normalize(vec3(sin(orbit.x) * orbit.y, orbit.z - center.y, cos(orbit.x) * orbit.y));
  vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), facing));
  float wobble = 3.0 * (1.0 - smoothstep(1.8, 4.0, age)) + 0.3 * sin(1.7 * age);
  mat3 turn = mat3(side, cross(facing, side), facing) * rotation3(normalize(vec3(0.8, 0.6, 0.0)), wobble);
  turn = turn * rotation3(vec3(0.0, 0.0, 1.0), 0.45 * age);
  stateD.xyz = turn[0];
  stateE.xyz = turn[1];
  stateF.xyz = turn[2];
  auroraShift = 0.0;
  auroraShift = mix(0.4, 0.0, smoothstep(3.6, 4.3, age)) - auroraSheet(vec2(0.0), age, 1.0).x;
  auroraImpacts = vec4(auroraBase(1.0).xz, auroraBase(2.0).xz);
  auroraCenter = center;
  auroraCoreLight = mix(BALL_LIGHT, 1.5 * AURORA_FROST, saturate(auroraNeedles));
  auroraCoreLight *= 1.0 + 1.5 * auroraStorm + 0.8 * exp(-square((age - 2.05) / 0.12));

  float reach = BALL_RADIUS + step(1.5, age) * 0.02;
  reach = max(reach, 0.3 + 0.95 * auroraNeedles);
  reach = max(reach, max(auroraOpen.x * 1.32, auroraOpen.y * 1.0) + 0.27 * step(4.0, age) * step(age, 7.2));

  auroraReach = reach;
  auroraTouched = pixelWidth == 0.0 ? 0.0 : auroraTouched;

  return Marble(center, reach, mix(1.45, 1.31, smoothstep(1.5, 2.1, age) * (1.0 - smoothstep(6.6, 7.3, age))));
}

vec3 auroraFold(vec3 point) {
  const vec3 mirror = vec3(-0.5, -0.809017, 0.309017);

  for (int index = 0; index < 3; index += 1) {
    point = vec3(abs(point.xy), point.z);
    point -= 2.0 * min(0.0, dot(point, mirror)) * mirror;
  }

  return vec3(abs(point.xy), point.z);
}

float auroraNeedle(vec3 point, vec3 axis, vec3 facet, float size, float width) {
  float along = dot(point, axis);
  float across = max(dot(point, facet), 0.86 * length(point - along * axis));

  return max(across - width * (1.0 - along / size), along - size);
}

vec3 auroraHue(float value) {
  float slot = fract(value) * 4.0;
  int index = int(slot);

  return mix(AURORA_HUES[index], AURORA_HUES[(index + 1) % 4], smoothstep(0.2, 0.8, fract(slot)));
}

float auroraBranch(vec2 spot, vec2 root, float size, float width) {
  spot -= root;
  float along = dot(spot, vec2(0.5, 0.866));

  return max(abs(dot(spot, vec2(0.866, -0.5))) + width * abs(along) / size - width, -along);
}

Part auroraSplinters(vec3 local, Part core) {
  float reach = length(local.xy);
  float turn = atan(local.y, local.x);

  for (int ring = 0; ring < 2; ring += 1) {
    float open = ring == 0 ? auroraOpen.x : auroraOpen.y;

    if (open < 0.02) {
      continue;
    }

    float shifted = turn - float(ring) * PI / 6.0;
    float sector = floor(shifted / (PI / 3.0) + 0.5);
    float angle = shifted - sector * PI / 3.0;
    vec2 arm = reach * vec2(cos(angle), abs(sin(angle)));
    float size = (ring == 0 ? 0.42 : 0.24) * min(open, 1.0);
    float width = ring == 0 ? 0.06 : 0.075;
    float along = arm.x - (ring == 0 ? 0.86 : 0.72) * open;
    float across = abs(along) * width / size - width;
    float gap = max(0.866 * arm.y + 0.5 * abs(local.z), abs(local.z)) + across;

    if (ring == 0) {
      vec2 spot = vec2(along, arm.y);
      float branch = auroraBranch(spot, vec2(-0.1, 0.0), 0.26 * open, 0.032);
      branch = min(branch, auroraBranch(spot, vec2(0.12, 0.0), 0.17 * open, 0.026));
      gap = min(gap, max(branch, branch * 0.5 + abs(local.z) - 0.013));
    }

    vec3 hue = auroraHue((sector + 0.5 * float(ring)) / 6.0 + 0.04);
    Part splinter = glassPart(0.9 * gap, max(0.7 * (width - abs(along) * width / size), 0.012), hue * (0.8 + 1.2 * auroraStorm));
    splinter.tint = mix(vec3(1.0), hue, 0.2);
    core = joinParts(core, splinter, 0.02 + 0.2 * (1.0 - smoothstep(0.1, 0.6, open)));
  }

  return core;
}

float auroraFern(vec3 heading, float growth) {
  float along = acos(clamp(-heading.y, -1.0, 1.0));
  float turn = atan(heading.z, heading.x) * 8.0 / TAU;
  float slot = floor(turn);
  float across = (turn - slot - 0.5) * TAU / 8.0 * sin(along) + 0.04 * sin(7.0 * along + 5.0 * slot);
  float beside = abs(across);
  float lift = along + 0.2 * hash1(slot + 3.0);
  float stem = smoothstep(0.022, 0.006, beside);
  float barb = abs(fract(7.0 * (lift - 0.9 * beside)) - 0.5) * 2.0;
  float twig = abs(fract(24.0 * (lift + 0.35 * beside)) - 0.5) * 2.0;
  float fern = max(stem, smoothstep(0.55, 0.85, barb) * smoothstep(0.42, 0.1, beside));
  fern = max(fern, 0.75 * smoothstep(0.4, 0.8, twig) * smoothstep(0.15, 0.6, barb));

  return (0.16 + 0.84 * fern) * smoothstep(0.0, 0.3, 3.6 * growth - along - 0.7 * beside);
}

vec3 auroraRunner(float along, float age) {
  float wave = exp(-square((fract(along * 1.1 - 2.0 * age) - 0.5) / 0.16));

  return mix(vec3(0.35, 0.8, 1.0), auroraHue(0.9 * along - 0.12 * age), 0.5) * (0.25 + 4.5 * wave * wave);
}

Part auroraShape(vec3 point, float age) {
  if (age < 0.9 || age > 7.3) {
    return wholeMarble(point);
  }

  float border = length(point) - auroraReach;

  if (border > 0.25 && auroraReach > 0.5) {
    return glassPart(border, BALL_RADIUS, vec3(0.0));
  }

  vec3 local = point * auroraTurn;
  float gap = 0.0;

  if (age < 2.0) {
    vec3 scaled = point / vec3(2.0 - auroraSquash, auroraSquash, 2.0 - auroraSquash);
    gap = (length(scaled) - BALL_RADIUS) * min(auroraSquash, 2.0 - auroraSquash);
  } else {
    gap = length(local) - auroraCore;
  }

  Part whole = glassPart(gap, auroraCore, auroraCoreLight);

  if (auroraNeedles > 0.0) {
    vec3 heading = local / max(length(local), 0.001);
    float uneven = 0.86 + 0.28 * heading.x * heading.y - 0.2 * heading.z * heading.x;
    float size = 0.95 * auroraNeedles * uneven + auroraCore;
    vec3 folded = auroraFold(local);
    float needle = auroraNeedle(folded, vec3(0.525731, 0.0, 0.850651), vec3(-0.850651, 0.0, 0.525731), size, 0.075);
    needle = min(needle, auroraNeedle(folded, vec3(0.0, 0.356822, 0.934172), vec3(0.0, -0.934172, 0.356822), 0.78 * size, 0.055));
    needle = min(needle, auroraNeedle(folded, vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), 0.58 * size, 0.045));
    float along = length(local) / 1.25;
    vec3 light = vec3(0.0);

    if (needle < 0.3) {
      light = auroraRunner(along, age) * saturate(1.0 - 3.3 * needle);
    }

    if (auroraTouched > 0.5 && needle > 0.006) {
      return whole;
    }

    Part spikes = glassPart(0.9 * needle, 0.02 + 0.04 * saturate(1.0 - along), light);
    spikes.tint = vec3(0.86, 0.97, 1.0);

    whole = joinParts(whole, spikes, 0.05);
  }

  if (age > 4.0) {
    whole = auroraSplinters(local, whole);
  }

  return whole;
}

vec4 auroraSteps(vec4 value, vec4 firm) {
  vec4 level = floor(value + 0.5);
  vec4 offset = value - level;

  return level + offset * inversesqrt(1.0 + (offset * offset - 0.25) * firm);
}

int auroraLevel() {
  return pixelAngle > 0.006 || auroraTouched > 0.5
    ? 2
    : pixelWidth > 0.0015
      ? 1
      : 0;
}

vec3 auroraGlow(float rise, vec2 rays, float level) {
  float tall = 0.12 + 0.5 * rays.x;
  float over = max(rise, 0.0);
  float mood = hash1(level + 7.0);
  float border = exp(-over / 0.07);
  vec3 bump = (over - vec3(0.36, 0.8, 1.25)) / (vec3(0.08, 0.25, 0.3) + vec3(0.5, 0.6, 0.8) * tall);
  bump *= bump;
  bump = 1.0 / (1.0 + bump * (1.0 + 0.8 * bump));
  vec3 color = AURORA_GREEN * (1.15 - 0.5 * mood) * (exp(-over / tall) + 1.4 * border);
  color += AURORA_TEAL * (0.3 + 0.5 * mood) * bump.x;
  color += AURORA_VIOLET * (0.12 + 0.3 * mood + 0.35 * auroraStorm) * bump.y;
  color += AURORA_PINK * ((0.03 + 0.12 * mood + 0.2 * auroraStorm) * bump.z + (0.3 + 1.4 * auroraStorm) * border * border * border);

  return color * smoothstep(0.0, 0.035, rise) * (0.16 + 0.7 * rays.x * rays.x + 1.3 * rays.x * rays.y);
}

vec3 auroraCrown(vec2 slope, float age) {
  float away = length(slope);
  float power = 0.25 * smoothstep(2.5, 3.8, age) * smoothstep(7.0, 5.0, age) + 1.5 * auroraStorm;

  if (away > 1.3 || power < 0.02) {
    return vec3(0.0);
  }

  vec2 heading = slope / max(away, 0.001);
  float broad = noise(heading * 2.3 + vec2(0.4 * age, 11.0));
  float thin = noise(heading * 9.0 + vec2(-0.9 * age, 31.0));
  float reach = 0.25 + 0.7 * broad * broad + 0.25 * thin;
  float shine = exp(-square(away / reach)) * (0.25 + 1.5 * broad * thin) * smoothstep(-0.05, 0.22, away);
  vec3 color = mix(AURORA_PINK, AURORA_VIOLET, smoothstep(0.05, 0.3, away));

  return mix(color, AURORA_GREEN, smoothstep(0.25, 0.75, away)) * shine * power;
}

vec3 auroraCurtains(vec3 direction, float age) {
  float rise = direction.y;

  if (rise < 0.05) {
    return vec3(0.0);
  }

  vec2 slope = direction.xz / rise - AURORA_LEAN;
  vec3 total = auroraCrown(slope, age);
  float grain = pixelAngle / (rise * rise);
  float crossed = min(1.0 / rise, 5.0) * smoothstep(0.05, 0.3, rise);
  float height = 1.0;
  // small folds are left out where one step of the march would jump over them
  float fine = smoothstep(3.6, 0.9, length(slope));
  vec4 width = max(vec4(0.018, 0.24, 0.018, 0.24), 0.8 * grain);
  vec4 firm = 1.0 / (0.25 + width * width);
  vec2 before = auroraSheet(slope, age, fine);
  int budget = AURORA_CURTAIN_STEPS - 2 * auroraLevel();

  vec2 ahead = before;
  vec2 trend = vec2(0.0);
  float far = 1.0;

  for (int index = 0; index < 2 * budget; index += 1) {
    vec2 after = ahead;
    float next = far;

    if (index % 2 == 0) {
      float part = (float(index / 2 + 1) + 0.5 * (dither - 0.5)) / float(budget);
      far = 1.0 + 2.2 * part * sqrt(part);
      ahead = auroraSheet(slope * far, age, fine);
      vec2 course = (ahead - before) / (far - height);
      vec2 curve = index == 0 ? vec2(0.0) : (course - trend) * (far - height) * 0.17;
      after = 0.5 * (before + ahead) - curve;
      next = 0.5 * (height + far);
      trend = course;
    }

    float middle = 0.5 * (before.x + after.x);
    float change = after.x - before.x;
    float span = max(0.5 * abs(change), 0.002);
    vec4 passed = auroraSteps(middle + vec4(span, span, -span, -span), firm);
    vec2 amount = (passed.xy - passed.zw) * vec2(0.62, 0.38) * (next - height) * crossed / (2.0 * span);

    if (amount.x + amount.y > 0.016) {
      float level = floor(middle + 0.5);
      float place = saturate((level - middle) / (abs(change) < 0.001 ? 0.001 : change) + 0.5);
      float cross = mix(height, next, place);
      vec2 found = mix(before, after, place);
      vec2 rays = vec2(0.45);

      if (abs(found.x - level) < 0.15) {
        float nudge = 0.2 * (next - height);
        vec2 first = auroraSheet(slope * (cross - nudge), age, fine);
        vec2 second = auroraSheet(slope * (cross + nudge), age, fine);
        float steep = second.x - first.x;
        steep = (steep < 0.0 ? -1.0 : 1.0) * max(abs(steep), 0.004);
        float shift = clamp((level - first.x) / steep, -1.5, 2.5);
        found = mix(first, second, shift);
        cross += (2.0 * shift - 1.0) * nudge;
        amount.x *= clamp(0.4 * abs(change / steep), 0.25, 3.0);
        rays = vec2(noise(found.y * 9.0 + 31.0 * level - 1.1 * age), noise(found.y * 34.0 - 2.7 * age));
        rays = mix(rays * rays * (3.0 - 2.0 * rays), vec2(0.5), smoothstep(vec2(0.05, 0.014), vec2(0.2, 0.06), vec2(grain)));
        rays = mix(rays, vec2(0.45), smoothstep(vec2(0.03, 0.02), vec2(0.15, 0.1), vec2(abs(level - found.x))));
      }

      float slow = 0.5 + 0.3 * auroraWave(0.27 * found.y + 0.31 * level + 0.09 * age) + 0.2 * auroraWave(0.71 * found.y - 0.13 * age);
      float strength = (0.2 + 1.5 * smoothstep(0.2, 0.8, slow)) * (0.55 + 0.9 * hash1(level + 40.0));
      total +=
        auroraGlow(cross - 1.0 - 0.05 * auroraWave(0.6 * found.y + 0.3 * level) - 0.05, rays, level) * (amount.x + amount.y) * strength;
    }

    before = after;
    height = next;
  }

  total *= auroraPower * 0.21;

  return max(mix(vec3(luminance(total)), total, 1.3), 0.0);
}

vec3 auroraStars(vec3 direction, float age) {
  vec3 pole = normalize(vec3(0.55, 0.45, 0.7));
  float band = dot(direction, pole) + 0.05;
  vec3 total = vec3(0.002, 0.004, 0.011);
  float milky = exp(-square(band / 0.2));

  if (milky > 0.02) {
    float cloud = fbm(direction * 5.0 + 3.0, 3);
    float dust = smoothstep(0.42, 0.62, fbm(direction * 7.0 + 21.0, 3)) * exp(-square((band + 0.02) / 0.09));
    total += milky * mix(vec3(0.05, 0.065, 0.12), vec3(0.16, 0.12, 0.13), milky * cloud) * cloud * cloud * (1.0 - 0.85 * dust);
  }

  for (int layer = 0; layer < 3; layer += 1) {
    float scale = 38.0 * exp2(float(layer) * 0.8);
    vec3 cell = floor(direction * scale);
    vec3 seed = hash3(cell + 61.0 * float(layer));
    vec3 star = cell + 0.25 + 0.5 * seed;
    float away = length(cross(direction, star)) / scale;
    float size = max(0.0008, 0.75 * pixelAngle);
    float shine = pow(seed.y, 24.0 - 8.0 * float(layer) * milky) * (0.75 + 0.25 * sin(age * (5.0 + 9.0 * seed.x) + 40.0 * seed.z));
    vec3 color = mix(vec3(1.0, 0.72, 0.5), vec3(0.6, 0.78, 1.0), seed.z);
    total += color * shine * 3.5 * square(0.0008 / size) * exp(-square(away / size));
  }

  for (int index = 0; index < 4; index += 1) {
    float start = 0.9 + 1.7 * float(index);
    float since = age - start;

    if (since < 0.0 || since > 0.9) {
      continue;
    }

    vec3 seed = hash3(float(index) + 5.0) - 0.5;
    vec3 from = vec3(seed.x * 1.6, 0.55 + 0.4 * seed.z, index == 1 ? 0.2 : -1.0);
    vec3 speed = vec3(seed.y > 0.0 ? 0.8 : -0.8, -0.28, 0.0);
    vec3 head = normalize(from + speed * since);
    vec3 tail = normalize(from + speed * max(since - 0.3, 0.0));
    float along = saturate(dot(direction - tail, head - tail) / (dot(head - tail, head - tail) + 0.0001));
    float away = length(direction - mix(tail, head, along));
    total += vec3(0.8, 1.0, 0.95) * 4.0 * along * along * exp(-square(away / max(0.0011, pixelAngle))) * smoothstep(0.9, 0.5, since);
  }

  return total;
}

vec3 auroraRelief(vec2 position) {
  vec2 cell = floor(position);
  vec2 part = position - cell;
  vec2 blend = part * part * part * (part * (part * 6.0 - 15.0) + 10.0);
  vec4 corners = hash4(cell.x + cell.y * 157.0 + vec4(0.0, 1.0, 157.0, 158.0));
  vec2 edge = corners.yz - corners.x;
  float twist = corners.x - corners.y - corners.z + corners.w;

  return vec3(
    corners.x + dot(edge, blend) + twist * blend.x * blend.y,
    30.0 * part * part * (1.0 - part) * (1.0 - part) * (edge + twist * blend.yx)
  );
}

float auroraPeaks(vec2 spot, int octaves, float ceiling) {
  vec2 offset = spot - AURORA_LAKE;
  float reach = length(offset);
  float rise = smoothstep(700.0, 2900.0, reach) * smoothstep(4600.0, 3500.0, reach);
  float throne = 620.0 * max(0.0, 1.0 - length((offset - vec2(-40.0, -3200.0)) * vec2(1.0, 0.7)) / 1000.0);
  vec2 position = spot / 700.0 + vec2(3.7, 1.3);
  vec2 slope = vec2(0.0);
  float total = 0.0;
  float weight = 1.0;
  float height = 0.0;

  for (int octave = 0; octave < octaves; octave += 1) {
    vec3 relief = auroraRelief(position);
    slope += relief.yz;
    total += weight * relief.x / (1.0 + dot(slope, slope));
    weight *= 0.5;
    height = rise * (480.0 * total - 40.0) + throne * (0.2 + 0.8 * total);

    if (height + weight * 2.0 * (480.0 * rise + 0.8 * throne) < ceiling) {
      break;
    }

    position =
      mat2(
         1.6,  1.2,
        -1.2,  1.6
      ) *
        position +
      9.1;
  }

  return height;
}

vec4 auroraMassif(Ray ray) {
  float level = float(auroraLevel());
  float growth = level > 1.0 ? 1.2 : 1.05;
  float plane = length(ray.direction.xz);
  float first = max(floor(log(0.74 + 4.2 * ray.direction.y / plane) / log(growth)), 0.0);
  float reach = 950.0 / plane * pow(growth, first);
  float before = 0.0;
  bool solid = false;

  for (int index = int(first); index < AURORA_PEAK_STEPS && reach < 4400.0; index += 1) {
    vec3 place = ray.origin + ray.direction * reach;
    float gap = place.y - auroraPeaks(place.xz, 5, place.y);

    if (gap < 0.0) {
      reach *= mix(1.0, 1.0 / growth, saturate(gap / min(gap - before, -0.01)));
      solid = true;
      break;
    }

    before = gap;
    reach *= growth;
  }

  if (!solid) {
    return vec4(0.0);
  }

  vec3 point = ray.origin + ray.direction * reach;
  float nudge = 1.5 + 1.5 * footprint(reach);
  vec3 levels = vec3(0.0);

  for (int index = 0; index < 3; index += 1) {
    levels[index] = auroraPeaks(point.xz + nudge * vec2(index == 1, index == 2), 7 - auroraLevel(), -FAR);
  }

  vec3 normal = normalize(vec3(levels.x - levels.y, nudge, levels.x - levels.z));
  float patches = noise(point.xz / 37.0);
  float snow = smoothstep(0.5, 0.64, normal.y + 0.12 * (patches - 0.5) + 0.08 * smoothstep(150.0, 600.0, point.y));
  float forest = smoothstep(210.0, 90.0, point.y + 150.0 * (noise(point.xz / 140.0) - 0.5) + 60.0 * (patches - 0.5));
  vec3 color = mix(vec3(0.075, 0.075, 0.09) * (0.5 + noise(vec2(point.x / 60.0, point.y / 9.0))), vec3(0.74, 0.8, 0.88), snow);
  color = mix(color, vec3(0.05, 0.06, 0.06) * (0.5 + patches), 0.85 * forest);
  vec2 inward = normalize(AURORA_LAKE - point.xz);
  float key = saturate(dot(normal, normalize(vec3(inward + 1.5 * vec2(-inward.y, inward.x), 0.8).xzy)));
  float back = saturate(dot(normal, normalize(vec3(inward - 1.5 * vec2(-inward.y, inward.x), 0.5).xzy)));
  vec3 light = auroraSky * (0.06 + 0.12 * normal.y + 5.2 * key) + vec3(0.09, 0.03, 0.2) * auroraPower * back;
  float haze = 1.0 - exp(-reach / 18000.0 - 0.3 * exp(-point.y / 60.0));

  return vec4(mix(color * (light + vec3(0.001, 0.002, 0.006)), auroraSky * 0.4 + vec3(0.001, 0.003, 0.008), haze), 1.0);
}

vec4 auroraHut(vec2 spot, float blur, float age) {
  float wall = boxDistance(spot - vec2(0.0, 1.2), vec2(3.0, 1.4));
  float roof = max(abs(spot.x) * 0.62 + spot.y - 5.0, 2.4 - spot.y);
  roof = max(roof, abs(spot.x) - 3.7);
  float chimney = boxDistance(spot - vec2(1.6, 4.6), vec2(0.35, 1.0));
  float window = boxDistance(vec2(abs(spot.x + 0.7) - 0.42, abs(spot.y - 1.55) - 0.36), vec2(0.34, 0.3));
  float board = 0.7 + 0.3 * step(0.25, fract(spot.y * 2.4));
  vec3 color = vec3(0.05, 0.028, 0.018) * board * (auroraSky * 3.0 + AURORA_LAMP * 0.4 * exp(-length(spot - vec2(-0.7, 1.0))));
  float snow = smoothstep(-0.55 - blur, -0.5, roof) * step(roof, blur) + step(chimney, 0.0) * step(5.3, spot.y);
  color = mix(color, vec3(0.8) * auroraSky, saturate(snow));
  color = mix(color, AURORA_LAMP * (7.0 + 1.5 * noise(age * 6.0)), smoothstep(blur, -blur, window));

  return vec4(color, smoothstep(blur, -blur, min(min(wall, roof), chimney)));
}

vec4 auroraForest(Ray ray, float age) {
  vec4 total = vec4(0.0);
  vec2 offset = ray.origin.xz - AURORA_LAKE;
  vec2 heading = ray.direction.xz;
  float speed = dot(heading, heading);
  float middle = dot(offset, heading) / speed;

  for (int ring = 0; ring < 3 - auroraLevel() && total.a < 0.98; ring += 1) {
    float radius = AURORA_SHORE + 24.0 * float(ring);
    float reach = sqrt(max(middle * middle - (dot(offset, offset) - radius * radius) / speed, 0.0)) - middle;
    vec3 point = ray.origin + ray.direction * reach;

    if (point.y > 26.0) {
      break;
    }

    float blur = 0.7 * footprint(reach);
    vec2 place = point.xz - AURORA_LAKE;
    float along = atan(place.x, -place.y) * radius;
    float seed = 7.0 * float(ring);
    float ground = 0.5 + 1.6 * float(ring) + 2.6 * noise(along * 0.035 + seed) + 0.25 * noise(along * 0.8 + seed);
    float beside = along - AURORA_CABIN;
    float clearing = ring == 0 ? smoothstep(6.0, 9.0, abs(beside)) : 1.0;
    vec3 snowy = auroraSky * (0.45 + 0.35 * noise(vec2(along * 0.6, point.y * 2.0)));
    vec4 layer = vec4(snowy, smoothstep(blur, -blur, point.y - ground));

    for (int row = 0; row < 2 && point.y > ground && point.y < ground + 15.0; row += 1) {
      float slot = (along + 2.9 * float(row)) / 5.8;
      vec2 random = hash2(vec2(floor(slot), seed + 3.0 * float(row)));
      float size = (4.0 + 11.0 * random.x * random.x) * clearing;
      float level = (point.y - ground + 0.6) / size;

      if (level > 1.0 || size < 3.0 || random.y > 0.25 + noise(along * 0.02 + seed)) {
        continue;
      }

      float side = (fract(slot) - 0.5) * 5.8 + 1.2 * (random.y - 0.3);
      float tier = fract(level * (5.0 + floor(4.0 * random.x)) + 0.15 * sin(9.0 * side));
      float border = size * 0.19 * (1.03 - level) * (0.5 + 0.55 * (1.0 - tier));
      float cover = smoothstep(blur, -blur, abs(side) - border);
      float white = smoothstep(0.35, 0.8, noise(vec2(side * 2.2 + 9.0 * random.x, point.y * 2.6)) + 0.35 * tier);
      vec3 color = mix(vec3(0.012, 0.02, 0.016), vec3(0.6, 0.65, 0.7), 0.75 * white) * auroraSky * (0.6 + 0.4 * step(0.0, side));
      layer = mix(layer, vec4(color, 1.0), cover * (1.0 - layer.a));
    }

    if (ring == 0) {
      vec2 local = vec2(beside, point.y - ground + 0.3);

      if (abs(beside) < 5.0) {
        vec4 hut = auroraHut(local, blur, age);
        layer = mix(layer, vec4(hut.rgb, 1.0), hut.a);
      }

      float glow = length(local - vec2(-0.7, 1.4));
      layer.rgb += AURORA_LAMP * 0.6 * exp(-0.35 * glow) * layer.a;
      total.rgb += (1.0 - total.a) * AURORA_LAMP * (0.09 / (1.0 + glow * glow) + 0.02 * exp(-0.12 * glow));
    }

    float mist = exp(-max(point.y, 0.0) / (3.0 + 2.0 * float(ring))) * (0.25 + 0.5 * noise(vec2(along * 0.05 - 0.4 * age, seed)));
    layer.rgb = mix(layer.rgb, auroraSky * 0.55, 0.5 * mist);
    total += (1.0 - total.a) * vec4(layer.rgb * layer.a, layer.a);
    total += (1.0 - total.a) * vec4(auroraSky * 0.5, 1.0) * mist * 0.6;
  }

  return total;
}

vec3 auroraHeaven(Ray ray, float age) {
  vec4 front = vec4(0.0);

  if (ray.direction.y < 0.2) {
    front = auroraForest(ray, age);
  }

  if (front.a < 0.98 && ray.direction.y < 0.36) {
    vec4 massif = auroraMassif(ray);
    front += (1.0 - front.a) * massif;
  }

  if (front.a < 0.98) {
    vec3 sky = auroraCurtains(ray.direction, age);

    if (auroraLevel() < 2) {
      sky += auroraStars(ray.direction, age);
    }

    sky += auroraSky * 0.35 * exp(-7.0 * max(ray.direction.y, 0.0));
    front.rgb += (1.0 - front.a) * sky;
  }

  return front.rgb;
}

vec3 auroraSparkle(Ray ray, float reach, float age) {
  vec3 total = vec3(0.0);

  for (int shell = 0; shell < 4; shell += 1) {
    float away = 1.1 * exp2(1.25 * float(shell));

    if (away > reach) {
      break;
    }

    float size = 0.22 * away;
    vec3 drift = vec3(0.5, -0.12, 0.2) * age;
    vec3 point = (ray.origin + ray.direction * away - drift) / size;
    vec3 cell = floor(point);
    vec3 seed = hash3(cell + 19.0 * float(shell));
    vec3 offset = cell + 0.3 + 0.4 * seed - point;
    offset -= dot(offset, ray.direction) * ray.direction;
    float gap = length(offset) * size;
    float flash = pow(0.5 + 0.5 * sin(age * (3.0 + 5.0 * seed.x) + 50.0 * seed.y), 12.0);
    float grain = max(0.0012, 0.7 * footprint(away));
    total += auroraHue(seed.z) * flash * square(0.0012 / grain) * exp(-square(gap / grain)) * step(0.45, seed.x);
  }

  return total * 2.5 * auroraPower;
}

vec3 auroraBurst(Ray ray, float reach, float age) {
  float since = age - 4.0;
  vec3 total = vec3(0.0);

  if (since < 0.0 || since > 1.8) {
    return total;
  }

  vec3 center = auroraCenter - vec3(0.0, 1.1 * since * since, 0.0);

  for (int shell = 0; shell < 4; shell += 1) {
    float radius = (1.6 + 1.1 * float(shell)) * (1.0 - exp(-3.2 * since));
    vec2 span = sphereSpan(ray, center, radius);
    float place = shell % 2 == 0 ? span.x : span.y;

    if (span.y < 0.0 || place < 0.0 || place > reach) {
      continue;
    }

    vec3 heading = (ray.origin + ray.direction * place - center) / radius * 7.0;
    vec3 cell = floor(heading);
    vec3 seed = hash3(cell + 7.0 * float(shell));
    float gap = length(cell + 0.3 + 0.4 * seed - heading) / 7.0 * radius;
    float grain = max(0.012 * (1.0 - 0.5 * since), 0.8 * footprint(place));
    float flash = 0.55 + 0.45 * sin(age * 20.0 + 60.0 * seed.y);
    total += auroraHue(seed.x) * exp(-square(gap / grain)) * flash * step(0.4, seed.z);
  }

  return total * 9.0 * exp(-2.2 * since);
}

vec4 auroraSnow(vec2 spot, float wide, float age) {
  vec2 wind = vec2(0.83 * spot.x + 0.55 * spot.y, 0.83 * spot.y - 0.55 * spot.x);
  float bank = fbm(vec2(wind.x * 0.16, wind.y * 0.75), 3);
  float ripple = noise(vec2(wind.x * 1.7 + 3.0 * bank, wind.y * 9.0));
  float still = smoothstep(0.58, 0.84, bank + 0.16 * (ripple - 0.5)) * (0.3 + 0.7 * ripple);
  float snake = noise(vec2(wind.x * 0.22 - 1.3 * age, wind.y * 1.1 + 0.5 * sin(wind.x * 0.5 - 2.0 * age)));
  float thread = noise(vec2(wind.x * 0.9 - 5.0 * age, wind.y * 7.0 + 0.8 * sin(wind.x * 0.9 - 3.0 * age)));
  float flying = smoothstep(0.55, 0.95, snake) * smoothstep(0.35, 0.9, thread) * 0.4;
  vec2 cell = floor(spot * 140.0);
  float glint = step(0.98, hash1(cell)) * still * smoothstep(0.012, 0.004, wide);

  return vec4(saturate(still + flying), still, ripple, glint);
}

vec2 auroraJag(vec2 position) {
  vec2 cell = floor(position);
  vec4 ends = hash4(vec4(cell, cell + 1.0) + vec4(0.0, 71.0, 0.0, 71.0));

  return mix(ends.xy, ends.zw, position - cell);
}

vec4 auroraCracks(vec2 spot, vec2 local, float depth, float away, bool broken) {
  vec2 rough = auroraJag(vec2(dot(spot, vec2(3.1, 2.3)), dot(spot, vec2(-2.6, 3.7))));
  float jag = 0.024 * (rough.x + rough.y) + 0.03 * auroraWave(0.3 * spot.x + 0.4 * spot.y);
  vec4 value = vec4(
    dot(spot, vec2(0.28, 0.1)) + 0.3 * auroraWave(0.067 * spot.y + 0.04 * spot.x) + 0.09 * depth + jag,
    dot(spot, vec2(-0.07, 0.24)) + 0.25 * auroraWave(0.08 * spot.x + 0.32 - 0.05 * spot.y) - 0.07 * depth + jag,
    dot(spot, vec2(0.25, -0.27)) + 0.22 * auroraWave(0.11 * spot.x + 0.03 * spot.y) + 0.12 * depth + jag,
    0.0
  );

  if (broken) {
    vec2 bend = auroraJag(vec2(away * 4.0, away * 15.0 + 9.0));
    value.w = atan(local.y, local.x) * 13.0 / TAU + 0.35 * auroraWave(0.175 * away) + 0.24 * bend.x + 0.06 * bend.y;
  }

  return value;
}

vec4 auroraIce(Ray ray, float reach, float age) {
  vec3 point = ray.origin + ray.direction * reach;
  float blur = footprint(reach);
  float wide = blur / sqrt(max(-ray.direction.y, 0.02));
  vec3 inner = refract(ray.direction, vec3(0.0, 1.0, 0.0), 1.0 / 1.31);
  vec2 drift = inner.xz / -inner.y;
  float stretch = 1.0 / -inner.y;
  bool second = distance(point.xz, auroraImpacts.zw) < distance(point.xz, auroraImpacts.xy);
  vec2 impact = second ? auroraImpacts.zw : auroraImpacts.xy;
  float since = max(age - (second ? 2.0 : 1.0), 0.0);
  float front = 0.01 + 4.6 * (1.0 - exp(-5.0 * since));
  bool broken = since > 0.0 && distance(point.xz, impact) < front + 3.0;
  float shock = exp(-square((distance(point.xz, auroraCenter.xz) - 16.0 * (age - 4.0)) / 1.6)) * step(4.0, age);
  vec4 salt = vec4(3.0, 41.0, 83.0, second ? 136.0 : 127.0);
  vec4 rare = vec4(0.45, 0.45, 0.5, 0.2);
  float ring = TAU * distance(point.xz, impact) / 13.0;
  vec4 before = auroraCracks(point.xz, point.xz - impact, 0.0, distance(point.xz, impact), broken);
  vec4 level = floor(before + 0.5);
  vec2 plate = hash2(floor(before.xy) + 17.0 * floor(before.z)) - 0.5;
  vec4 line = step(rare, hash4(level + salt)) * exp(-abs(before - level) * vec4(3.2, 3.8, 2.7, ring) / (0.006 + 0.7 * wide));
  line.w *= broken ? smoothstep(front, front * 0.7, distance(point.xz, impact)) : 0.0;
  float seam = (maxComponent(line.xyz) + line.w) * 0.012 / (0.012 + 0.7 * wide) * (0.4 + 0.9 * noise(point.xz * 6.0));
  float crowd = smoothstep(0.52, 0.72, noise(point.xz * 0.45 + 40.0));
  vec3 total = vec3(0.0);
  float clear = 1.0;
  float fade = smoothstep(28.0, 8.0, reach);
  int budget = AURORA_ICE_STEPS - 2 * auroraLevel();
  float height = 0.0;

  for (int index = 1; index <= budget && fade > 0.0 && clear > 0.06; index += 1) {
    float part = float(index) / float(budget);
    float depth = 3.0 * part * part;
    vec2 spot = point.xz + drift * depth;
    float away = distance(spot, impact);
    vec4 value = auroraCracks(spot, spot - impact, depth, away, broken);
    float deep = 0.5 * (depth + height);
    vec3 absorb = exp(-stretch * deep * vec3(0.75, 0.2, 0.24));
    vec3 lamp = auroraCenter - vec3(spot.x, -depth, spot.y);
    vec3 orange = vec3(clamp(spot.x, -1.2, 1.2), 0.0, -64.0) - vec3(spot.x, -depth, spot.y);
    float ember = dot(orange, orange);
    vec3 light = auroraSky * vec3(2.2, 1.7, 2.4) + auroraCoreLight * vec3(0.16, 0.36, 0.55) / (dot(lamp, lamp) + 0.2);
    light += AURORA_EMBER * 5.0 / (ember + 4.0) * exp(-0.13 * ember);
    vec4 change = value - before;
    change.w -= floor(change.w / 13.0 + 0.5) * 13.0;
    vec4 middle = value - 0.5 * change;
    vec4 span = max(0.5 * abs(change), 0.001);
    vec4 width = vec4(0.003, 0.003, 0.004, 13.0 * 0.007 / (TAU * away + 0.1)) + 0.25 * wide;
    vec4 firm = 1.0 / (0.25 + width * width);
    vec4 passed = (auroraSteps(middle + span, firm) - auroraSteps(middle - span, firm)) / (2.0 * span);
    level = floor(middle + 0.5);
    vec4 seed = hash4(level + salt);
    vec2 ragged = auroraJag(vec2(dot(point.xz, vec2(0.9, 1.3)) + 9.0 * level.x, dot(point.xz, vec2(1.4, -0.8)) + 5.0 * level.y));
    vec4 crossing = mix(vec4(height), vec4(depth), clamp((level - middle) / (sign(change + 0.00001) * span * 2.0) + 0.5, 0.0, 1.0));
    vec4 bottom = step(rare, seed) * (vec4(0.3) + vec4(2.4, 2.4, 2.4, 0.5) * fract(seed * 7.0));
    bottom *= vec4(ragged, ragged.x + 0.2, 0.5 + 0.4 * ragged.y);
    vec4 open = max(1.0 - crossing / (bottom + 0.001), 0.0);
    vec4 dense = passed * open * open * (depth - height) * stretch;
    dense *= vec4(0.8, 0.8, 0.65, broken ? 1.1 * TAU * away / 13.0 * smoothstep(front, front * 0.6, away) : 0.0);

    float amount = dot(dense, vec4(1.0));

    if (amount > 0.01) {
      float place = dot(crossing, dense) / amount;
      vec2 where = point.xz + drift * place;
      float feather = noise(vec2(dot(where, vec2(9.0, 6.6)) + 5.0 * place, place * 5.0 + 4.0 * ragged.x));
      feather = 0.06 + 1.1 * feather * feather * feather + 0.9 * exp(-14.0 * place);
      float sheet = 1.0 - exp(-amount * feather);
      float runner = exp(-square((fract(distance(where, impact) * 0.35 - 1.6 * since) - 0.5) / 0.14));
      vec3 burning = dense.w * mix(AURORA_TEAL, AURORA_GREEN, 0.5 * runner) * (0.35 + feather);
      burning *= 5.0 * exp(-1.6 * since) + 0.5 * runner * exp(-0.4 * since);
      total += clear * absorb * (sheet * (light * vec3(0.75, 0.9, 0.95) + shock * AURORA_TEAL * 1.8) + burning) * fade;
      clear *= 1.0 - 0.85 * sheet * fade;
    }

    vec2 grid = spot / 0.46;
    vec2 cell = floor(grid);
    vec4 random = hash4(vec4(cell.x + 157.0 * cell.y) + vec4(0.0, 211.0, 431.0, 613.0 + 17.0 * float(index)));

    if (crowd > 0.02 && random.x < 0.75 && index % 2 == 1) {
      float size = 0.02 + 0.16 * random.w * random.w * crowd;
      vec2 disc = (grid - cell - 0.5 - 0.3 * (random.yz - 0.5)) * 0.46;
      float rim = length(disc) + 0.012 * sin(17.0 * spot.x + 9.0 * random.y) * sin(19.0 * spot.y + 9.0 * random.z) - size;
      float cover = smoothstep(wide + 0.002, -wide - 0.002, rim) * fade * saturate(4.0 * crowd);
      float shade = 0.75 + 0.2 * smoothstep(-0.012, 0.0, rim) + 0.35 * clamp((disc.x - disc.y) / size, -1.0, 1.0);
      shade *= 0.6 + 0.7 * noise(spot * 60.0 + 9.0 * random.y);
      total += clear * cover * absorb * light * shade * 1.2;
      clear *= 1.0 - 0.9 * cover;
    }

    if (wide < 0.03 && index % 2 == 0) {
      vec2 small = spot / 0.19 + float(index) * 7.3;
      vec2 seeds = hash2(floor(small));
      float bead = length(fract(small) - 0.5 - 0.5 * (seeds - 0.5)) * 0.19 - 0.022 * seeds.x;
      float dots = smoothstep(wide + 0.002, -wide - 0.002, bead) * step(seeds.y, 0.12 + 0.4 * crowd) * fade;
      total += clear * dots * absorb * light * 0.6;
      clear *= 1.0 - 0.6 * dots;
    }

    before = value;
    height = depth;
  }

  vec4 snow = auroraSnow(point.xz, wide, age);
  float trail = 0.0;

  if (point.z < auroraImpacts.y + 0.3 && age > 1.0) {
    float side = abs(point.x - auroraLane(point.z));
    float end = max(auroraCenter.z, auroraImpacts.w);
    trail = smoothstep(0.24, 0.12, side + 0.05 * noise(point.xz * 5.0)) * smoothstep(end - 0.05, end + 0.15, point.z);
    float rim = exp(-square((side - 0.2) / 0.03)) * smoothstep(end, end + 0.2, point.z);
    float hot = exp(-1.6 * max(age - 1.0 - (auroraImpacts.y - point.z) / 8.5, 0.0));
    total += auroraSky * rim * 1.6 * noise(point.xz * 23.0) + BALL_LIGHT * (trail * 0.25 + rim * 0.8) * hot * noise(point.xz * 11.0);
    snow.xy *= 1.0 - trail;
  }

  vec3 normal = vec3(0.0, 1.0, 0.0);
  vec2 swell = 0.0016 * vec2(sin(1.1 * point.x + 0.6 * point.z), cos(0.8 * point.z - 0.5 * point.x));
  vec2 rough = vec2(noise(point.xz * 3.1), noise(point.xz * 3.1 + 40.0)) - 0.5;
  normal.xz = swell + 0.007 * plate + rough * (0.004 + 0.03 * trail) * smoothstep(0.3, 0.02, wide);
  normal = normalize(normal);
  vec3 up = vec3(0.0, 1.0, 0.0);
  vec3 shine =
    ballShine(point, up, auroraCenter) * vec3(0.6, 0.9, 1.25) +
    doorShine(point, up, auroraDoor(), AURORA_EMBER) +
    auroraSky * vec3(1.6, 1.2, 1.7);
  vec3 frost = shine * vec3(0.78, 0.85, 0.92) * (0.6 + 0.5 * snow.z) + snow.w * shine * 7.0;
  float white = saturate(snow.x * smoothstep(0.4, 5.0, reach) + 0.8 * seam);
  total = mix(total, frost, white);

  vec2 cell = vec2(dot(point.xz, vec2(0.6, 0.8)) * 7.0, dot(point.xz, vec2(-0.8, 0.6)) * 0.5);
  float row = floor(cell.x);
  float scratch = abs(cell.x - row - 0.5 - 0.3 * sin(cell.y + 9.0 * hash1(row))) / 7.0;
  float mark = exp(-scratch / (0.0008 + wide)) * 0.0016 / (0.0008 + wide) * smoothstep(0.55, 0.8, noise(vec2(cell.y * 1.7, row * 3.1)));
  total += mark * shine * 1.3 * (1.0 - white);

  vec3 door = vec3(clamp(point.x, -1.2, 1.2), 1.6, -64.0) - point;
  vec2 across = vec2(dot(normalize(door.xz), vec2(-ray.direction.z, ray.direction.x)), door.y / length(door) + ray.direction.y);
  float streak = exp(-square(across.x / 0.09) - square(across.y / 0.3)) / (1.0 + 0.004 * dot(door, door));
  total += AURORA_EMBER * streak * (0.05 + 0.35 * white) * smoothstep(-64.0, -62.5, point.z);

  if (point.z > -64.0 && point.z < -56.0) {
    total += doorGlow(vec2(point.x, -auroraDoor().center.y), AURORA_EMBER, age) * exp(-(point.z + 64.0) / 1.4);
  }

  float cosine = -dot(ray.direction, normal);
  float mirror = mix(0.1, 0.96, square(1.0 - saturate(cosine))) * (1.0 - 0.85 * snow.y) * (1.0 - 0.5 * saturate(snow.x + 0.5 * seam));
  sceneMirror = reflect(ray.direction, normal);
  sceneMirror.y = max(sceneMirror.y, 0.001);

  return vec4(total * (1.0 - mirror), mirror);
}

vec3 auroraAura(Ray ray, float reach, float age) {
  vec3 offset = auroraCenter - ray.origin;
  float near = dot(offset, ray.direction);
  vec3 total = vec3(0.0);

  if (age < 2.0 || age > 7.0 || near < 0.0 || near > reach + 1.0) {
    return total;
  }

  float since = max(age - 4.0, 0.0);
  float away = length(offset - near * ray.direction);
  float flash = step(4.0, age) * exp(-5.0 * since);
  total += AURORA_FROST * auroraNeedles * (0.12 * exp(-2.6 * away) + 0.5 * exp(-9.0 * away));
  total += vec3(0.7, 0.95, 1.0) * 2.2 * flash * exp(-3.0 * away);

  if (age < 4.0 || away > 2.0) {
    return total;
  }

  vec3 normal = auroraTurn * vec3(0.0, 0.0, 1.0);
  float facing = dot(ray.direction, normal);
  vec3 local = (ray.direction * dot(offset, normal) / (abs(facing) < 0.05 ? 0.05 : facing) - offset) * auroraTurn;
  float turn = 12.0 * atan(local.y, local.x) / TAU;
  vec3 glow = vec3(0.0);

  for (float beside = -1.0; beside < 1.5; beside += 1.0) {
    float sector = floor(turn + 0.5) + beside;
    bool second = mod(sector + 14.0, 2.0) > 0.5;
    float angle = (turn - sector) * TAU / 12.0;
    vec2 arm = length(local.xy) * vec2(cos(angle), abs(sin(angle)));
    float open = second ? auroraOpen.y : auroraOpen.x;
    float gap = length(vec2(max(abs(arm.x - (second ? 0.72 : 0.86) * open) - (second ? 0.2 : 0.36), 0.0), arm.y));
    glow += auroraHue(sector / 12.0 + 0.04) * saturate(open) * (0.5 * exp(-gap / 0.05) + 0.16 * exp(-gap / 0.2));
  }

  return total + (0.4 + auroraStorm) * glow;
}

vec4 auroraTrace(Ray ray, float limit, float age) {
  float ground = ray.direction.y < 0.0 ? max(ray.origin.y, 0.0) / max(-ray.direction.y, 0.00001) : FAR;
  bool lake = ground < limit && distance(ray.origin.xz + ray.direction.xz * ground, AURORA_LAKE) < AURORA_SHORE;
  float reach = lake ? ground : limit;
  vec3 light = auroraBurst(ray, reach, age);

  if (auroraLevel() == 0) {
    light += auroraSparkle(ray, reach, age);
  }

  if (auroraLevel() < 2) {
    light += auroraAura(ray, reach, age);
  }

  float rise = abs(ray.direction.y) < 0.0001 ? 0.0001 : ray.direction.y;
  float low = 1.4;
  float mist = 0.006 * low / rise * (exp(-max(ray.origin.y, 0.0) / low) - exp(-max(ray.origin.y + rise * min(reach, 200.0), 0.0) / low));
  float clear = exp(-max(mist, 0.0));
  vec3 lantern = auroraDoor().center - ray.origin;
  float near = clamp(dot(lantern, ray.direction), 0.0, reach);
  float gap = length(lantern - ray.direction * near);
  light += (1.0 - clear) * auroraSky * 0.6 + AURORA_EMBER * 0.06 * exp(-0.4 * gap) * (1.0 - exp(-0.1 * reach));

  if (lake) {
    sceneReach = ground;
    vec4 ice = auroraIce(ray, ground, age);

    return vec4(light + clear * ice.rgb, clear * ice.a);
  }

  if (limit < FAR) {
    vec3 offset = ray.origin + ray.direction * limit - auroraCenter;
    float size = length(offset);
    auroraTouched = max(auroraTouched, step(size, auroraReach + 0.05));

    if (auroraFrost > 0.0 && size < auroraCore + 0.14) {
      float frozen = saturate(auroraNeedles);
      float facing = saturate(-dot(offset, ray.direction) / size);
      float cover = auroraFern(offset / size, auroraFrost) * min(2.0 * auroraFrost, 1.0) * 0.85;
      cover = mix(cover, 0.3 + 0.7 * cover, frozen) * smoothstep(0.14, 0.02, size - auroraCore);
      vec3 shine = AURORA_FROST * AURORA_FROST * (0.12 + 3.2 * facing * facing * facing) * (0.35 + cover);
      light += cover * (auroraSky * (3.0 + 2.0 * offset.y / size) + mix(auroraCoreLight * 0.16, shine, frozen));
      clear *= 1.0 - cover;
    } else if (auroraNeedles > 0.0 && size < auroraReach + 0.05) {
      light += auroraRunner(size / 1.25, age) * 0.06;
    } else if (age > 4.0 && age < 7.0 && size > auroraCore + 0.05 && size < auroraReach + 0.05) {
      vec3 local = offset * auroraTurn;
      float turn = atan(local.y, local.x) / TAU;
      float beside = size * abs(sin((fract(12.0 * turn + 0.5) - 0.5) * TAU / 12.0));
      light += auroraHue(turn + 0.04) * (0.05 + (0.9 + auroraStorm) * exp(-square(beside / 0.016)));
    }

    return vec4(light, clear);
  }

  return vec4(light + clear * auroraHeaven(ray, age), 0.0);
}
