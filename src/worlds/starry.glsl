const int STARRY_BEADS = 11;
const int STARRY_STARS = 14;
const float STARRY_SKY = 0.0;
const float STARRY_GROUND = 1.0;
const float STARRY_WALL = 2.0;
const float STARRY_ROOF = 3.0;
const float STARRY_TREE = 4.0;
const float STARRY_CYPRESS = 5.0;
// the great spiral, its tunnel and both domes are turned around this line along z
const vec2 STARRY_AXIS = vec2(-1.0, 23.0);
// slope of the hills that the steps of a ray allow for
const float STARRY_STEEP = 0.8;
const float STARRY_TUNNEL = 8.0;
const float STARRY_GATE = -70.0;
const float STARRY_EXIT = -97.0;
const vec4 STARRY_DOME = vec4(-1.0, 23.0, 3.0, 75.0);
const vec4 STARRY_DEEP = vec4(-1.0, 23.0, -123.0, 30.0);
// tangent of the angle between the arms of the spiral and a circle
const float STARRY_PITCH = 0.36;
// strokes around a full turn at level zero
const float STARRY_TURN = 6.0;
const vec2 STARRY_CHURCH = vec2(3.6, -21.0);
const vec2 STARRY_CYPRESS_FOOT = vec2(-10.8, -30.0);
const vec3 STARRY_MOON = vec3(22.5, 30.0, -60.0);
const vec3 STARRY_MOONLIGHT = vec3(1.0, 0.84, 0.5);
const vec3 STARRY_DOOR = vec3(-6.0, 25.0, -121.0);
const float STARRY_DOOR_YAW = 0.32;
// centre and radius
const vec4 STARRY_LIGHTS[STARRY_STARS] = vec4[](
  vec4(-16.5, 9.6, -56.0, 4.6), vec4(-31.0, 33.0, -50.0, 5.5), vec4(-17.0, 37.0, -56.0, 4.6), vec4(1.5, 42.0, -56.0, 4.2),
  vec4(-38.0, 17.0, -44.0, 4.4), vec4(12.0, 38.0, -48.0, 3.4), vec4(37.0, 17.0, -42.0, 5.0), vec4(4.2, 25.5, -79.0, 1.9),
  vec4(-6.0, 20.0, -86.0, 2.0), vec4(3.6, 19.5, -93.0, 1.8), vec4(8.0, 29.0, -108.0, 4.2), vec4(-15.0, 31.0, -116.0, 4.0),
  vec4(5.5, 14.0, -118.0, 4.6), vec4(-14.0, 14.5, -128.0, 4.4)
);
const vec4 STARRY_EYE_KEYS[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(0.7, 5.7, -11.0, 1.0), vec4(-2.0, 7.4, -20.0, 1.6), vec4(-12.0, 8.4, -21.8, 2.2),
  vec4(-18.6, 11.0, -31.5, 2.8), vec4(-12.0, 16.8, -46.0, 3.5), vec4(-0.8, 23.0, -75.0, 4.6), vec4(STARRY_DOOR, 8.0)
);
const vec4 STARRY_BALL_KEYS[PATH_KEYS] = vec4[](
  vec4(BALL_START, 0.0), vec4(0.2, 5.4, -15.0, 1.0), vec4(-6.2, 7.0, -21.4, 1.6), vec4(-15.2, 8.2, -24.4, 2.2),
  vec4(-17.5, 11.8, -35.3, 2.8), vec4(-10.0, 17.6, -49.4, 3.5), vec4(-0.8, 22.95, -79.2, 4.6), vec4(-7.0065, 24.65, -124.0376, 8.0)
);
const vec4 STARRY_LOOK_KEYS[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, -8.0, 0.0), vec4(-0.4, 6.4, -19.0, 1.0), vec4(-8.6, 7.9, -23.8, 1.6), vec4(-15.6, 9.4, -28.0, 2.2),
  vec4(-14.6, 13.4, -39.5, 2.8), vec4(-7.6, 18.8, -54.5, 3.5), vec4(-1.4, 23.2, -84.0, 4.6), vec4(-8.5166, 25.0, -128.5938, 8.0)
);

struct StarryStroke {
  float order;
  // place inside the stroke, one at its end and at its side
  vec2 spot;
  vec2 size;
  vec2 along;
  vec2 offset;
  vec3 chance;
  vec3 other;
};

struct StarryPaint {
  vec2 slope;
  // random number of the topmost stroke
  float tone;
  // value of the colour field in the middle of the topmost stroke
  float field;
  float streak;
  // zero where the dark ground shows between the strokes
  float cover;
  float shadow;
  // one in the seam where two strokes meet
  float crevice;
};

// direction of the first bead and the turn from bead to bead, for the inner four and the outer six
#define starryInner stateA
#define starryOuter stateB
#define starryCenter stateC.xyz
#define starryCore stateC.w
// centre and random number of the thing that was nearest in the last map call
#define starryTag stateD.xyz
#define starryKind stateD.w
// axes of the curl, the last one points to the camera
#define starryFrame mat3(stateE.xyz, stateF.xyz, stateG.xyz)
// how much the beads are a star with rings, 0 for the curl
#define starryBloom stateE.w
#define starryMelt stateF.w
// direction of the march, the steps through the village end where the ray leaves a plot
#define starryHeading stateH.xyz

Door starryDoor() {
  return Door(STARRY_DOOR, rotation3(vec3(0.0, 1.0, 0.0), STARRY_DOOR_YAW));
}

vec3 starryLeaving() {
  return vec3(-sin(STARRY_DOOR_YAW), 0.0, -cos(STARRY_DOOR_YAW)) * DOOR_SPEED;
}

Camera starryCamera(float age) {
  vec3 entering = vec3(0.0, 0.0, -DOOR_SPEED);
  vec3 origin = pathAt(STARRY_EYE_KEYS, entering, starryLeaving(), age);
  vec3 target = pathAt(STARRY_LOOK_KEYS, entering, starryLeaving(), age);
  float roll = -0.32 * window(age, 1.7, 2.0, 0.7) + 0.38 * window(age, 2.9, 3.2, 0.8);

  return lookAt(origin, target, vec3(roll, 1.0, 0.0), FOCAL);
}

vec3 starryWake(float age) {
  return pathAt(STARRY_BALL_KEYS, vec3(0.0, 0.0, -DOOR_SPEED), starryLeaving(), age);
}

float starryArrival(float order) {
  return 5.75 + 0.115 * (10.0 - order);
}

float starryApart(float order, float age) {
  if (age > 4.0) {
    return 1.0 - smoothstep(-0.55, 0.0, age - starryArrival(order));
  }

  float rest = smoothstep(0.0, 0.8, age - 1.7 - 0.05 * (10.0 - order)) - 1.0;

  return 1.0 + rest * rest * (2.7 * rest + 1.7);
}

float starryStar(float age) {
  return smoothstep(3.5, 4.1, age) * (1.0 - smoothstep(5.3, 5.8, age));
}

void starryUnroll(float age) {
  mat3 turn = starryCamera(age).turn;
  stateE.xyz = turn[0];
  stateF.xyz = turn[1];
  stateG.xyz = turn[2];
  starryMelt = 0.12 * smoothstep(1.7, 2.1, age) * (1.0 - smoothstep(7.0, 7.35, age)) + 0.0001;
  vec2 curl = vec2(2.2 * (age - 1.7) + 3.0 * smoothstep(5.6, 7.0, age), 0.55 + 0.11 * sin(2.6 * (age - 2.4)));
  vec2 inner = mix(curl, vec2(1.9 * age, 1.5708), starryBloom);
  vec2 outer = mix(curl, vec2(2.3 + 0.6 * age, 1.0472), starryBloom);
  inner.x += inner.y;
  outer.x += 5.0 * outer.y;
  starryInner = vec4(cos(inner.x), sin(inner.x), cos(inner.y), sin(inner.y));
  starryOuter = vec4(cos(outer.x), sin(outer.x), cos(outer.y), sin(outer.y));
  float body = 0.25;

  for (int index = 1; index < STARRY_BEADS; index += 1) {
    float since = age - starryArrival(float(index));
    body += 0.01 * smoothstep(-0.55, 0.0, since);

    if (since > 0.0) {
      body += 0.016 * sin(17.0 * since) * exp(-7.0 * since);
    }
  }

  starryCore = mix(BALL_RADIUS, body, smoothstep(1.75, 2.5, age)) + 0.02 * sin(9.0 * (age - 1.7)) * window(age, 1.8, 2.0, 0.1);
}

Marble starryBall(float age) {
  float reach = BALL_RADIUS + 0.03;
  starryCenter = starryWake(age);
  starryBloom = starryStar(age);

  if (age > 1.7 && age < 7.35) {
    starryUnroll(age);

    for (int index = 1; index < STARRY_BEADS; index += 3) {
      float order = float(index);
      reach = max(reach, starryApart(order, age) * mix(0.38 + 0.1 * order, order < 5.0 ? 0.78 : 1.26, starryBloom) + 0.27 - 0.0175 * order);
    }
  }

  return Marble(starryCenter, reach, 1.45);
}

Part starryShape(vec3 point, float age) {
  if (age <= 1.7 || age >= 7.35) {
    return wholeMarble(point);
  }

  vec3 local = point * starryFrame;
  float gap = length(point) - starryCore;
  float nearest = gap;
  float order = 0.0;

  vec2 arm = starryInner.xy;
  vec2 turn = starryInner.zw;

  for (int index = 1; index < STARRY_BEADS; index += 1) {
    float place = float(index);

    if (index == 5) {
      arm = starryOuter.xy;
      turn = starryOuter.zw;
    }

    vec3 bead = vec3(0.38 + 0.1 * place, 0.05 * place - 0.2, 0.26 - 0.0175 * place);

    if (starryBloom > 0.0) {
      bead = mix(bead, index < 5 ? vec3(0.72, 0.28 * arm.y, 0.16) : vec3(1.22, 0.28 * arm.x, 0.12), starryBloom);
    }

    if (age < 3.0 || age > 5.1) {
      bead.xy *= starryApart(place, age);
    }

    float other = length(local - vec3(arm * bead.x, bead.y)) - bead.z;
    gap = smoothMin(gap, other, starryMelt);
    arm = vec2(arm.x * turn.x - arm.y * turn.y, arm.x * turn.y + arm.y * turn.x);

    if (other < nearest) {
      nearest = other;
      order = 0.1 * place;
    }
  }

  float depth = order > 0.0 ? mix(0.26 - 0.175 * order, order < 0.45 ? 0.16 : 0.12, starryBloom) : starryCore;
  vec3 light = mix(BALL_LIGHT, vec3(1.7, 1.25, 0.6), starryBloom);

  if (order > 0.0) {
    light = mix(vec3(1.0, 0.62, 0.12), vec3(0.2, 0.95, 0.7), smoothstep(0.0, 0.6, order));
    light = mix(light, vec3(0.1, 0.32, 1.0), smoothstep(0.5, 1.0, order));
  }

  return Part(gap, depth, 0.0, mix(vec3(1.0), light, order > 0.0 ? 0.45 : 0.0), light * (order > 0.0 ? min(1.1 / depth, 10.0) : 1.0));
}

float starryHeight(vec2 spot) {
  float away = length(spot - vec2(0.0, -12.0));
  float village = (0.5 * sin(spot.x * 0.23 + 1.0) * sin(spot.y * 0.19 + 0.4) - 2.7) * smoothstep(-2.0, -12.0, spot.y) - 0.35;

  if (away < 24.0) {
    return village;
  }

  float hills = 7.2 + 2.2 * sin(spot.x * 0.105 + 0.9 + 0.05 * spot.y) + 1.2 * sin(spot.x * 0.21 - spot.y * 0.17);
  float peaks = 2.6 * smoothstep(43.0, 52.0, away) * (0.6 + sin(spot.x * 0.12 + 2.1) * sin(spot.x * 0.29 + 0.8));

  return village + smoothstep(24.0, 52.0, away) * hills + peaks;
}

vec2 starryChart(vec3 point) {
  vec2 side = point.xy - STARRY_AXIS;
  vec3 front = normalize(vec3(side, max(point.z, STARRY_GATE) - STARRY_DOME.z));
  vec3 back = normalize(vec3(side, min(point.z, STARRY_EXIT) - STARRY_DEEP.z));
  float outer =
    log(length(front.xy) / (1.0 - front.z) * 2.0 * STARRY_DOME.w / STARRY_TUNNEL) * smoothstep(-9.0, 0.0, point.z - STARRY_GATE);
  float inner = log(length(back.xy) / (1.0 + back.z) * 2.0 * STARRY_DEEP.w / STARRY_TUNNEL) * smoothstep(9.0, 0.0, point.z - STARRY_EXIT);

  return vec2(atan(side.y, side.x), outer - inner + (clamp(point.z, STARRY_EXIT, STARRY_GATE) - STARRY_GATE) / STARRY_TUNNEL);
}

float starryArms(vec2 chart, float age) {
  return 3.0 * (chart.x - chart.y / STARRY_PITCH) - 1.6 * age;
}

float starryVault(vec3 point) {
  float dome = length(point - STARRY_DOME.xyz) - STARRY_DOME.w;
  float deep = length(point - STARRY_DEEP.xyz) - STARRY_DEEP.w;
  float tube = max(length(point.xy - STARRY_AXIS) - STARRY_TUNNEL, abs(point.z - 0.5 * (STARRY_GATE + STARRY_EXIT)) - 20.0);

  return -smoothMin(smoothMin(dome, tube, 10.0), deep, 10.0);
}

float starryShell(vec3 point, float age) {
  float gap = starryVault(point);

  if (gap > 2.0) {
    return gap - 1.4;
  }

  vec2 chart = starryChart(point);
  float band = 0.5 + 0.5 * sin(starryArms(chart, age));
  float strength = 1.0 - smoothstep(0.8, 1.4, chart.y);

  return gap - 1.3 * band * band * strength;
}

float starryHouse(vec3 point, vec3 size, float pitch) {
  float slope = 1.0 / sqrt(1.0 + pitch * pitch);
  float roof = (point.y - size.y - (size.x - abs(point.x)) * pitch) * slope;
  vec2 outside = abs(point.xz) - size.xz;
  float body = max(max(outside.x, outside.y), roof);
  float slab = max(abs(roof - 0.06) - 0.09, max(outside.x - 0.28, outside.y - 0.22));
  starryKind = slab < body ? STARRY_ROOF : STARRY_WALL;

  return min(body, slab);
}

float starryVillage(vec3 point, float ground) {
  const float SPACING = 5.6;
  vec2 cell = floor(point.xz / SPACING);
  vec2 middle = (cell + 0.5) * SPACING;
  vec2 local = point.xz - middle;
  vec2 course = mix(vec2(-1.0), vec2(1.0), step(0.0, starryHeading.xz)) * max(abs(starryHeading.xz), 0.0001);
  vec2 exits = (0.5 * SPACING * sign(course) - local) / course;
  float border = min(exits.x, exits.y) + 0.12;
  vec3 chance = hash3(cell + 7.0);
  vec2 aside = abs(middle - vec2(8.0, -23.5));
  bool free =
    distance(middle, STARRY_CHURCH) < 4.6 || distance(middle, STARRY_CYPRESS_FOOT) < 6.0 || distance(middle, vec2(-14.0, -24.0)) < 7.5;

  if (free || middle.y > -7.0) {
    return border;
  }

  local -= (chance.xy - 0.5) * 0.8;
  starryTag = vec3(point.xz - local, chance.x);

  if (aside.x < 17.0 && aside.y < 15.5 && chance.y < 0.8) {
    vec3 size = vec3(1.1 + 0.4 * chance.x, 1.6 + 0.9 * chance.z, 1.3 + 0.4 * chance.y);
    vec2 turn = normalize(vec2(1.0, chance.z * 1.1 - 0.55));
    vec3 spot = vec3(dot(local, turn), ground, dot(local, vec2(-turn.y, turn.x)));
    spot.x += (chance.x - 0.5) * 0.12 * ground;
    spot.y -= 0.035 * spot.z * spot.z;

    return min(starryHouse(spot, size, 0.75 + 0.35 * chance.x), border);
  }

  if (chance.x < mix(0.25, 0.95, 0.5 + 0.5 * sin(cell.x * 0.9 + 2.0 * sin(cell.y * 0.7)))) {
    return border;
  }

  float size = 0.75 + 1.05 * chance.y * chance.y;
  vec3 spot = vec3(local.x * (0.8 + 0.4 * chance.z), (ground - size) * (1.25 - 0.55 * chance.z), local.y);
  float lumps = 0.22 * sin(4.0 * spot.x + 9.0 * chance.x) * sin(3.6 * spot.y + chance.y) * sin(4.0 * spot.z);
  starryKind = STARRY_TREE;

  return min((length(spot) - size + lumps) * 0.7, border);
}

float starryChurch(vec3 point) {
  vec3 local = vec3(point.x - STARRY_CHURCH.x, point.y, point.z - STARRY_CHURCH.y);
  float nave = starryHouse(local - vec3(0.4, -3.0, -2.6), vec3(1.6, 3.2, 2.8), 1.0);
  float kind = starryKind;
  local.x += 0.12 * sin(local.y * 0.55);
  float side = max(abs(local.x), abs(local.z));
  float tower = max(side - 0.85, local.y - 4.6);
  float spire = max((side - 1.02 * (10.4 - local.y) / 5.8) * 0.984, 4.5 - local.y);
  float gap = min(nave, min(tower, spire));
  starryTag = vec3(STARRY_CHURCH, 0.31);
  starryKind = spire < min(tower, nave) ? STARRY_ROOF : tower < nave ? STARRY_WALL : kind;

  return gap;
}

float starryFlame(vec3 point, vec2 foot, float height, float age) {
  point.y += 3.2;
  float part = saturate(point.y / height);
  vec2 local = point.xz - foot - vec2(0.7 * sin(point.y * 0.32 + 0.9 * age), 0.4 * cos(point.y * 0.27 + 0.7 * age)) * part;
  float reach = length(local);
  float around = atan(local.y, local.x);
  float profile = 0.158 * height * sqrt(part + 0.03) * pow(1.0 - part, 0.72);
  float rising = point.y - 1.3 * age;
  float tongues =
    0.17 * sin(3.0 * around + 0.55 * rising) + 0.13 * sin(5.0 * around - 0.8 * rising + 1.0) + 0.07 * sin(8.0 * around + 1.5 * rising);

  return max((reach - profile * 1.55 * (1.0 + tongues)) * 0.62, point.y - height);
}

float starryLand(vec3 point, float age) {
  float flame = length(point.xz - STARRY_CYPRESS_FOOT) - 4.6;
  float church = length(point.xz - STARRY_CHURCH + vec2(0.0, 1.5)) - 5.5;
  float closing = max(STARRY_STEEP * length(starryHeading.xz) - starryHeading.y, 0.3);
  float gap = (point.y - 3.2 - 12.0 * smoothstep(20.0, 48.0, length(point.xz - vec2(0.0, -12.0)))) / closing;
  float kind = STARRY_GROUND;
  vec3 tag = vec3(0.0);

  if (gap < 0.8) {
    float ground = point.y - starryHeight(point.xz);
    float village = ground > 5.0 ? (ground - 4.4) / closing : starryVillage(point, ground);
    gap = ground / closing;

    if (village < gap) {
      gap = village;
      kind = starryKind;
      tag = starryTag;
    }
  }

  if (church < 0.8) {
    church = point.y > 11.0 ? point.y - 10.0 : starryChurch(point);
  }

  if (church < gap) {
    gap = church;
    kind = starryKind;
    tag = starryTag;
  }

  if (flame < 0.8) {
    flame = starryFlame(point, STARRY_CYPRESS_FOOT, 24.0, age);
  }

  if (flame < gap) {
    gap = flame;
    kind = STARRY_CYPRESS;
    tag = vec3(STARRY_CYPRESS_FOOT, 0.5);
  }

  starryKind = kind;
  starryTag = tag;

  return gap;
}

vec3 starrySwirl(vec3 flow, vec2 spot, vec2 middle, float radius) {
  vec2 away = spot - middle;
  float reach = dot(away, away);
  float near = exp(-reach / (1.8 * radius * radius)) * step(reach, 9.0 * radius * radius);

  return mix(flow, vec3(vec2(-away.y, away.x) / (sqrt(reach) + 0.1), 0.9), near);
}

vec3 starryFlow(float kind, vec2 chart, vec3 slope, vec2 star, float age) {
  if (kind == STARRY_GROUND) {
    vec2 heading = vec2(1.0 + 2.0 * slope.y, -2.4 * slope.x + 0.3 * sin(0.4 * chart.x + 0.3 * chart.y));
    float height = dot(slope, vec3(chart, 1.0));

    return vec3(normalize(heading), sin(1.1 * chart.y + 2.4 * height + 0.8 * sin(0.33 * chart.x)));
  }

  if (kind == STARRY_CYPRESS || kind == STARRY_TREE) {
    float wave = sin(3.0 * chart.x + 1.43 * chart.y - 0.7 * age);

    return vec3(normalize(vec2(-0.5 * wave, 1.0)), wave);
  }

  if (kind != STARRY_SKY) {
    return vec3(0.0, 1.0, 0.0);
  }

  float arms = sin(starryArms(chart, age));
  vec2 swirl = normalize(vec2(1.0, STARRY_PITCH));

  if (chart.y < 0.0) {
    float aside = chart.y - star.x;
    float near = star.y * exp(-square(aside / 0.55));

    return vec3(normalize(mix(swirl, normalize(vec2(1.0, -3.0 * aside)), near)), arms + near * (1.0 - arms));
  }

  vec2 radial = vec2(cos(chart.x), sin(chart.x));
  vec2 tangent = vec2(-radial.y, radial.x);
  vec2 spot = STARRY_TUNNEL * exp(chart.y) * radial;
  float main = 1.0 - smoothstep(17.0, 31.0, length(spot));
  float wave = 0.45 * cos(0.085 * spot.x + 0.7) + 0.2 * cos(0.19 * spot.x - 0.05 * spot.y);
  float stream = spot.y - 5.3 * sin(0.085 * spot.x + 0.7) - 1.05 * sin(0.19 * spot.x);
  vec2 heading = mix(normalize(vec2(1.0, wave)), swirl.x * tangent + swirl.y * radial, main);
  float tone = mix(sin(0.62 * stream - 0.5 * age), arms, main);
  vec2 second = spot - vec2(30.0, -9.0);
  float reach = length(second);
  float weight = 1.0 - smoothstep(6.0, 14.0, reach);
  vec2 whirl = vec2(-second.y, second.x) * 0.94 + second * 0.34;
  heading = mix(heading, whirl / max(reach, 0.1), weight);
  tone = mix(tone, sin(2.0 * atan(second.y, second.x) - 5.5 * log(max(reach, 0.3)) - 1.8 * age), weight);
  // the swirls around the stars, a loop over an array of them breaks blocks of the picture on a busy Apple GPU
  vec3 flow = vec3(heading, tone);
  flow = starrySwirl(flow, spot, vec2(-19.7, -11.9), 5.4);
  flow = starrySwirl(flow, spot, vec2(-39.5, 17.9), 6.3);
  flow = starrySwirl(flow, spot, vec2(-19.9, 21.4), 5.2);
  flow = starrySwirl(flow, spot, vec2(2.9, 27.8), 4.8);
  flow = starrySwirl(flow, spot, vec2(-52.7, -2.3), 5.3);
  flow = starrySwirl(flow, spot, vec2(18.0, 29.0), 4.3);
  flow = starrySwirl(flow, spot, vec2(55.2, -1.9), 6.1);
  flow = starrySwirl(flow, spot, vec2(26.9, 10.5), 7.4);
  heading = normalize(flow.xy + 0.001);

  return vec3(dot(heading, tangent), dot(heading, radial), flow.z);
}

vec3 starryChance(vec2 slot, float scale, float period) {
  return hash3(vec2(mod(slot.x, period * scale), slot.y) + 31.7 * log2(scale));
}

StarryStroke starryStroke(vec2 chart, vec2 heading, vec2 bend, vec2 slot, vec3 chance, float scale, float rank, float age) {
  vec3 other = fract(chance.zxy * 57.3 + chance.xyz * 13.1);
  float life = fract(other.x + 0.24 * age);
  vec2 offset = chart * scale - slot - 0.5 - mix(0.6, 0.88, saturate(rank)) * (chance.xy - 0.5) - heading * (life - 0.5) * 0.42;
  float turn = (other.y - 0.5) * 0.4 - 0.5 * dot(offset, bend) / scale;
  vec2 along = normalize(heading + vec2(-heading.y, heading.x) * turn);
  float grown = 0.25 + 0.75 * saturate(5.0 * life) * saturate(5.0 - 5.0 * life);
  vec2 size = vec2(
    (mix(0.6, 0.9, other.z) + 0.12 * (1.0 - saturate(rank))) * grown,
    mix(0.17, 0.26, other.y) + 0.2 * (1.0 - saturate(rank - 0.15))
  );
  vec2 spot = vec2(dot(offset, along), dot(offset, vec2(-along.y, along.x))) / size;

  return StarryStroke(0.62 * chance.z + 0.3 * rank, spot, size, along, offset / scale, chance, other);
}

StarryPaint starryPaint(vec2 chart, vec2 heading, vec2 bend, vec3 field, float level, float period, vec2 light, float blur, float age) {
  vec4 first = vec4(0.15, 0.0, 0.0, -1.0);
  vec4 second = first;
  float shade = 0.15;
  float coarse = floor(level);
  vec2 axis = abs(heading.x) > abs(heading.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);

  for (int layer = 0; layer < 3; layer += 1) {
    float rank = float(layer) - level + coarse;
    float scale = exp2(coarse + float(layer));
    float presence = saturate(2.5 * rank + 2.0) * saturate(3.4 - 2.0 * rank) * (1.0 - smoothstep(0.1, 0.24, blur * scale));

    if (presence < 0.03) {
      continue;
    }

    float density = mix(1.0, 0.45, saturate(0.5 * rank));
    vec2 place = chart * scale;
    vec2 spread = vec2(dot(place, axis), dot(place, axis.yx));
    float tilt = dot(heading, axis.yx) / dot(heading, axis);

    for (int index = 0; index < 6; index += 1) {
      float column = floor(spread.x) + float(index >> 1) - 1.0;
      float row = floor(spread.y + tilt * (column + 0.5 - spread.x) - 0.5) + float(index & 1);
      vec2 slot = column * axis + row * axis.yx;
      vec3 chance = starryChance(slot, scale, period);

      if (fract(chance.z * 57.3 + chance.x * 13.1) > density) {
        continue;
      }

      StarryStroke stroke = starryStroke(chart, heading, bend, slot, chance, scale, rank, age);
      vec2 aside = stroke.spot + vec2(dot(light, stroke.along), dot(light, vec2(-stroke.along.y, stroke.along.x))) * 0.13 / stroke.size;
      vec2 tapers = vec2(stroke.spot.x * stroke.spot.x, aside.x * aside.x);
      vec2 edges = clamp((1.0 - tapers * tapers * tapers - vec2(stroke.spot.y * stroke.spot.y, aside.y * aside.y)) / 0.42, 0.0, 1.0);
      vec2 heights = stroke.order - 1.6 * (1.0 - presence) - 1.7 + 2.5 * edges * edges * (3.0 - 2.0 * edges);
      shade = max(shade, heights.y);

      if (heights.x > first.x) {
        second = first;
        first = vec4(heights.x, slot, float(layer));
      } else if (heights.x > second.x) {
        second = vec4(heights.x, slot, float(layer));
      }
    }
  }

  StarryPaint paint = StarryPaint(vec2(0.0), 0.47, field.x, 0.0, 0.0, 0.0, 0.0);
  float top = 0.15;
  float below = -1.0;

  for (int index = 0; index < 2; index += 1) {
    vec4 found = index == 0 ? first : second;

    if (found.w < 0.0) {
      continue;
    }

    float scale = exp2(coarse + found.w);
    float rank = found.w - level + coarse;
    float presence = saturate(2.5 * rank + 2.0) * saturate(3.4 - 2.0 * rank) * (1.0 - smoothstep(0.1, 0.24, blur * scale));
    StarryStroke stroke = starryStroke(chart, heading, bend, found.yz, starryChance(found.yz, scale, period), scale, rank, age);
    vec2 spot = stroke.spot;
    float taper = spot.x * spot.x;
    float drift = 0.5 * sin(2.3 * spot.x + 9.0 * stroke.chance.x);
    float warp = 5.0 * spot.y + TAU * stroke.chance.x;
    vec3 rate = vec3(8.0, 15.0, 29.0) * (0.75 + 0.5 * stroke.chance.z);
    vec3 phase = spot.y * rate + TAU * stroke.other + vec3(1.3, 1.0, 0.7) * sin(warp) + drift;
    vec3 keen = vec3(0.4, 0.35, 0.3) * (1.0 - smoothstep(vec3(0.12), vec3(0.4), blur * scale / (TAU * stroke.size.y) * rate));
    vec3 comb = cos(phase) * (rate + vec3(6.5, 5.0, 3.5) * cos(warp));
    float groove = dot(sin(phase), keen);
    float dry = smoothstep(-0.2, 1.0, spot.x);
    float edge = 1.0 - taper * taper * taper - spot.y * spot.y + 0.55 * (groove - 0.25) * dry;
    float climb = saturate(edge / 0.4);
    float lift = climb * climb * (3.0 - 2.0 * climb);
    float ridge = exp(-square((edge - 0.3) / 0.16));
    float body = 0.72 + 0.22 * groove;
    float steep = 15.0 * climb * (1.0 - climb) * body - 25.0 * (edge - 0.3) * ridge;
    float fringe = dot(comb, keen);
    vec2 change = vec2(-6.0 * taper * taper * spot.x, -2.0 * spot.y + 0.55 * dry * fringe) * steep;
    change.y += 0.22 * lift * fringe;
    float height = stroke.order - 1.6 * (1.0 - presence) + lift * body + 0.32 * ridge - 1.7 * (1.0 - lift);

    if (height > top) {
      below = top;
      top = height;
      paint.slope = stroke.along * change.x / stroke.size.x + vec2(-stroke.along.y, stroke.along.x) * change.y / stroke.size.y;
      paint.tone = fract(stroke.chance.z * 7.7 + stroke.chance.x);
      paint.field = field.x - dot(stroke.offset, field.yz);
      paint.streak = groove;
      paint.cover = lift;
    } else {
      below = max(below, height);
    }
  }

  paint.cover = max(paint.cover, smoothstep(0.15, 0.4, below));
  paint.crevice = exp(-8.0 * (top - max(below, 0.15))) * step(0.151, top);
  paint.shadow = smoothstep(0.05, 0.5, shade - top);

  return paint;
}

vec3 starryPalette(float value) {
  vec3 color = mix(vec3(0.005, 0.014, 0.07), vec3(0.014, 0.045, 0.3), smoothstep(0.0, 0.2, value));
  color = mix(color, vec3(0.025, 0.13, 0.58), smoothstep(0.2, 0.4, value));
  color = mix(color, vec3(0.08, 0.35, 0.78), smoothstep(0.42, 0.58, value));
  color = mix(color, vec3(0.42, 0.7, 0.82), smoothstep(0.6, 0.74, value));

  return mix(color, vec3(0.98, 0.94, 0.7), smoothstep(0.78, 0.95, value));
}

vec4 starryRings(vec2 offset, float radius, float seed, float blur, float age) {
  bool moon = seed == 14.0;
  bool gate = seed == 15.0;
  float reach = length(offset) / radius;
  float around = atan(offset.y, offset.x);
  float lane = (moon ? 10.0 : gate ? 11.0 : 7.0) * (reach + 0.025 * sin(3.0 * around + 5.0 * seed + 0.7 * age));
  float ring = floor(lane);
  float count = floor(3.0 + (moon || gate ? 1.9 : 2.3) * ring);
  float turn = (around + age * (0.8 - 0.06 * ring) + 2.4 * seed * ring + ring * ring) / TAU * count;
  float slot = floor(turn);
  vec3 chance = hash3(vec2(mod(slot, count), ring + 19.0 * seed));
  vec2 spot =
    (vec2(turn - slot, lane - ring) * 2.0 - 1.0 + (chance.xy - 0.5) * vec2(0.24, 0.44)) /
    vec2(0.72 + 0.26 * chance.y, 0.6 + 0.36 * chance.z);
  float groove = 0.6 * sin(spot.y * 8.0 + 20.0 * chance.x) + 0.4 * sin(spot.y * 17.0 + 30.0 * chance.y + spot.x);
  float edge = 1.0 - square(spot.x * spot.x) - spot.y * spot.y + 0.3 * groove * spot.x * spot.x;
  float alpha = smoothstep(0.0, 0.25 + 6.0 * blur / radius, edge);
  alpha *= step(0.9 * chance.z + 0.1, 1.6 - reach) * (1.0 - smoothstep(0.92, 1.0, reach));
  vec2 outward = offset / (length(offset) + 0.001);
  float fine = 1.0 - smoothstep(0.003, 0.02, blur / radius);
  float steep =
    -2.2 * spot.y * (1.0 - smoothstep(0.25, 0.75, edge)) +
    fine * (0.6 * cos(spot.y * 8.0 + 20.0 * chance.x) + 0.5 * cos(spot.y * 17.0 + 30.0 * chance.y));
  float lit = max(0.95 - 0.5 * steep * dot(outward, vec2(0.68, 0.73)) + 0.12 * groove, 0.2);
  float warm = hash1(seed + 3.0);
  float shift = reach + 0.24 * (chance.y - 0.5);
  vec3 color = mix(vec3(1.0, 0.93, 0.6), mix(vec3(0.95, 0.95, 0.75), vec3(1.0, 0.66, 0.08), warm), smoothstep(0.1, 0.3, shift));
  color = mix(color, mix(vec3(0.75, 0.88, 0.6), vec3(0.98, 0.8, 0.22), warm), smoothstep(0.34, 0.5, shift));
  color = mix(color, vec3(0.45, 0.76, 0.8), smoothstep(0.55, 0.7, shift));
  color = mix(color, vec3(0.1, 0.38, 0.8), smoothstep(0.72, 0.92, shift));

  if (moon) {
    float disc = length(offset) / radius - 0.27;
    float bite = length(offset / radius - vec2(0.1, 0.05)) - 0.215;
    float crescent = smoothstep(0.012, -0.012, max(disc, -bite));
    color = mix(vec3(1.0, 0.36, 0.03), vec3(1.0, 0.72, 0.16), smoothstep(0.32, 0.46, shift));
    color = mix(color, vec3(0.8, 0.86, 0.5), smoothstep(0.5, 0.64, shift));
    color = mix(color, vec3(0.3, 0.62, 0.8), smoothstep(0.7, 0.9, shift));
    color = mix(color * mix(1.0, lit, smoothstep(0.2, 0.32, reach)) * 1.2, vec3(1.0, 0.7, 0.16) * 4.0, crescent);

    return vec4(color, max(alpha, smoothstep(0.31, 0.27, reach)));
  }

  if (gate) {
    color = mix(vec3(1.0, 0.72, 0.4), vec3(1.0, 0.2, 0.1), smoothstep(0.35, 0.55, shift));
    color = mix(color, vec3(0.62, 0.06, 0.2), smoothstep(0.55, 0.75, shift));
    color = mix(color, vec3(0.12, 0.16, 0.6), smoothstep(0.75, 0.95, shift));

    return vec4(color * lit * (1.0 + 1.5 * exp(-square((reach - 0.36) / 0.12))), alpha * step(4.0, ring) * step(0.36, reach));
  }

  float core = 1.0 - smoothstep(0.12, 0.17, reach + 0.012 * sin(5.0 * around + seed));

  return vec4(color * mix(lit, 1.0, core) * (1.0 + 3.5 * exp(-square(reach / 0.18))), max(alpha, core));
}

vec4 starryTrace(Ray ray, float limit, float age) {
  vec3 ball = starryCenter;
  float bloom = starryBloom;
  bool rough = pixelAngle > 0.003;
  starryHeading = ray.direction;
  float end = min(limit, 300.0);
  float descent = abs(ray.direction.y) < 1e-4 ? 1e-4 : ray.direction.y;
  float advance = abs(ray.direction.z) < 1e-4 ? 1e-4 : ray.direction.z;
  float ceiling = (21.5 - ray.origin.y) / descent;
  float wall = (-70.0 - ray.origin.z) / advance;
  float reach = max(0.02, max(descent < 0.0 ? ceiling : 0.0, advance > 0.0 ? wall : 0.0));
  float leave = min(min(end, 130.0), min(descent > 0.0 ? ceiling : 300.0, advance < 0.0 ? wall : 300.0));
  bool found = false;

  for (int index = 0; index < (rough ? 26 : 72) && reach < leave; index += 1) {
    float gap = starryLand(ray.origin + ray.direction * reach, age);

    if (gap < 0.002 + min(1.5 * footprint(reach), 0.1)) {
      found = true;
      break;
    }

    reach += gap * 0.98;
  }

  if (!found) {
    starryKind = STARRY_SKY;
    reach = 0.02;

    for (int index = 0; index < 48 && reach < end; index += 1) {
      float gap = starryShell(ray.origin + ray.direction * reach, age);

      if (gap < 0.01 + 0.8 * footprint(reach)) {
        found = true;
        break;
      }

      reach += gap;
    }
  }

  float kind = starryKind;
  vec3 tag = starryTag;
  found = found || limit >= FAR;
  reach = min(reach, end);
  vec3 total = vec3(0.0);
  float clear = 1.0;

  for (int index = 0; index < STARRY_STARS + 2; index += 1) {
    vec4 star = index < STARRY_STARS ? STARRY_LIGHTS[index] : index == STARRY_STARS ? vec4(STARRY_MOON, 9.5) : vec4(STARRY_DOOR, 7.5);
    float seed = float(index);
    vec3 toStar = star.xyz - ray.origin;
    float middle = dot(toStar, ray.direction);
    float away = dot(toStar, toStar);
    float aside = (away - middle * middle) / (star.w * star.w);

    if (middle < 0.0 || aside > 1.7 || middle > reach + star.w) {
      continue;
    }

    float far = sqrt(away);
    vec3 axis = toStar / far;
    float plane = away / max(middle, 0.05 * far);

    if (index > STARRY_STARS) {
      axis = starryLeaving() / DOOR_SPEED;
      plane = (dot(toStar, axis) - 0.5) / max(dot(ray.direction, axis), 0.05);
    }

    vec3 spot = ray.direction * plane - toStar;

    if (middle > 0.1 * far && plane < reach && dot(spot, spot) < star.w * star.w) {
      vec3 right = normalize(vec3(-axis.z, 0.0, axis.x));
      vec4 rings = starryRings(vec2(dot(spot, right), dot(spot, cross(right, axis))), star.w, seed, footprint(plane), age);
      rings.a *= smoothstep(1.0, 4.0, far);
      total += clear * rings.rgb * rings.a;
      clear *= 1.0 - rings.a;
    }

    if (index <= STARRY_STARS) {
      total += clear * vec3(1.0, 0.8, 0.38) * (0.16 * max(exp(-4.0 * sqrt(aside)) - 0.0055, 0.0) + 0.5 * exp(-25.0 * aside));
    }
  }

  if (!found) {
    return vec4(total, clear);
  }

  sceneReach = reach;
  vec3 point = ray.origin + ray.direction * reach;
  vec3 normal = vec3(0.0);

  if (kind == STARRY_GROUND) {
    float height = starryHeight(point.xz);
    normal = vec3(height - starryHeight(point.xz + vec2(0.05, 0.0)), 0.05, height - starryHeight(point.xz + vec2(0.0, 0.05)));
  } else {
    for (int index = 0; index < 4; index += 1) {
      vec3 corner = vec3(index == 0 || index == 3 ? 1.0 : -1.0, index < 2 ? -1.0 : 1.0, index == 0 || index == 2 ? -1.0 : 1.0);
      normal += corner * (kind == STARRY_SKY ? starryVault(point + corner * 0.05) : starryLand(point + corner * 0.01, age));
    }
  }

  normal = normalize(normal);
  vec3 tangent = vec3(0.0);
  vec2 chart = vec2(0.0);
  float stroke = 1.0;
  float extent = 1.0;

  if (kind == STARRY_SKY) {
    vec2 side = point.xy - STARRY_AXIS;
    chart = starryChart(point);
    extent = length(side);
    tangent = vec3(-side.y, side.x, 0.0) / extent;
    stroke = mix(1.5, 3.0, smoothstep(0.0, 1.0, chart.y));
  } else if (kind == STARRY_CYPRESS || kind == STARRY_TREE) {
    vec2 side = point.xz - tag.xy;
    extent = kind == STARRY_CYPRESS ? 2.6 : 1.2;
    chart = vec2(atan(side.y, side.x), point.y / extent);
    tangent = normalize(vec3(-side.y, 0.0, side.x));
    stroke = kind == STARRY_CYPRESS ? 0.95 : 0.5;
  } else if (kind == STARRY_GROUND) {
    chart = point.xz;
    tangent = vec3(1.0, 0.0, 0.0);
    stroke = 1.25;
  } else {
    tangent = normalize(vec3(normal.z, 0.0, -normal.x) + vec3(0.0001, 0.0, 0.0));
    stroke = kind == STARRY_ROOF ? 0.62 : 0.55;
  }

  tangent = normalize(tangent - normal * dot(tangent, normal));
  vec3 rising = cross(tangent, normal);

  if (kind == STARRY_WALL || kind == STARRY_ROOF) {
    chart = vec2(dot(point, tangent), dot(point, rising));
  }

  bool polar = kind == STARRY_SKY || kind == STARRY_CYPRESS || kind == STARRY_TREE;
  float nudge = polar ? 0.03 : 0.2;
  vec3 slope = vec3(-normal.xz / max(normal.y, 0.2), 0.0);
  slope.z = point.y - dot(slope.xy, point.xz);
  vec2 star = vec2((ball.z - STARRY_GATE) / STARRY_TUNNEL, bloom);
  vec3 flow = starryFlow(kind, chart, slope, star, age);
  vec3 flowAcross = flow;
  vec3 flowAlong = flow;

  if (!rough) {
    flowAcross = starryFlow(kind, chart + vec2(nudge, 0.0), slope, star, age);
    flowAlong = starryFlow(kind, chart + vec2(0.0, nudge), slope, star, age);
  }

  vec2 quarter = vec2(-flow.y, flow.x);
  float grid = polar ? STARRY_TURN / TAU : 1.0;
  float metres = polar ? extent / grid : 1.0;
  vec2 bend = vec2(dot(quarter, flowAcross.xy), dot(quarter, flowAlong.xy)) / (nudge * grid);
  vec3 field = vec3(flow.z, vec2(flowAcross.z, flowAlong.z) - flow.z);
  field.yz /= nudge * grid;

  if (kind == STARRY_SKY) {
    vec2 swell = (0.65 + 0.65 * flow.z) * field.yz / metres * (1.0 - smoothstep(1.4, 2.6, chart.y));
    normal = normalize(normal - swell.x * tangent - swell.y * rising);
    tangent = normalize(tangent - normal * dot(tangent, normal));
    rising = cross(tangent, normal);
  }

  vec3 toMoon = normalize(STARRY_MOON - point);
  vec3 side = kind == STARRY_SKY ? normalize(vec3(0.62, 0.7, 0.35)) : toMoon;
  vec2 lean = vec2(dot(side, tangent), dot(side, rising));
  lean /= length(lean) + 0.05;
  float blur = footprint(reach) / metres / max(0.35, -dot(normal, ray.direction));
  float level = max(min(log2(metres / stroke), log2(0.075 / blur)), polar ? -2.0 : -5.0);
  StarryPaint paint = starryPaint(chart * grid, flow.xy, bend, field, level, polar ? STARRY_TURN : 4096.0, lean, blur, age);
  vec3 relief = normalize(normal - 0.12 * (paint.slope.x * tangent + paint.slope.y * rising));
  float tone = clamp(paint.field, -1.0, 1.0);
  float chance = paint.tone;
  float hue = fract(chance * 9.7);
  vec3 color = vec3(0.0);
  vec3 glow = vec3(0.0);

  if (kind == STARRY_SKY) {
    color = starryPalette(0.46 + 0.36 * tone + 0.32 * (chance - 0.5) + 0.07 * paint.streak);
    color = mix(color, vec3(0.95, 0.72, 0.2), step(0.9, hue) * smoothstep(0.0, 0.6, tone));
    color = mix(color, vec3(0.05, 0.4, 0.36), step(hue, 0.07) * 0.8);
  } else if (kind == STARRY_GROUND) {
    float away = smoothstep(26.0, 46.0, length(point.xz - vec2(0.0, -12.0)));
    vec3 field = mix(vec3(0.035, 0.12, 0.08), vec3(0.2, 0.28, 0.09), smoothstep(0.3, 0.8, chance + 0.3 * tone));
    field = mix(field, vec3(0.55, 0.42, 0.1), step(0.86, hue));
    field = mix(field, vec3(0.03, 0.1, 0.3), step(hue, 0.22));
    color = mix(field, starryPalette(0.27 + 0.2 * tone + 0.38 * (chance - 0.5)), away);
  } else if (kind == STARRY_CYPRESS) {
    color = mix(vec3(0.018, 0.075, 0.06), vec3(0.11, 0.27, 0.09), smoothstep(0.2, 0.8, chance + 0.3 * tone));
    color = mix(color, vec3(0.34, 0.24, 0.06), step(0.88, hue));
    color = mix(color, vec3(0.03, 0.09, 0.26), step(hue, 0.14));
  } else if (kind == STARRY_TREE) {
    color = mix(vec3(0.02, 0.08, 0.06), vec3(0.14, 0.26, 0.12), smoothstep(0.1, 0.9, chance));
    color = mix(color, vec3(0.05, 0.16, 0.36), step(hue, 0.2));
  } else if (kind == STARRY_ROOF) {
    color = mix(vec3(0.03, 0.06, 0.2), vec3(0.12, 0.2, 0.38), chance);
    color = mix(color, vec3(0.36, 0.12, 0.05), step(0.5, tag.z) * step(0.35, hue));
  } else {
    vec3 plaster = tag.z < 0.4 ? vec3(0.2, 0.36, 0.5) : tag.z < 0.7 ? vec3(0.5, 0.42, 0.2) : vec3(0.22, 0.42, 0.34);
    color = mix(vec3(0.05, 0.1, 0.3), plaster, smoothstep(0.1, 0.8, chance));
    vec2 place = vec2(chart.x * 0.55 + 7.0 * tag.z, (point.y - starryHeight(tag.xy)) * 0.55 + 0.02);
    vec2 pane = abs(fract(place) - 0.5) / vec2(0.17, 0.25);
    float frame = max(pane.x, pane.y);
    float lamp = step(0.45, hash1(floor(place) + tag.xy));
    float glass = smoothstep(1.0, 0.86, frame) * smoothstep(0.06, 0.14, min(pane.x, pane.y));
    color = mix(color, vec3(0.02, 0.03, 0.08), smoothstep(1.35, 1.15, frame));
    glow =
      lamp *
      (mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.56, 0.08), chance) * 1.9 * glass +
        color * vec3(1.0, 0.5, 0.1) * 1.2 * exp(-2.0 * max(frame - 1.0, 0.0)));
  }

  vec3 toBall = ball - point;
  float near = dot(toBall, toBall);
  float fresh = 1.1 * exp(-near / mix(8.0, 90.0, bloom));
  color = mix(color, mix(vec3(1.0, 0.42, 0.04), vec3(1.0, 0.8, 0.2), chance), smoothstep(0.0, 0.1, fresh - fract(5.3 * chance)));
  Door exit = starryDoor();
  float ember = kind == STARRY_SKY ? 1.5 * exp(-0.1 * max(length(point - exit.center) - 9.0, 0.0)) - 0.12 : 0.0;
  color = mix(
    color,
    mix(vec3(0.22, 0.02, 0.09), vec3(1.0, 0.36, 0.2), smoothstep(-0.7, 0.9, tone + chance - 0.5)),
    smoothstep(0.0, 0.1, ember - fract(7.9 * chance))
  );
  color *= (0.86 + 0.34 * paint.streak) * (1.0 - 0.32 * paint.crevice);
  vec3 under = color * 0.5;

  if (kind == STARRY_SKY || kind == STARRY_GROUND) {
    under = mix(vec3(0.012, 0.035, 0.17), vec3(0.03, 0.15, 0.4), 0.5 + 0.5 * tone) + 0.12 * color * saturate(fresh + ember);
  }

  float coarse = exp2(floor(level));
  vec2 canvas = TAU * coarse * grid * chart;
  float weave = sin(24.0 * canvas.x) * sin(24.0 * canvas.y) * (1.0 - smoothstep(0.006, 0.016, blur * coarse));
  float wash = sin(2.0 * canvas.x + canvas.y + 1.7 * sin(canvas.y - canvas.x)) * sin(6.0 * canvas.x + 1.3 * sin(2.0 * canvas.y));
  under *= 0.85 + 0.25 * wash + 1.2 * weave * fract(level) * (1.0 - fract(level));
  color = mix(under, color, smoothstep(0.05, 0.5, paint.cover));
  float moon = 1.0;

  if (kind != STARRY_SKY && !rough && reach < 45.0 && dot(normal, toMoon) > -0.15) {
    float along = 0.15;
    starryHeading = toMoon;

    for (int index = 0; index < 7 && moon > 0.02 && along < 18.0; index += 1) {
      float gap = starryLand(point + normal * 0.05 + toMoon * along, age);
      moon = min(moon, 9.0 * gap / along);
      along += clamp(1.3 * gap, 0.12 + 0.3 * along, 5.0);
    }

    moon = saturate(moon);
  }

  float facing = dot(relief, side);
  float plain = dot(normal, side);
  float lit = kind == STARRY_SKY ? 0.62 + 0.9 * (facing - plain) + 0.35 : saturate(facing * 0.9 + 0.1) * moon * 1.5;
  lit = max(lit, 0.0) * (1.0 - 0.6 * paint.shadow);
  vec3 ambient =
    kind == STARRY_SKY
      ? vec3(0.12)
      : vec3(0.3, 0.42, 0.7) * (0.75 + 0.35 * relief.y + 0.7 * square(1.0 + dot(normal, ray.direction))) * (1.0 - 0.4 * paint.shadow);
  toBall /= sqrt(near);
  vec3 warm = 10.0 * ballShine(point, relief, ball) + BALL_LIGHT * bloom * 1.1 * exp(-0.13 * sqrt(near)) * saturate(dot(relief, toBall));
  vec3 door = 12.0 * doorShine(point, relief, exit, MARBLE_COLORS[4]);
  total += clear * color * (STARRY_MOONLIGHT * lit + ambient + warm + door);
  float gleam = specular(relief, -ray.direction, side, 0.34) * (kind == STARRY_SKY ? 0.5 : 0.6 * moon);
  float wet = specular(relief, -ray.direction, toBall, 0.28) / (near + 0.3);
  total += clear * paint.cover * (STARRY_MOONLIGHT * gleam * (1.0 - paint.shadow) * 0.16 + BALL_LIGHT * wet * 0.5);
  total += clear * glow;

  return vec4(total, 0.0);
}
