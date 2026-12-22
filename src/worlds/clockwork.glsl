#define clockworkOpen stateA
#define clockworkGaps stateB.xyz
#define clockworkTrain stateB.w
#define clockworkCutCosine stateC.xyz
#define clockworkSwing stateC.w
#define clockworkCutSine stateD.xyz
#define clockworkCore stateD.w
#define clockworkFrame mat3(stateE.xyz, stateF.xyz, stateG.xyz)
#define clockworkSize stateE.w
#define clockworkRingCosine stateH
#define clockworkRingSine stateI
#define clockworkCenter stateJ.xyz
#define clockworkStrength stateJ.w

// only rays that come through the previous door start in front of this depth, those beside the exit door start on its plane
const float CLOCKWORK_ENTRANCE = -0.05;
const int CLOCKWORK_COUNT = 35;
// gears come first in the tables, then the special parts
const int CLOCKWORK_GEARS = 25;
const int CLOCKWORK_GIANT = 14;
const int CLOCKWORK_LEVER = 27;
const int CLOCKWORK_SWINGER = 33;
// centre and pitch radius
const vec4 CLOCKWORK_PLACES[CLOCKWORK_COUNT] = vec4[](
  vec4(44.5, -10.0, -4.2, 12.6), vec4(20.274, 1.264, -4.2, 9.0), vec4(13.514, 13.979, -4.2, 5.4), vec4(12.0, -5.2, -7.6, 6.0),
  vec4(20.274, 1.264, -7.6, 4.5), vec4(31.134, -4.51, -7.6, 7.8), vec4(44.726, 5.365, -7.6, 9.0), vec4(-10.2, -2.0, -14.3, 4.5),
  vec4(13.305, 3.891, -14.3, 2.1), vec4(12.354, 11.633, -14.3, 5.7), vec4(16.544, -2.202, -14.3, 4.8), vec4(-10.2, -2.0, -17.0, 9.6),
  vec4(1.037, 3.003, -17.0, 2.7), vec4(13.305, 3.891, -17.0, 9.6), vec4(36.0, -5.6, -17.0, 15.0), vec4(49.298, 11.421, -17.0, 6.6),
  vec4(15.0, 2.5, -27.0, 10.8), vec4(27.212, -5.131, -27.0, 3.6), vec4(53.0, 3.5, -33.0, 12.6), vec4(37.145, 9.906, -33.0, 4.5),
  vec4(36.0, -17.5, -38.0, 12.0), vec4(21.431, -9.754, -38.0, 4.5), vec4(17.5, 9.0, -46.0, 8.4), vec4(56.0, -8.0, -50.0, 9.6),
  vec4(61.377, 8.548, -50.0, 7.8), vec4(27.0, 2.0, -1.2, 27.0), vec4(12.6, 7.4, -8.2, 2.7), vec4(17.015, 9.012, -8.2, 4.6),
  vec4(25.0, 8.2, -10.6, 0.42), vec4(8.2, -2.2, -11.0, 0.34), vec4(36.0, -5.6, -21.0, 0.8), vec4(33.0, 6.0, -61.0, 24.0),
  vec4(33.0, 6.0, -64.0, 10.5), vec4(33.0, 6.0, -67.0, 21.0), vec4(33.0, 6.0, -75.0, 64.0)
);
// teeth, spokes with their offset as fraction, style, half thickness
const vec4 CLOCKWORK_FORMS[CLOCKWORK_COUNT] = vec4[](
  vec4(84.0, 6.2, 2.0, 0.45), vec4(60.0, 6.1, 0.0, 0.4), vec4(36.0, 5.0, 3.0, 0.36), vec4(40.0, 5.2, 1.0, 0.34), vec4(30.0, 4.4, 2.0, 0.34),
  vec4(52.0, 6.3, 0.0, 0.4), vec4(60.0, 5.3, 1.0, 0.4), vec4(30.0, 5.5, 3.0, 0.34), vec4(14.0, 0.0, 3.0, 0.5), vec4(38.0, 4.2, 1.0, 0.3),
  vec4(32.0, 5.4, 0.0, 0.3), vec4(64.0, 6.2, 1.0, 0.42), vec4(18.0, 4.5, 0.0, 0.5), vec4(64.0, 5.3, 2.0, 0.42), vec4(100.0, 5.0, 0.0, 0.62),
  vec4(44.0, 5.1, 1.0, 0.42), vec4(72.0, 5.2, 1.0, 0.55), vec4(24.0, 4.1, 0.0, 0.5), vec4(84.0, 6.6, 2.0, 0.6), vec4(30.0, 5.0, 3.0, 0.5),
  vec4(80.0, 6.3, 1.0, 0.6), vec4(30.0, 5.2, 0.0, 0.5), vec4(56.0, 5.2, 0.0, 0.6), vec4(64.0, 5.5, 3.0, 0.6), vec4(52.0, 5.1, 1.0, 0.5),
  vec4(0.0, 0.0, 7.0, 0.4), vec4(15.0, 5.0, 4.0, 0.16), vec4(0.0, 0.0, 5.0, 0.2), vec4(0.0, 0.0, 6.0, 6.5), vec4(0.0, 0.0, 6.0, 6.0),
  vec4(0.0, 0.0, 6.0, 8.0), vec4(0.0, 0.0, 8.0, 0.7), vec4(0.0, 0.0, 10.0, 0.45), vec4(0.0, 3.0, 11.0, 0.9), vec4(0.0, 0.0, 9.0, 0.8)
);
// angle at rest, turn per tick, part of the balance swing, metal
const vec4 CLOCKWORK_DRIVES[CLOCKWORK_COUNT] = vec4[](
  vec4(0.5, 0.172, 0.0, 1.0), vec4(3.766, -0.482, 0.0, 0.0), vec4(5.237, 0.803, 0.0, 2.0), vec4(0.3, 0.361, 0.0, 0.0),
  vec4(3.766, -0.482, 0.0, 1.0), vec4(2.676, 0.278, 0.0, 2.0), vec4(3.724, -0.241, 0.0, 0.0), vec4(0.1, 0.226, 0.0, 1.0),
  vec4(3.19, 0.226, 0.0, 2.0), vec4(4.862, -0.083, 0.0, 0.0), vec4(2.056, -0.099, 0.0, 0.0), vec4(0.1, 0.226, 0.0, 0.0),
  vec4(3.473, -0.803, 0.0, 2.0), vec4(3.19, 0.226, 0.0, 1.0), vec4(2.744, -0.145, 0.0, 0.0), vec4(4.089, 0.328, 0.0, 2.0),
  vec4(0.2, 0.201, 0.0, 0.0), vec4(2.533, -0.602, 0.0, 2.0), vec4(0.9, 0.172, 0.0, 1.0), vec4(5.969, -0.482, 0.0, 0.0),
  vec4(0.4, 0.181, 0.0, 2.0), vec4(5.833, -0.482, 0.0, 0.0), vec4(0.9, 0.258, 0.0, 0.0), vec4(0.7, 0.226, 0.0, 0.0),
  vec4(4.419, -0.278, 0.0, 1.0), vec4(0.0, 0.0, 0.0, 4.0), vec4(0.2, 0.209, 0.0, 2.0), vec4(0.35, 0.0, 0.11, 2.0), vec4(0.0, 1.3, 0.0, 2.0),
  vec4(0.0, -1.3, 0.0, 2.0), vec4(0.0, -0.145, 0.0, 2.0), vec4(0.0, 0.0, 0.0, 4.0), vec4(0.0, 0.0, 1.0, 3.0), vec4(0.0, 0.0, 1.0, 0.0),
  vec4(0.0, 0.0, 0.0, 4.0)
);
const vec3 CLOCKWORK_LAMP = vec3(18.0, 26.0, -105.0);
const vec3 CLOCKWORK_EXIT = vec3(33.0, 1.8, -54.0);
const float CLOCKWORK_PITCH = 0.9424778;
const float CLOCKWORK_HAZE = 0.011;
const int CLOCKWORK_ESCAPE = 4;
const int CLOCKWORK_FORK = 5;
const int CLOCKWORK_ARBOR = 6;
const int CLOCKWORK_PLATE = 7;
const int CLOCKWORK_COCK = 8;
const int CLOCKWORK_WALL = 9;
const int CLOCKWORK_HAIR = 10;
const int CLOCKWORK_BALANCE = 11;
// yellow gold, rose gold, rhodium, blued steel, black ruthenium
const vec3 CLOCKWORK_METALS[5] = vec3[](
  vec3(1.0, 0.69, 0.29), vec3(1.0, 0.54, 0.36), vec3(0.78, 0.8, 0.84), vec3(0.045, 0.13, 0.6), vec3(0.3, 0.285, 0.29)
);
// open radius of the four rings around the core
const vec4 CLOCKWORK_RADII = vec4(1.04, 0.82, 0.62, 0.45);
// height, cell size and first free distance from the hall axis of the distant wheel fields
const vec3 CLOCKWORK_FIELDS[6] = vec3[](
  vec3(36.0, 34.0, 0.0), vec3(13.0, 19.0, 0.0), vec3(-23.0, 17.0, 46.0), vec3(-41.0, 24.0, 42.0), vec3(-84.0, 30.0, 0.0),
  vec3(-118.0, 52.0, 0.0)
);

// centre and radius of the oil drops, the camera passes one every 0.6 seconds
const vec4 CLOCKWORK_DROPS[7] = vec4[](
  vec4(4.1, 3.1, -10.7, 0.05), vec4(9.8, 3.75, -10.9, 0.075), vec4(16.2, 2.6, -10.3, 0.06), vec4(23.6, 4.3, -12.1, 0.085),
  vec4(30.9, 4.5, -15.4, 0.06), vec4(31.0, 3.3, -21.0, 0.07), vec4(31.6, 5.0, -26.4, 0.08)
);

struct ClockworkHit {
  float reach;
  int index;
};

struct ClockworkCoat {
  vec3 tint;
  vec3 normal;
  // direction of the brushing
  vec3 groove;
  vec3 glow;
  float spread;
  float mirror;
};

struct ClockworkShine {
  vec3 glow;
  // light of the lamp and of the marble that arrive at the surface
  float lamp;
  float ball;
};

float clockworkTicks(float age) {
  float beat = 2.0 * age;
  float since = fract(beat);

  return floor(beat) + 1.0 - exp(-11.0 * since) * cos(15.0 * since) + 0.12 * (since - 1.0);
}

float clockworkSettle(float age, float start, float length) {
  float since = max(age - start, 0.0) / length;

  return since <= 0.0
    ? 0.0
    : 1.0 - exp(-5.5 * since) * cos(6.5 * since);
}

Camera clockworkCamera(float age) {
  vec4 eyes[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(0.9, 2.1, -7.9, 1.0), vec4(7.9, 3.0, -11.1, 2.0), vec4(19.4, 3.5, -10.8, 3.0), vec4(31.1, 3.8, -15.0, 4.0),
  vec4(30.9, 4.3, -26.4, 5.2), vec4(32.4, 2.5, -40.3, 6.4), vec4(33.0, 1.8, -54.0, 8.0)
  );
  vec4 targets[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, -10.0, 0.0), vec4(5.0, 2.2, -14.4, 1.0), vec4(17.0, 3.2, -13.2, 2.0), vec4(27.0, 3.4, -13.6, 3.0),
  vec4(33.4, 2.9, -22.0, 4.0), vec4(32.7, 1.6, -38.0, 5.2), vec4(33.0, 1.8, -52.0, 6.4), vec4(33.0, 1.8, -64.0, 8.0)
  );
  vec3 travel = vec3(0.0, 0.0, -DOOR_SPEED);
  vec3 origin = pathAt(eyes, travel, travel, age);
  float roll = 0.16 * window(age, 1.0, 1.9, 0.8) - 0.2 * window(age, 3.4, 4.0, 0.9);

  return lookAt(origin, pathAt(targets, travel, travel, age), vec3(sin(roll) * 0.4, cos(roll), sin(roll) * 0.9), FOCAL);
}

float clockworkPower(float age) {
  float puzzle = window(age, 1.5, 2.96, 0.02) * (4.0 + 24.0 * exp(-5.0 * fract(2.0 * age)));
  float open = smoothstep(2.95, 3.2, age) * smoothstep(6.9, 6.0, age) * 9.0;

  return 2.0 + puzzle + open + 22.0 * exp(-4.0 * abs(age - 3.04)) + 10.0 * exp(-7.0 * abs(age - 7.1));
}

Marble clockworkBall(float age) {
  clockworkTrain = clockworkTicks(age);
  clockworkSwing = 1.1 * sin(PI * age);
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 1.45, -3.2, 0.0), vec4(2.6, 1.8, -10.0, 1.0), vec4(10.4, 2.8, -11.7, 2.0), vec4(22.4, 3.3, -11.5, 3.0),
  vec4(32.4, 3.2, -18.2, 4.0), vec4(32.3, 2.6, -30.0, 5.2), vec4(33.0, 1.7, -44.4, 6.4), vec4(33.0, 1.45, -57.2, 8.0)
  );
  vec3 travel = vec3(0.0, 0.0, -DOOR_SPEED);
  vec3 center = pathAt(keys, travel, travel, age);

  vec3 since = age - vec3(2.5, 2.0, 1.5);
  vec3 swung = max(since, 0.0) / 0.42;
  vec3 slew = 0.5 * PI * (1.0 - exp(-5.5 * swung) * cos(6.5 * swung));
  clockworkCutCosine = cos(slew);
  clockworkCutSine = sin(slew);
  clockworkGaps = step(0.0, since) * (0.007 + 0.024 * exp(-4.0 * max(since, 0.0))) * smoothstep(3.02, 2.96, age);
  vec4 order = vec4(0.0, 1.0, 2.0, 3.0);
  vec4 grown = max(age - 2.98 - 0.07 * order, 0.0) / 0.55;
  grown = 1.0 - exp(-5.5 * grown) * cos(6.5 * grown);
  vec4 shut = smoothstep(0.0, 0.13, age - 6.75 + 0.25 * order);
  clockworkOpen = mix(mix(vec4(0.26), CLOCKWORK_RADII, grown), vec4(0.2), shut);
  float turn = max(age - 2.98, 0.0);
  vec4 angles = (0.45 * order + 0.9) * (turn + 0.35 * (clockworkTrain - 6.0) * step(2.98, age)) + order;
  clockworkRingCosine = cos(angles);
  clockworkRingSine = sin(angles);
  mat3 frame = rotation3(normalize(vec3(0.3, 1.0, 0.2)), 0.5 * turn);
  stateE.xyz = frame[0];
  stateF.xyz = frame[1];
  stateG.xyz = frame[2];
  float grow = smoothstep(6.0, 6.12, age) + smoothstep(6.25, 6.37, age) + smoothstep(6.5, 6.62, age) + smoothstep(6.75, 6.87, age);
  clockworkCore = age < 2.98 ? BALL_RADIUS : mix(BALL_RADIUS, 0.21, clockworkSettle(age, 2.98, 0.5)) + 0.035 * grow;
  bool opened = age > 2.98 && age < 6.88;
  clockworkSize = opened ? max(clockworkCore, clockworkOpen.x + 0.05) : BALL_RADIUS + (age > 1.45 && age < 2.99 ? 0.02 : 0.0);

  clockworkCenter = center;
  clockworkStrength = clockworkPower(age);

  return Marble(center, clockworkSize, 1.45);
}

float clockworkGold(vec3 point, float age) {
  if (age < 0.9 || age > 7.36 || age > 3.12 && age < 6.0) {
    return 0.0;
  }

  vec3 along = point / BALL_RADIUS;
  float front = dot(along, vec3(0.44, 0.8, 0.41)) + 0.1 * sin(9.0 * along.x + 4.0 * along.z) + 0.07 * sin(13.0 * along.y - 7.0 * along.z);
  float arrive = smoothstep(0.05, -0.05, front - mix(-1.4, 1.4, smoothstep(0.92, 1.42, age)));
  float leave = smoothstep(0.05, -0.05, front - mix(-1.4, 1.4, smoothstep(6.98, 7.34, age)));
  float open = smoothstep(2.98, 3.12, age) * smoothstep(6.1, 6.0, age);

  return arrive * (1.0 - leave) * (1.0 - open);
}

vec2 clockworkCut(vec3 point) {
  float solid = FAR;

  vec3 gaps = clockworkGaps;
  vec3 cosine = clockworkCutCosine;
  vec3 sine = clockworkCutSine;

  for (int stage = 0; stage < 3; stage += 1) {
    if (gaps.x > 0.0) {
      solid = min(solid, abs(abs(point.z) - 0.12) - gaps.x);
      float swing = abs(point.z) > 0.12 ? sine.x * sign(point.z) : 0.0;
      float hold = abs(point.z) > 0.12 ? cosine.x : 1.0;
      point.xy = vec2(hold * point.x - swing * point.y, swing * point.x + hold * point.y);
    }

    point = point.yzx;
    gaps = gaps.yzx;
    cosine = cosine.yzx;
    sine = sine.yzx;
  }

  vec3 spread = abs(point);
  float port = min(length(spread.xy), min(length(spread.yz), length(spread.zx)));

  return vec2(solid, port);
}

Part clockworkPuzzle(vec3 point, float age) {
  float reach = length(point);
  vec2 cut = clockworkCut(point);
  float opening = 0.105 * clockworkSettle(age, 2.0, 0.4) * smoothstep(3.0, 2.9, age);
  float shell = max(abs(reach - 0.333) - 0.017, -cut.x);
  shell = max(shell, opening - cut.y);
  shell = max(shell, (reach - BALL_RADIUS + opening - cut.y + 0.012) * 0.7071);
  vec3 turned = abs(rotation3(normalize(vec3(0.5, 0.3, 0.8)), 3.0 * age) * point);
  float inner = max(abs(reach - 0.262) - 0.012, 0.04 - min(turned.x, min(turned.y, turned.z)));
  float core = reach - 0.17;
  float flash = 1.0 + 3.0 * exp(-5.0 * fract(2.0 * age));

  if (core < min(shell, inner)) {
    return glassPart(core * 0.9, 0.17, BALL_LIGHT * (0.8 + 0.6 * flash));
  }

  Part metal = metalPart(min(shell, inner) * 0.8, shell < inner ? CLOCKWORK_METALS[0] : CLOCKWORK_METALS[1]);
  metal.light = BALL_LIGHT * flash * smoothstep(1.5, 1.55, age);

  return metal;
}

vec3 clockworkHinge(vec3 point, int ring, float cosine, float sine) {
  if (ring % 2 == 0) {
    return vec3(point.x, cosine * point.y + sine * point.z, cosine * point.z - sine * point.y);
  }

  return vec3(cosine * point.x + sine * point.y, cosine * point.y - sine * point.x, point.z);
}

Part clockworkShape(vec3 point, float age) {
  if (age > 1.48 && age < 2.98) {
    return clockworkPuzzle(point, age);
  }

  float reach = length(point);
  float gold = clockworkGold(point, age);
  Part core = glassPart(reach - clockworkCore, clockworkCore, BALL_LIGHT * (1.0 - 0.8 * gold));
  core.metal = gold;
  core.tint = mix(core.tint, CLOCKWORK_METALS[0], gold);

  if (age < 2.98 || age > 6.88) {
    return core;
  }

  if (reach > clockworkOpen.x + 0.14) {
    return Part(reach - clockworkOpen.x - 0.07, 0.1, 0.0, vec3(1.0), vec3(0.0));
  }

  core.light *= 1.6;
  Part band = metalPart(FAR, CLOCKWORK_METALS[0]);

  vec4 open = clockworkOpen;
  vec4 cosine = clockworkRingCosine;
  vec4 sine = clockworkRingSine;
  vec3 turned = point * clockworkFrame;

  for (int ring = 0; ring < 4; ring += 1) {
    float radius = open.x;
    open = vec4(open.yzw, clockworkCore);
    float inside = open.x;
    turned = clockworkHinge(turned, ring, cosine.x, sine.x);
    cosine = cosine.yzwx;
    sine = sine.yzwx;

    if (max(abs(turned.y) - 0.08, max(inside - reach, reach - radius) - 0.05) > band.gap) {
      continue;
    }

    vec2 section = vec2(length(turned.xz) - radius, turned.y);
    vec2 size = vec2(0.02, 0.045 + 0.028 * radius);
    float gap = boxDistance(section, size - 0.006) - 0.006;

    float pin = max(length(turned.xy) - 0.017, max(inside - abs(turned.z), abs(turned.z) - radius));
    gap = min(gap, pin);

    if (gap < band.gap) {
      band.gap = gap;
      band.tint = ring % 2 == 0 ? CLOCKWORK_METALS[0] : CLOCKWORK_METALS[1];

      if (gap < 0.003 && gap < pin) {
        float slot = atan(turned.z, turned.x) * 72.0 / TAU;
        float major = step(mod(floor(slot), 6.0), 0.5);
        float level = turned.y / size.y;
        float mark =
          smoothstep(0.12, 0.06, abs(fract(slot) - 0.5)) * smoothstep(0.02, -0.02, abs(level + 0.32 - 0.3 * major) - 0.2 - 0.3 * major);
        float border = smoothstep(0.05, 0.02, abs(abs(level) - 0.72));
        band.tint *= 1.0 - 0.9 * max(mark, border);
      }
    }
  }

  float entry = smoothstep(clockworkOpen.x + 0.12, clockworkOpen.x - 0.35, reach);
  band.light = BALL_LIGHT * 0.5 * entry;
  core.light *= reach > clockworkCore ? smoothstep(max(0.95 * clockworkOpen.w, clockworkCore + 0.05), clockworkCore, reach) : 1.0;

  if (core.gap < band.gap) {
    return core;
  }

  return band;
}

Door clockworkDoor() {
  return Door(CLOCKWORK_EXIT, mat3(1.0));
}

float clockworkGobo(vec3 heading, float age) {
  if (age < 1.48 || age > 6.88) {
    return 1.0 - clockworkGold(heading * BALL_RADIUS, age);
  }

  if (age < 2.98) {
    vec2 cut = clockworkCut(heading * 0.34);
    float opening = 0.1 * smoothstep(2.0, 2.2, age);

    return max(smoothstep(0.012, -0.006, cut.x), 0.5 * smoothstep(opening + 0.01, opening - 0.02, cut.y));
  }

  float clear = 1.0 - clockworkGold(heading * BALL_RADIUS, age);

  vec4 open = clockworkOpen;
  vec4 cosine = clockworkRingCosine;
  vec4 sine = clockworkRingSine;
  vec3 turned = heading * clockworkFrame;

  for (int ring = 0; ring < 4; ring += 1) {
    turned = clockworkHinge(turned, ring, cosine.x, sine.x);
    float width = open.x > clockworkCore ? 0.028 + 0.045 / open.x : -0.1;
    clear *= 1.0 - 0.92 * smoothstep(width + 0.02, width - 0.01, abs(turned.y));
    open = open.yzwx;
    cosine = cosine.yzwx;
    sine = sine.yzwx;
  }

  return clear;
}

float clockworkWindow(float reach, float turn, int style, float spokes, float inner, float hub) {
  float count = floor(spokes);

  if (count < 1.0) {
    return -FAR;
  }

  float along = ramp(hub, inner, reach);
  turn += style == 1 ? 0.62 * along * along : 0.0;
  float angle = (fract(turn * count / TAU + fract(spokes)) - 0.5) * TAU / count;
  float offset = abs(reach * sin(angle));

  if (style == 3) {
    float middle = 0.5 * (inner + hub);
    float radius = min(0.42 * (inner - hub), middle * sin(PI / count) - 0.12);

    return radius - length(vec2(reach * cos(angle) - middle, offset));
  }

  float width = inner * mix(0.075, 0.042, along);

  if (style == 2) {
    offset = abs(offset - 0.17 * inner * smoothstep(0.25, 1.0, along) - 0.02 * inner);
    width *= 0.72;
  }

  float arm = (offset - width) * (style == 1 ? 0.72 : 0.94);

  return smoothMin(min(inner - reach, reach - hub), arm, 0.07 * inner);
}

float clockworkEscape(float reach, float turn) {
  float angle = (fract(turn * 15.0 / TAU) - 0.5) * TAU / 15.0;
  vec2 spot = reach * vec2(cos(angle), sin(angle));
  float tooth = segmentDistance(spot, vec2(1.9, -0.1), vec2(2.62, 0.2)) - mix(0.13, 0.05, ramp(1.9, 2.6, spot.x));
  tooth = smoothMin(tooth, segmentDistance(spot, vec2(2.62, 0.2), vec2(2.5, 0.42)) - 0.055, 0.08);
  float ring = max(reach - 2.0, clockworkWindow(reach, turn, 0, 5.0, 1.72, 0.55));

  return min(tooth, ring);
}

float clockworkFork(vec2 spot) {
  spot.y = abs(spot.y);
  float arm = segmentDistance(spot, vec2(0.0, 0.0), vec2(-1.3, 1.62)) - 0.24;
  arm = smoothMin(arm, segmentDistance(spot, vec2(-1.3, 1.62), vec2(-2.35, 1.42)) - 0.2, 0.3);
  float lever = segmentDistance(spot, vec2(0.0), vec2(3.6, 0.0)) - mix(0.34, 0.16, ramp(0.0, 3.0, spot.x));
  float horn = segmentDistance(spot, vec2(3.6, 0.1), vec2(4.2, 0.36)) - 0.13;
  float hub = length(spot) - 0.62;

  return smoothMin(smoothMin(arm, lever, 0.5), min(horn, hub), 0.25);
}

float clockworkPlate(vec2 spot) {
  float outline = boxDistance(spot, vec2(16.5, 11.0)) - 3.0;
  float opening = length(spot - vec2(-10.5, 6.8)) - 3.6;
  opening = min(opening, length(spot - vec2(4.0, 8.0)) - 3.0);
  opening = min(opening, smoothMin(length(spot - vec2(5.5, -6.0)) - 4.4, length(spot - vec2(12.0, -3.5)) - 3.0, 2.0));

  return max(outline, -opening);
}

float clockworkWall(float reach, float turn) {
  float angle = (fract(turn * 3.0 / PI) - 0.5) * PI / 3.0;

  return max(21.6 - reach, 5.4 - length(vec2(reach * cos(angle) - 32.0, reach * sin(angle))));
}

float clockworkCock(vec2 spot) {
  float neck = segmentDistance(spot, vec2(0.0), vec2(7.0, 9.0)) - 1.5;
  neck = smoothMin(neck, segmentDistance(spot, vec2(7.0, 9.0), vec2(17.0, 14.0)) - 3.2, 4.0);

  return smoothMin(neck, length(spot) - 2.5, 1.2);
}

float clockworkGear(vec3 local, float radius, vec4 form, float angle) {
  float inner = 0.95 * radius - 0.75;
  float hub = 0.16 * radius + 0.25;
  float reach = length(local.xy);
  float turn = atan(local.y, local.x) - angle;
  float side = abs(local.z) - form.w;
  float edge = 0.05 + 0.003 * radius;

  if (reach > inner + 0.1) {
    float across = abs(fract(turn * form.x / TAU + 0.5) - 0.5) * CLOCKWORK_PITCH;
    float above = (reach - radius) / CLOCKWORK_PITCH;
    float width = above > 0.0 ? 0.235 * (1.0 - square(min(above / 0.36, 1.0))) : 0.235 - 0.1 * above;
    float tooth = max((across - width * CLOCKWORK_PITCH) * 0.85, reach - radius - 0.3 * CLOCKWORK_PITCH);
    tooth = max(smoothMin(reach - radius + 0.42 * CLOCKWORK_PITCH, tooth, 0.16), inner - reach);

    return max(max(tooth, side), (tooth + side + edge) * 0.7071) * 0.96;
  }

  float body = clockworkWindow(reach, turn, int(form.z), form.y, inner, hub);
  side += form.w * (0.28 - 0.28 * smoothstep(inner - 0.1, inner + 0.02, reach));

  if (reach > hub + 0.3) {
    return max(max(body, side), (body + side + edge) * 0.7071) * 0.96;
  }

  float jewel = 0.42 * hub;
  side -= form.w * 0.5 * smoothstep(hub + 0.05, hub - 0.07, reach) - 0.4 * jewel * smoothstep(jewel * 1.5, jewel * 1.1, reach);
  float stone = length(vec2(reach, abs(local.z) - form.w * 1.22 + 0.6 * jewel)) - jewel;
  body = max(max(body, side), (body + side + edge) * 0.7071);

  return min(body, stone) * 0.96;
}

float clockworkBevel(float body, float side, float edge) {
  return max(max(body, side), (body + side + edge) * 0.7071) * 0.9;
}

float clockworkSmall(vec3 local, float radius, vec4 form, float angle) {
  float reach = length(local.xy);
  float side = abs(local.z) - form.w;
  int style = int(form.z);

  if (style == CLOCKWORK_ARBOR) {
    return max(reach - radius * (0.72 + 0.28 * smoothstep(0.32, 0.36, abs(fract(local.z / 3.1 + 0.2) - 0.5))), side) * 0.8;
  }

  if (style == CLOCKWORK_FORK) {
    return clockworkBevel(clockworkFork(local.xy * rotation2(angle)), side, 0.05);
  }

  return clockworkBevel(clockworkEscape(reach, atan(local.y, local.x) - angle), side, 0.05);
}

float clockworkSheet(vec3 local, vec4 form) {
  float side = abs(local.z) - form.w;
  int style = int(form.z);

  if (style == CLOCKWORK_WALL) {
    return clockworkBevel(clockworkWall(length(local.xy), atan(local.y, local.x)), side, 0.5);
  }

  return clockworkBevel(style == CLOCKWORK_PLATE ? clockworkPlate(local.xy) : clockworkCock(local.xy), side, 0.16);
}

float clockworkPendulum(vec3 local, vec4 form, float angle) {
  float reach = length(local.xy);
  float side = abs(local.z) - form.w;
  float turn = atan(local.y, local.x) - angle;

  if (int(form.z) == CLOCKWORK_HAIR) {
    float along = ramp(1.2, 10.3, reach);
    float coil = (reach - 1.2) / 0.95 - (turn + angle * along) / TAU;

    return clockworkBevel(max(abs(fract(coil) - 0.5) * 0.95 - 0.085, max(reach - 10.3, 1.2 - reach)), side + 0.14 * along, 0.02);
  }

  float around = (fract(turn * 20.0 / TAU) - 0.5) * TAU / 20.0;
  vec3 screw = vec3(reach * cos(around) - 19.6, reach * sin(around), local.z);
  float head = max(length(screw.yz) - 0.62, abs(screw.x - 0.65) - 0.42);
  head = max(head, min(0.1 - abs(screw.y), 0.9 - screw.x));
  float body = max(reach - 19.6, clockworkWindow(reach, turn, 0, form.y, 17.2, 2.4));
  side += form.w * (0.45 - 0.45 * smoothstep(17.0, 17.3, reach) - 0.35 * smoothstep(2.5, 2.3, reach));

  return min(clockworkBevel(body, side, 0.09), head * 0.9);
}

float clockworkAngle(int index) {
  vec4 drive = CLOCKWORK_DRIVES[index];

  return index == CLOCKWORK_LEVER
    ? drive.x + drive.z * cos(PI * clockworkTrain)
    : drive.x + drive.y * clockworkTrain + drive.z * clockworkSwing;
}

vec2 clockworkSpan(vec3 offset, vec2 heading, vec3 inverse, float radius, float slack, float limit) {
  float middle = -offset.z * inverse.z;
  float extent = slack * abs(inverse.z);
  float near = max(middle - extent, 0.0);
  float far = min(middle + extent, limit);

  if (near > far) {
    return vec2(FAR, 0.0);
  }

  float along = -dot(offset.xy, inverse.xy);
  vec2 closest = offset.xy + heading * along;
  float chord = square(radius) - dot(closest, closest);

  if (chord < 0.0) {
    return vec2(FAR, 0.0);
  }

  chord = sqrt(chord * dot(inverse.xy, inverse.xy));

  return vec2(max(near, along - chord), min(far, along + chord));
}

float clockworkGearMarch(Ray ray, vec2 span, vec4 form, float radius, float angle, float slack) {
  for (int stride = 0; stride < 40 && span.x < span.y; stride += 1) {
    float gap = clockworkGear(ray.origin + ray.direction * span.x, radius, form, angle);

    if (gap < slack + 0.35 * footprint(span.x)) {
      return span.x;
    }

    span.x += gap;
  }

  return FAR;
}

float clockworkSmallMarch(Ray ray, vec2 span, vec4 form, float radius, float angle, float slack) {
  for (int stride = 0; stride < 40 && span.x < span.y; stride += 1) {
    float gap = clockworkSmall(ray.origin + ray.direction * span.x, radius, form, angle);

    if (gap < slack + 0.35 * footprint(span.x)) {
      return span.x;
    }

    span.x += gap;
  }

  return FAR;
}

float clockworkSheetMarch(Ray ray, vec2 span, vec4 form, float slack) {
  for (int stride = 0; stride < 30 && span.x < span.y; stride += 1) {
    float gap = clockworkSheet(ray.origin + ray.direction * span.x, form);

    if (gap < slack + 0.35 * footprint(span.x)) {
      return span.x;
    }

    span.x += gap;
  }

  return FAR;
}

float clockworkPendulumMarch(Ray ray, vec2 span, vec4 form, float angle, float slack) {
  for (int stride = 0; stride < 40 && span.x < span.y; stride += 1) {
    float gap = clockworkPendulum(ray.origin + ray.direction * span.x, form, angle);

    if (gap < slack + 0.35 * footprint(span.x)) {
      return span.x;
    }

    span.x += gap;
  }

  return FAR;
}

uint clockworkTouch(Ray ray, vec2 inverse, vec4 place, float slab, float limit) {
  vec3 offset = ray.origin - place.xyz;
  float middle = -offset.z * inverse.y;
  float extent = slab * abs(inverse.y);
  float near = max(middle - extent, 0.0);
  float far = min(middle + extent, limit);
  vec2 closest = offset.xy + ray.direction.xy * clamp(-dot(offset.xy, ray.direction.xy) * inverse.x, near, far);

  return near < far && dot(closest, closest) < square(place.w + 0.35)
    ? 1u
    : 0u;
}

uint clockworkGearsTouched(Ray ray, vec2 inverse, float limit) {
  uint touched = 0u;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[0], 1.25 * CLOCKWORK_FORMS[0].w + 0.03 * CLOCKWORK_PLACES[0].w + 0.05, limit) << 0;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[1], 1.25 * CLOCKWORK_FORMS[1].w + 0.03 * CLOCKWORK_PLACES[1].w + 0.05, limit) << 1;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[2], 1.25 * CLOCKWORK_FORMS[2].w + 0.03 * CLOCKWORK_PLACES[2].w + 0.05, limit) << 2;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[3], 1.25 * CLOCKWORK_FORMS[3].w + 0.03 * CLOCKWORK_PLACES[3].w + 0.05, limit) << 3;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[4], 1.25 * CLOCKWORK_FORMS[4].w + 0.03 * CLOCKWORK_PLACES[4].w + 0.05, limit) << 4;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[5], 1.25 * CLOCKWORK_FORMS[5].w + 0.03 * CLOCKWORK_PLACES[5].w + 0.05, limit) << 5;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[6], 1.25 * CLOCKWORK_FORMS[6].w + 0.03 * CLOCKWORK_PLACES[6].w + 0.05, limit) << 6;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[7], 1.25 * CLOCKWORK_FORMS[7].w + 0.03 * CLOCKWORK_PLACES[7].w + 0.05, limit) << 7;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[8], 1.25 * CLOCKWORK_FORMS[8].w + 0.03 * CLOCKWORK_PLACES[8].w + 0.05, limit) << 8;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[9], 1.25 * CLOCKWORK_FORMS[9].w + 0.03 * CLOCKWORK_PLACES[9].w + 0.05, limit) << 9;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[10], 1.25 * CLOCKWORK_FORMS[10].w + 0.03 * CLOCKWORK_PLACES[10].w + 0.05, limit) << 10;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[11], 1.25 * CLOCKWORK_FORMS[11].w + 0.03 * CLOCKWORK_PLACES[11].w + 0.05, limit) << 11;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[12], 1.25 * CLOCKWORK_FORMS[12].w + 0.03 * CLOCKWORK_PLACES[12].w + 0.05, limit) << 12;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[13], 1.25 * CLOCKWORK_FORMS[13].w + 0.03 * CLOCKWORK_PLACES[13].w + 0.05, limit) << 13;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[14], 1.25 * CLOCKWORK_FORMS[14].w + 0.03 * CLOCKWORK_PLACES[14].w + 0.05, limit) << 14;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[15], 1.25 * CLOCKWORK_FORMS[15].w + 0.03 * CLOCKWORK_PLACES[15].w + 0.05, limit) << 15;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[16], 1.25 * CLOCKWORK_FORMS[16].w + 0.03 * CLOCKWORK_PLACES[16].w + 0.05, limit) << 16;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[17], 1.25 * CLOCKWORK_FORMS[17].w + 0.03 * CLOCKWORK_PLACES[17].w + 0.05, limit) << 17;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[18], 1.25 * CLOCKWORK_FORMS[18].w + 0.03 * CLOCKWORK_PLACES[18].w + 0.05, limit) << 18;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[19], 1.25 * CLOCKWORK_FORMS[19].w + 0.03 * CLOCKWORK_PLACES[19].w + 0.05, limit) << 19;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[20], 1.25 * CLOCKWORK_FORMS[20].w + 0.03 * CLOCKWORK_PLACES[20].w + 0.05, limit) << 20;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[21], 1.25 * CLOCKWORK_FORMS[21].w + 0.03 * CLOCKWORK_PLACES[21].w + 0.05, limit) << 21;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[22], 1.25 * CLOCKWORK_FORMS[22].w + 0.03 * CLOCKWORK_PLACES[22].w + 0.05, limit) << 22;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[23], 1.25 * CLOCKWORK_FORMS[23].w + 0.03 * CLOCKWORK_PLACES[23].w + 0.05, limit) << 23;
  touched |=
    clockworkTouch(ray, inverse, CLOCKWORK_PLACES[24], 1.25 * CLOCKWORK_FORMS[24].w + 0.03 * CLOCKWORK_PLACES[24].w + 0.05, limit) << 24;

  return touched;
}

uint clockworkPartsTouched(Ray ray, vec2 inverse, float limit) {
  uint touched = 0u;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[25], CLOCKWORK_FORMS[25].w + 0.02, limit) << 0;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[26], CLOCKWORK_FORMS[26].w + 0.02, limit) << 1;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[27], CLOCKWORK_FORMS[27].w + 0.02, limit) << 2;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[28], CLOCKWORK_FORMS[28].w + 0.02, limit) << 3;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[29], CLOCKWORK_FORMS[29].w + 0.02, limit) << 4;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[30], CLOCKWORK_FORMS[30].w + 0.02, limit) << 5;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[31], CLOCKWORK_FORMS[31].w + 0.02, limit) << 6;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[32], CLOCKWORK_FORMS[32].w + 0.02, limit) << 7;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[33], CLOCKWORK_FORMS[33].w + 0.02, limit) << 8;
  touched |= clockworkTouch(ray, inverse, CLOCKWORK_PLACES[34], CLOCKWORK_FORMS[34].w + 0.02, limit) << 9;

  return touched;
}

vec3 clockworkInverse(vec3 heading) {
  return vec3(heading.xy / max(dot(heading.xy, heading.xy), 1e-6), 1.0 / (abs(heading.z) < 1e-5 ? 1e-5 : heading.z));
}

int clockworkNext(uint touched, bool sinking) {
  uint single = sinking ? touched & (~touched + 1u) : touched & ~(touched >> 1);

  return int(floatBitsToUint(float(single)) >> 23) - 127;
}

ClockworkHit clockworkScan(Ray ray, float limit, float slack) {
  ClockworkHit hit = ClockworkHit(limit, -1);
  bool sinking = ray.direction.z < 0.0;
  vec2 heading = ray.direction.xy;
  vec3 inverse = clockworkInverse(ray.direction);
  vec2 scales = vec2(1.0 / max(dot(heading, heading), 1e-6), inverse.z);
  uint touched = clockworkGearsTouched(ray, scales, limit);

  for (int count = 0; count < CLOCKWORK_GEARS && touched != 0u; count += 1) {
    int index = clockworkNext(touched, sinking);
    touched ^= 1u << index;
    vec4 place = CLOCKWORK_PLACES[index];
    vec4 form = CLOCKWORK_FORMS[index];
    Ray local = Ray(ray.origin - place.xyz, ray.direction);
    vec2 span = clockworkSpan(local.origin, heading, inverse, place.w + 0.35, form.w * 1.25 + 0.03 * place.w + 0.05, hit.reach);

    if (span.x < span.y) {
      float reach = clockworkGearMarch(local, span, form, place.w, clockworkAngle(index), slack);

      if (reach < FAR) {
        hit = ClockworkHit(reach, index);
      }
    }
  }

  touched = clockworkPartsTouched(ray, scales, hit.reach);

  for (int count = CLOCKWORK_GEARS; count < CLOCKWORK_COUNT && touched != 0u; count += 1) {
    int part = clockworkNext(touched, sinking);
    touched ^= 1u << part;
    int index = CLOCKWORK_GEARS + part;
    vec4 place = CLOCKWORK_PLACES[index];
    vec4 form = CLOCKWORK_FORMS[index];
    Ray local = Ray(ray.origin - place.xyz, ray.direction);
    vec2 span = clockworkSpan(local.origin, heading, inverse, place.w + 0.35, form.w + 0.02, hit.reach);

    if (span.x < span.y) {
      float angle = clockworkAngle(index);
      int style = int(form.z);
      float reach = FAR;

      if (style <= CLOCKWORK_ARBOR) {
        reach = clockworkSmallMarch(local, span, form, place.w, angle, slack);
      } else if (style <= CLOCKWORK_WALL) {
        reach = clockworkSheetMarch(local, span, form, slack);
      } else {
        reach = clockworkPendulumMarch(local, span, form, angle, slack);
      }

      if (reach < FAR) {
        hit = ClockworkHit(reach, index);
      }
    }
  }

  return hit;
}

vec3 clockworkNormal(vec3 point, int index, float angle, float width) {
  vec3 normal = vec3(0.0);
  vec4 place = CLOCKWORK_PLACES[index];
  vec4 form = CLOCKWORK_FORMS[index];
  int style = int(form.z);

  for (int corner = 0; corner < 4; corner += 1) {
    vec3 side = vec3(corner == 0 || corner == 3 ? 1.0 : -1.0, corner < 2 ? -1.0 : 1.0, corner == 0 || corner == 2 ? -1.0 : 1.0);
    vec3 local = point + side * width - place.xyz;

    if (index < CLOCKWORK_GEARS) {
      normal += side * clockworkGear(local, place.w, form, angle);
    } else if (style <= CLOCKWORK_ARBOR) {
      normal += side * clockworkSmall(local, place.w, form, angle);
    } else if (style <= CLOCKWORK_WALL) {
      normal += side * clockworkSheet(local, form);
    } else {
      normal += side * clockworkPendulum(local, form, angle);
    }
  }

  return normalize(normal);
}

float clockworkSoftbox(vec3 heading, vec3 center, vec2 size, float blur) {
  vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), center));
  vec3 rise = cross(center, right);
  float ahead = dot(heading, center);

  if (ahead < 0.05) {
    return 0.0;
  }

  vec2 spot = abs(vec2(dot(heading, right), dot(heading, rise))) / ahead;
  vec2 edge = smoothstep(size + blur, size - blur, spot);

  return edge.x * edge.y * (0.65 + 0.35 * saturate(1.0 - spot.x / size.x));
}

vec3 clockworkStudio(vec3 heading, float blur) {
  vec3 light = vec3(0.022, 0.013, 0.007) * (1.0 + heading.y);
  light += vec3(9.0, 7.8, 6.2) * clockworkSoftbox(heading, vec3(-0.19, 0.707, 0.681), vec2(0.8, 0.12), blur);
  light += vec3(4.0, 4.6, 5.6) * clockworkSoftbox(heading, vec3(0.759, 0.253, 0.6), vec2(0.07, 1.1), blur);
  light += vec3(6.0, 4.2, 2.2) * clockworkSoftbox(heading, vec3(-0.83, -0.05, 0.555), vec2(0.09, 0.55), blur);
  light += vec3(1.5, 0.75, 0.3) * clockworkSoftbox(heading, vec3(0.115, -0.767, 0.631), vec2(1.2, 0.2), blur);
  light += vec3(7.0, 5.0, 2.8) * clockworkSoftbox(heading, vec3(0.436, 0.523, -0.732), vec2(0.9, 0.12), blur);
  light += vec3(3.0, 3.4, 4.2) * clockworkSoftbox(heading, vec3(0.9, 0.12, -0.42), vec2(0.06, 0.9), blur);

  return light;
}

vec3 clockworkAir(vec3 origin, vec3 heading) {
  float toward = dot(heading, normalize(CLOCKWORK_LAMP - origin));
  float glow = saturate(toward);

  return vec3(0.006, 0.0032, 0.0016) +
  vec3(1.0, 0.56, 0.2) * (0.024 * pow(glow, 5.0) + 0.45 * pow(glow, 40.0)) +
  vec3(1.0, 0.75, 0.45) * (1.6 * pow(glow, 400.0) + 14.0 * pow(glow, 5000.0));
}

float clockworkGate(vec3 point) {
  vec3 path = CLOCKWORK_LAMP - point;
  vec4 place = CLOCKWORK_PLACES[CLOCKWORK_SWINGER];

  if (point.z < place.z) {
    return 0.3;
  }

  bool hall = point.z < CLOCKWORK_PLACES[CLOCKWORK_GIANT].z;
  place = hall ? place : CLOCKWORK_PLACES[CLOCKWORK_GIANT];
  vec2 spot = point.xy + path.xy * (place.z - point.z) / path.z - place.xy;
  float reach = length(spot);
  float turn = atan(spot.y, spot.x);

  if (hall && reach > 21.6) {
    return 0.015 + 0.8 * smoothstep(-0.4, 0.6, -clockworkWall(reach, turn));
  }

  float angle = clockworkAngle(hall ? CLOCKWORK_SWINGER : CLOCKWORK_GIANT);
  float count = hall ? 3.0 : 5.0;
  float lean = (fract((turn - angle) * count / TAU) - 0.5) * TAU / count;
  float open = smoothstep(-0.3, 0.5, min((hall ? 17.2 : 13.5) - reach, reach * abs(sin(lean)) - 0.85));

  return 0.015 + open * (hall ? 0.02 + 7.5 * pow(noise(spot / max(reach, 0.1) * 5.0 + 0.6 * angle), 5.0) : 1.0);
}

ClockworkCoat clockworkCoat(vec3 point, vec3 normal, int index, float angle, float pixel, bool plain) {
  vec4 form = CLOCKWORK_FORMS[index];
  float radius = CLOCKWORK_PLACES[index].w;
  vec3 local = point - CLOCKWORK_PLACES[index].xyz;
  float reach = max(length(local.xy), 0.001);
  int style = int(form.z);
  float turn = atan(local.y, local.x) - angle;
  vec3 radial = vec3(local.xy / reach, 0.0);
  vec3 tangent = vec3(-radial.y, radial.x, 0.0);
  float facing = smoothstep(0.93, 0.98, abs(normal.z));
  vec3 tint = CLOCKWORK_METALS[int(CLOCKWORK_DRIVES[index].w)];
  ClockworkCoat coat = ClockworkCoat(tint, normal, tangent, vec3(0.0), 0.03, 1.0);

  if (style == CLOCKWORK_ARBOR) {
    coat.spread = 0.12;

    return coat;
  }

  if (style == CLOCKWORK_WALL) {
    float trim = smoothstep(25.05, 24.95, reach);
    float rays = noise(vec2(turn * 260.0, reach * 0.05)) + 0.5 * noise(turn * 90.0) - 0.75;
    float ridge = (fract(reach / 3.5) - 0.5) * 3.5;
    float screw = length(vec2(reach - 23.3, reach * (fract(turn * 24.0 / TAU) - 0.5) * TAU / 24.0));
    float blued = smoothstep(0.62, 0.6 - pixel, screw) * facing;
    coat.tint = mix(mix(vec3(0.21, 0.21, 0.24), CLOCKWORK_METALS[0], trim), CLOCKWORK_METALS[3], blued);
    coat.groove = mix(radial, tangent, max(trim, 1.0 - facing));
    coat.normal = normalize(
      normal +
        facing *
          (1.0 - trim) *
          (tangent * 0.12 * rays * saturate(1.5 - 8.0 * pixel) + radial * 0.5 * exp(-square(ridge / 0.12)) * sign(ridge))
    );
    coat.normal = normalize(
      coat.normal + facing * trim * radial * 0.5 * sin(6.0 * (reach - 23.3)) * smoothstep(1.0, 1.7, abs(reach - 23.3))
    );
    coat.spread = mix(0.05, mix(0.3, 0.2, trim), facing);

    return coat;
  }

  if (style == CLOCKWORK_PLATE || style == CLOCKWORK_COCK) {
    vec2 spot = rotation2(0.6) * local.xy;
    float stripe = spot.x / 1.7;
    float bow = fract(stripe) - 0.5;
    float lean = bow * 1.5 + 0.5 * PI;
    vec2 along = vec2(cos(lean), sin(lean)) * rotation2(0.6);
    float scratch = noise(vec2(spot.x * 22.0 + 6.0 * bow * bow * spot.y, spot.y * 0.8)) - 0.5;
    float fine = saturate(1.4 - 20.0 * pixel);
    coat.groove = mix(tangent, vec3(along, 0.0), facing);
    coat.spread = mix(0.03, 0.3, facing);
    coat.normal = normalize(normal + facing * vec3(rotation2(-0.6) * vec2(bow * 0.16 + 0.14 * scratch * fine, 0.0), 0.0));
    coat.mirror = 1.0 - 0.8 * facing;
    float outline = style == CLOCKWORK_PLATE ? clockworkPlate(local.xy) : clockworkCock(local.xy);
    float inlay = facing * smoothstep(0.09 + pixel, 0.07, abs(outline + 0.5));
    coat.tint = mix(coat.tint * (1.0 - 0.35 * facing), CLOCKWORK_METALS[0], inlay);
    vec2 screw =
      local.xy - (style == CLOCKWORK_COCK ? local.y < 11.5 ? vec2(7.0, 9.0) : vec2(16.6, 13.8) : 7.0 * floor(local.xy / 7.0) + 3.5);
    float head = length(screw) / 0.75;
    float blued = facing * smoothstep(1.0, 1.0 - pixel - 0.03, head) * step(outline, -1.0);
    float slot = smoothstep(0.17, 0.12, abs(dot(screw, vec2(0.8, 0.6))));
    coat.tint = mix(coat.tint, CLOCKWORK_METALS[3] * (1.0 - 0.9 * slot), blued);
    coat.normal = normalize(mix(coat.normal, normal + vec3(0.4 * screw, 0.0), blued));
    coat.spread = mix(coat.spread, 0.05, blued);

    if (style == CLOCKWORK_COCK && reach < 1.9 && facing > 0.5) {
      float stone = step(reach, 1.0);
      coat.normal = normalize(normal + radial * (stone > 0.5 ? 0.7 * reach : 0.9 * sin(7.0 * (reach - 1.0))));
      coat.tint = mix(CLOCKWORK_METALS[0], vec3(0.6, 0.05, 0.07), stone);
      coat.glow = vec3(1.1, 0.02, 0.04) * stone * (0.35 + 0.8 * reach * reach);
      coat.spread = 0.04;
    }

    return coat;
  }

  if (style == CLOCKWORK_FORK) {
    vec2 spot = local.xy * rotation2(angle);
    coat.spread = mix(0.03, 0.22, facing);
    coat.groove = vec3(cos(angle), sin(angle), 0.0);
    float ruby = step(spot.x, -1.75);
    coat.tint = mix(tint, vec3(0.9, 0.04, 0.05), ruby);
    coat.glow = vec3(0.5, 0.01, 0.02) * ruby;

    return coat;
  }

  if (style == CLOCKWORK_HAIR) {
    coat.tint = vec3(0.08, 0.26, 1.0);
    coat.spread = 0.12;

    return coat;
  }

  float inner = style == CLOCKWORK_BALANCE ? 17.2 : style == CLOCKWORK_ESCAPE ? 1.72 : 0.95 * radius - 0.75;
  float hub = style == CLOCKWORK_BALANCE ? 2.4 : style == CLOCKWORK_ESCAPE ? 0.55 : 0.16 * radius + 0.25;
  float jewel = style == CLOCKWORK_BALANCE ? 0.0 : hub * 0.42;
  float outer = style == CLOCKWORK_BALANCE ? 19.6 : radius - 0.4;

  if (reach < jewel * 1.02 && abs(local.z) > form.w * 0.75) {
    coat.tint = vec3(0.95, 0.05, 0.07);
    coat.spread = 0.02;
    float pivot = smoothstep(jewel * 0.32, jewel * 0.28, reach);
    coat.glow = (1.0 - pivot) * vec3(0.9, 0.015, 0.03) * (0.25 + 1.2 * pow(1.0 - abs(normal.z), 1.5));
    coat.tint = mix(vec3(0.5, 0.07, 0.08), CLOCKWORK_METALS[2], pivot);

    return coat;
  }

  if (plain) {
    coat.spread = mix(0.03, 0.27, facing);

    return coat;
  }

  float rim = smoothstep(inner - 0.02, inner + 0.02, reach);
  float boss = smoothstep(hub + 0.02, hub - 0.02, reach);
  float middle = 0.5 * (inner + outer);
  float wide = 0.5 * (outer - inner);
  float along = ramp(hub, inner, reach);
  float curl = style == 1 ? 0.62 : 0.0;
  float count = max(floor(form.y), 1.0);
  float lean = (fract((turn + curl * along * along) * count / TAU + fract(form.y)) - 0.5) * TAU / count;
  float beside = reach * sin(lean);
  beside -= style == 2 ? sign(beside) * 0.17 * inner * smoothstep(0.25, 1.0, along) : 0.0;
  float fine = saturate(1.5 - 24.0 * pixel);
  float circular = style == 3 ? 1.0 : max(rim, boss);
  vec2 strokes = circular > 0.5 ? vec2(turn * reach * 1.2, reach * 90.0) : vec2(reach * 1.3, beside * 95.0);
  float grain = mix(noise(strokes.y * 0.4), noise(strokes), 0.6) - 0.5;
  vec3 bent = normal;
  bent += facing * fine * 0.2 * grain * mix(tangent, radial, circular);

  if (style == 3) {
    float weave = cos(reach * 21.0 + 2.6 * sin(turn * floor(radius * 5.0)));
    bent += facing * (1.0 - rim) * (1.0 - boss) * radial * weave * 0.2 * saturate(1.5 - 8.0 * pixel);
  }

  float inset = (abs(reach - middle) - wide * 0.52) / 0.03;
  bent += facing * rim * radial * sign(reach - middle) * inset * exp(-inset * inset) * 0.8;
  coat.normal = normalize(bent);
  vec3 strand = normalize(radial - tangent * 2.0 * curl * along * reach / (inner - hub));
  coat.groove = normalize(mix(strand, tangent, circular));
  coat.spread = mix(0.03, mix(0.24, 0.3, circular), facing);
  coat.mirror = 1.0 - 0.75 * facing;

  if (facing > 0.5 && rim > 0.5 && radius > 5.0) {
    float marks = floor(radius * 6.0);
    float slot = turn * marks / TAU;
    float major = step(abs(mod(floor(slot), 5.0)), 0.5);
    float cut = smoothstep(0.03 + pixel, 0.02, abs(fract(slot) - 0.5) * TAU * reach / marks);
    float extent = step(abs(reach - middle), wide * (0.18 + 0.2 * major));
    coat.tint *= 1.0 - 0.85 * cut * extent;
  }

  float screws = max(floor(form.y), 3.0);
  float around = (fract(turn * screws / TAU + fract(form.y) + 0.5) - 0.5) * TAU / screws;
  vec2 head = vec2(reach * cos(around) - hub * 0.72, reach * sin(around));
  float size = hub * 0.17;
  float blued = smoothstep(size, size - 0.015 - pixel, length(head)) * facing;

  if (blued > 0.0 && style != CLOCKWORK_ESCAPE) {
    vec3 dome = (radial * head.x + tangent * head.y) / size;
    float slot = smoothstep(0.16, 0.12, abs(dot(head, vec2(0.6, 0.8))) / size);
    coat.tint = mix(coat.tint, CLOCKWORK_METALS[3] * (1.0 - 0.9 * slot), blued);
    coat.normal = normalize(mix(coat.normal, normal + 0.35 * dome, blued));
    coat.spread = mix(coat.spread, 0.05, blued);
  }

  float ring = smoothstep(jewel * 1.45 + 0.02, jewel * 1.4, reach);
  coat.spread = mix(coat.spread, 0.03, ring);
  coat.tint = mix(coat.tint, CLOCKWORK_METALS[0], ring);

  return coat;
}

float clockworkCog(vec2 spot, float radius, float side) {
  float span = length(spot);
  float pitch = TAU * radius / 32.0;
  float turn = atan(spot.y, spot.x) - side * 0.18 * clockworkTrain;
  float tooth = (abs(fract(turn * 32.0 / TAU + 0.25 * side + 0.25) - 0.5) - 0.22) * pitch;

  return min(span - radius + 0.4 * pitch, max(tooth, span - radius - 0.3 * pitch));
}

vec4 clockworkFields(Ray ray, float limit, vec3 air) {
  vec4 total = vec4(0.0, 0.0, 0.0, 1.0);

  for (int count = 0; count < 6; count += 1) {
    vec3 field = CLOCKWORK_FIELDS[ray.direction.z < 0.0 ? count : 5 - count];
    float reach = (field.x - ray.origin.z) / ray.direction.z;

    if (reach < 1.0 || reach > min(limit, 260.0)) {
      continue;
    }

    vec2 spot = ray.origin.xy + ray.direction.xy * reach;
    vec2 cell = floor(spot / field.y);
    float seed = hash1(cell + field.x);
    vec2 local = spot - (cell + 0.5) * field.y;
    float side = mod(cell.x + cell.y, 2.0) * 2.0 - 1.0;
    float radius = 0.5 * field.y;
    float span = length(local);
    float turn = atan(local.y, local.x) - side * 0.18 * clockworkTrain;
    float inner = radius * (0.72 + 0.12 * seed);
    float body = max(
      clockworkCog(local, radius, side),
      clockworkWindow(span, turn, int(seed * 2.99), 3.0 + floor(seed * 37.0) - 5.0 * floor(seed * 7.4), inner, radius * 0.2)
    );
    vec2 next = abs(local.x) > abs(local.y) ? vec2(sign(local.x), 0.0) : vec2(0.0, sign(local.y));
    body = min(body, clockworkCog(local - next * field.y, radius, -side));
    float soft = 0.06 + footprint(reach) / max(abs(ray.direction.z), 0.1);
    float cover = smoothstep(soft, -soft, body) * smoothstep(field.z, field.z + 1.0, abs(spot.x - 33.0) + (field.z > 0.0 ? 0.0 : 1.0));
    float edge = smoothstep(0.35, 0.0, abs(body + 0.2));
    float clear = exp(-CLOCKWORK_HAZE * reach);
    vec3 color = mix(air, vec3(0.008, 0.005, 0.003) + vec3(0.3, 0.17, 0.06) * edge * (0.12 + luminance(air) * 3.0), clear);
    total.rgb += total.a * cover * color;
    total.a *= 1.0 - cover;
  }

  return total;
}

vec3 clockworkDust(Ray ray, float limit, float age) {
  vec3 total = vec3(0.0);
  vec3 drift = vec3(0.12, 0.05, 0.08) * age;

  for (int layer = 0; layer < 4; layer += 1) {
    float reach = 1.0 + float(layer) * (1.0 + 0.3 * float(layer));

    if (reach > limit) {
      break;
    }

    vec3 cell = floor((ray.origin + ray.direction * reach + drift) / 0.8);
    vec3 seed = hash3(cell);
    vec3 offset = (cell + 0.25 + 0.5 * seed) * 0.8 - drift - ray.origin;
    float along = dot(offset, ray.direction);
    float size = 0.004 + 0.009 * seed.z * seed.z;
    float width = max(size, footprint(along) * 1.3);
    float speck = smoothstep(width, 0.0, length(offset - ray.direction * along)) * square(size / width);
    vec3 toBall = ray.origin + offset - clockworkCenter;
    float glint = 0.25 + 3.0 * pow(abs(sin(TAU * seed.x + age * (2.0 + 3.0 * seed.y))), 12.0);
    total +=
      speck *
      glint *
      (vec3(0.8, 0.45, 0.16) + BALL_LIGHT * clockworkStrength * 0.6 / (dot(toBall, toBall) + 0.2)) *
      step(0.4, along) *
      step(along, limit);
  }

  return total;
}

ClockworkShine clockworkGlow(Ray ray, float reach, vec3 surface, bool solid, float age) {
  ClockworkShine shine = ClockworkShine(vec3(0.0), 0.0, 0.0);
  float toward = dot(ray.direction, normalize(CLOCKWORK_LAMP - ray.origin));
  int samples = toward > 0.5 ? 3 : 1;
  float stride = reach / float(samples);

  for (int count = 0; count < 4; count += 1) {
    if (count > samples || count == samples && !solid) {
      break;
    }

    float along = (float(count) + dither) * stride;
    float gate = clockworkGate(count == samples ? surface : ray.origin + ray.direction * along);

    if (count == samples) {
      shine.lamp = gate;
    } else {
      shine.glow += vec3(1.0, 0.5, 0.16) * gate * exp(-CLOCKWORK_HAZE * along) * stride;
    }
  }

  shine.glow *= 0.0003 + 0.011 * phase(toward, 0.8);
  float middle = dot(clockworkCenter - ray.origin, ray.direction);
  float miss = length(ray.origin + ray.direction * middle - clockworkCenter) + 0.02;
  float start = atan(-min(middle, 3.0) / miss);
  float end = atan((min(reach, middle + 3.0) - middle) / miss);
  bool beams = end > start && miss < 3.0;
  float share = clockworkStrength * 0.0016 * (end - start) / miss;

  for (int count = 0; count < 3; count += 1) {
    bool last = count == 2;

    if (last ? !solid : !beams) {
      continue;
    }

    float along = middle + miss * tan(mix(start, end, (float(count) + dither) / 2.0));
    vec3 offset = (last ? surface : ray.origin + ray.direction * along) - clockworkCenter;
    float open = clockworkGobo(normalize(offset), age);

    if (last) {
      shine.ball = open;
    } else {
      shine.glow += BALL_LIGHT * share * open * smoothstep(3.0, 0.8, length(offset));
    }
  }

  return shine;
}

float clockworkEcho(Ray ray, out vec3 metal, out float glare) {
  bool sinking = ray.direction.z < 0.0;
  vec2 heading = ray.direction.xy;
  metal = vec3(0.0);
  glare = 0.0;
  uint touched = clockworkGearsTouched(ray, vec2(1.0 / max(dot(heading, heading), 1e-6), clockworkInverse(ray.direction).z), 10.0);

  for (int count = 0; count < CLOCKWORK_GEARS && touched != 0u; count += 1) {
    int index = clockworkNext(touched, sinking);
    touched ^= 1u << index;
    vec4 place = CLOCKWORK_PLACES[index];
    vec4 form = CLOCKWORK_FORMS[index];
    float reach = (place.z + (sinking ? form.w : -form.w) - ray.origin.z) / ray.direction.z;
    vec3 point = ray.origin + ray.direction * reach;

    if (reach > 0.0 && reach < 10.0 && distance(point.xy, place.xy) < place.w + 0.3) {
      if (clockworkGear(vec3(point.xy - place.xy, 0.0), place.w, form, clockworkAngle(index)) < 0.0) {
        vec3 offset = clockworkCenter - point;
        metal = CLOCKWORK_METALS[int(CLOCKWORK_DRIVES[index].w)];
        glare = 0.25 / (dot(offset, offset) + 0.4);

        return 0.95 * exp(-reach / 7.0) * smoothstep(10.0, 6.0, reach);
      }
    }
  }

  return 0.0;
}

vec4 clockworkOil(Ray ray, float limit, float age) {
  vec4 total = vec4(0.0);

  int passed = int(max(floor((age - 1.5) / 0.6) + 1.0, 0.0));

  for (int count = 0; count < 2; count += 1) {
    int index = min(passed + count, 6);
    vec4 drop = CLOCKWORK_DROPS[index];
    drop.xyz += 0.12 * sin(age * vec3(0.9, 1.3, 1.1) + float(index) * vec3(2.0, 3.0, 5.0));
    drop.w *= smoothstep(1.2, 0.8, 1.5 + 0.6 * float(index) - age);
    vec3 offset = drop.xyz - ray.origin;
    float along = dot(offset, ray.direction);
    vec3 side = ray.origin + ray.direction * along - drop.xyz;
    float miss = length(side) / drop.w;

    if (along > 0.3 && along < limit && drop.w > 0.001 && miss < 1.0) {
      vec3 normal = normalize(side / drop.w - ray.direction * sqrt(1.0 - miss * miss));
      vec3 bent = refract(refract(ray.direction, normal, 0.68), -normal, 1.47);
      bent = dot(bent, bent) < 0.5 ? reflect(ray.direction, normal) : bent;
      total = vec4(bent, smoothstep(1.0, 1.0 - 1.5 * footprint(along) / drop.w, miss));
    }
  }

  return total;
}

vec4 clockworkTrace(Ray ray, float limit, float age) {
  bool passing = ray.origin.z > CLOCKWORK_ENTRANCE || abs(ray.origin.z - CLOCKWORK_EXIT.z) < 0.02;
  bool first = pixelWidth == 0.0 || passing && ray.direction.z < 0.0;
  ClockworkHit hit = clockworkScan(ray, min(limit, first ? 130.0 : 75.0), first ? 0.001 : 0.02);
  bool solid = hit.index >= 0;
  float reach = solid ? hit.reach : min(limit, 160.0);
  vec3 point = ray.origin + ray.direction * reach;
  vec3 air = clockworkAir(ray.origin, ray.direction);
  vec3 power = BALL_LIGHT * clockworkStrength;
  ClockworkShine shine = ClockworkShine(vec3(0.0), 0.3, 0.6);

  if (first) {
    shine = clockworkGlow(ray, min(reach, 70.0), point - ray.direction * 0.1, solid, age);
  }

  float clear = exp(-CLOCKWORK_HAZE * reach);
  vec3 color = vec3(0.0);
  float mirror = 0.0;
  float backdrop = 0.0;
  vec3 onward = ray.direction;

  if (solid) {
    float angle = clockworkAngle(hit.index);
    float pixel = footprint(reach);
    vec3 normal = clockworkNormal(point, hit.index, angle, 0.003 + 0.4 * pixel);
    ClockworkCoat coat = clockworkCoat(point, normal, hit.index, angle, pixel, !first);
    onward = reflect(ray.direction, coat.normal);
    Ray sight = Ray(point + normal * 0.02, onward);
    vec3 offset = clockworkCenter - point;
    float away = dot(offset, offset);
    vec3 toBall = offset / sqrt(away);
    vec3 glare = power * shine.ball / (away + 0.4);
    vec3 toLamp = normalize(CLOCKWORK_LAMP - point);
    vec3 lamp = vec3(1.0, 0.62, 0.28) * shine.lamp;
    vec3 across = normalize(cross(coat.groove, coat.normal));
    vec3 metal = vec3(0.0);
    float shimmer = 0.0;
    float echo = first && reach < 24.0 ? clockworkEcho(sight, metal, shimmer) * smoothstep(24.0, 17.0, reach) : 0.0;
    vec3 sheen = vec3(0.0);
    float share = first ? 0.333 : 1.0;

    for (int fan = 0; fan < 4; fan += 1) {
      bool last = fan == 3;

      if (last ? echo <= 0.0 : !first && fan > 0) {
        continue;
      }

      float lean = first ? (float(fan) - 1.5 + dither) * 0.66 * coat.spread : (dither - 0.5) * 2.0 * coat.spread;
      vec3 bounced = last ? onward * vec3(1.0, 1.0, -1.0) : reflect(ray.direction, normalize(coat.normal + across * lean));
      vec3 studio = clockworkStudio(bounced, last ? 0.25 : 0.03 + 0.35 * coat.spread);

      if (last) {
        sheen = mix(sheen, (studio + power * shimmer) * metal, echo);
      } else {
        float toward = saturate(dot(bounced, toBall));
        float facing = saturate(dot(bounced, toLamp));
        studio += glare * (6.0 * pow(toward, 70.0) + 0.5 * pow(toward, 6.0));
        studio += lamp * (9.0 * pow(facing, 60.0) + 0.4 * pow(facing, 4.0));
        sheen += share * studio;
      }
    }

    color = coat.glow + coat.tint * 0.12 * (glare * saturate(dot(normal, toBall)) + lamp * saturate(dot(normal, toLamp)));
    color += coat.tint * (sheen + 0.3 * doorShine(point, normal, clockworkDoor(), MARBLE_COLORS[6]));
    float along = dot(offset, onward);
    float miss = length(offset - onward * along);
    float near = along > 0.0 ? smoothstep(clockworkSize + 0.4, clockworkSize, miss) : 0.0;
    mirror = 0.75 * coat.mirror * near * step(clockworkSize + 0.2, distance(ray.origin, clockworkCenter));
    color *= 1.0 - mirror;
    sceneReach = reach;
  } else {
    vec4 fields = first ? clockworkFields(ray, limit, air) : vec4(0.0, 0.0, 0.0, 1.0);
    color = fields.rgb;

    if (limit >= FAR) {
      float crossing = (-75.0 - ray.origin.z) / min(ray.direction.z, -0.001);
      float beyond = smoothstep(62.0, 58.0, length(ray.origin.xy + ray.direction.xy * crossing - vec2(33.0, 6.0)));
      float toward = saturate(dot(ray.direction, normalize(CLOCKWORK_LAMP - ray.origin)));
      color += fields.a * (vec3(0.42, 0.19, 0.055) * beyond * (0.25 + pow(toward, 4.0)) + air);
      backdrop = fields.a * (first ? smoothstep(0.7, 0.8, abs(ray.direction.y)) : 1.1);
    } else {
      mirror = fields.a;
    }
  }

  if (solid || limit < FAR) {
    color = color * clear + air * (1.0 - clear);
  }

  color += shine.glow;

  if (age > 1.48 && age < 2.98 && distance(ray.origin, clockworkCenter) < 0.33) {
    color += BALL_LIGHT * (0.25 + 0.05 * clockworkStrength);
  }

  vec4 oil = first ? clockworkOil(ray, reach, age) : vec4(0.0);

  if (oil.w > 0.0 || backdrop > 0.0) {
    vec3 studio = clockworkStudio(oil.w > 0.0 ? oil.xyz : ray.direction, oil.w > 0.0 ? 0.25 : 0.04);

    if (oil.w > 0.0) {
      color = mix(color, vec3(1.0, 0.5, 0.1) * (studio + 8.0 * clockworkAir(ray.origin, oil.xyz) + 0.04), oil.w);
      mirror *= 1.0 - oil.w;
    } else {
      color += backdrop * studio;
    }
  }

  if (first) {
    color += clockworkDust(ray, reach, age);
  }

  if (solid && mirror > 0.1) {
    sceneMirror = onward;
  } else if (solid) {
    mirror = 0.0;
  }

  return vec4(color, mirror * clear);
}
