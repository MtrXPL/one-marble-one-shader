const float CITY_STREET = -355.0;
// the fall passes the crossing of two streets
const vec2 CITY_CROSSING = vec2(0.0, -11.0);
const vec2 CITY_PITCH = vec2(50.0, 54.0);
const float CITY_FLOOR = 4.0;
const float CITY_TIER = 52.0;
// how far balconies and signs stand out from the glass
const float CITY_RELIEF = 2.6;
const float CITY_WALL = 0.45;
const float CITY_FALL_SPEED = 88.0;
const float CITY_HAZE = 0.0034;
// growth of a pixel behind which a ray was bent by glass and small things no longer count
const float CITY_BENT = 0.012;
const int CITY_STEPS = 60;
const int CITY_ECHO_STEPS = 18;
const int CITY_BENT_STEPS = 11;
const int CITY_HUE_COUNT = 6;
const vec3 CITY_HUES[CITY_HUE_COUNT] = vec3[](
  vec3(1.0, 0.04, 0.5), vec3(0.02, 0.62, 1.0), vec3(1.0, 0.36, 0.04), vec3(0.4, 1.0, 0.07), vec3(0.42, 0.1, 1.0), vec3(1.0, 0.08, 0.06)
);
const int CITY_DROP_COUNT = 12;
const float CITY_SIZES[CITY_DROP_COUNT] = float[](0.25, 0.17, 0.2, 0.22, 0.15, 0.24, 0.23, 0.18, 0.16, 0.26, 0.15, 0.21);
// sine and cosine of the phase of every drop
const vec2 CITY_SWAY[CITY_DROP_COUNT] = vec2[](
  vec2(1.0, 0.0), vec2(-0.74, 0.68), vec2(0.09, -1.0), vec2(0.61, 0.79), vec2(-0.98, -0.17), vec2(0.84, -0.54), vec2(-0.26, 0.97),
  vec2(-0.46, -0.89), vec2(0.94, 0.34), vec2(-0.93, 0.37), vec2(0.42, -0.91), vec2(0.3, 0.95)
);
// directions of the drops in the single ring and in the ring in the ring, every third one belongs to the inner ring
const vec4 CITY_RINGS[CITY_DROP_COUNT] = vec4[](
  vec4(1.0, 0.0, 1.0, 0.0), vec4(0.866, 0.5, 0.9239, 0.3827), vec4(0.5, 0.866, 0.3827, 0.9239), vec4(0.0, 1.0, 0.0, 1.0),
  vec4(-0.5, 0.866, -0.3827, 0.9239), vec4(-0.866, 0.5, -0.9239, 0.3827), vec4(-1.0, 0.0, -1.0, 0.0), vec4(-0.866, -0.5, -0.9239, -0.3827),
  vec4(-0.5, -0.866, -0.3827, -0.9239), vec4(0.0, -1.0, 0.0, -1.0), vec4(0.5, -0.866, 0.3827, -0.9239), vec4(0.866, -0.5, 0.9239, -0.3827)
);
// directions along the chain
const vec2 CITY_CHAIN[CITY_DROP_COUNT] = vec2[](
  vec2(1.0, 0.0), vec2(0.6216, 0.7833), vec2(-0.2272, 0.9738), vec2(-0.9041, 0.4274), vec2(-0.8968, -0.4425), vec2(-0.2108, -0.9775),
  vec2(0.6347, -0.7728), vec2(0.9999, 0.0168), vec2(0.6084, 0.7937), vec2(-0.2435, 0.9699), vec2(-0.9111, 0.4121), vec2(-0.8892, -0.4575)
);
// lean of the chain, metres to the side for a metre of height
const vec2 CITY_TILT = vec2(-0.3, 0.5);
// half of the space around the marble in which the places of the drops are stored
const float CITY_SPREAD = 3.6;
const int CITY_BRIDGE_COUNT = 6;
// height, place along the street, half width, direction of the span
const vec4 CITY_BRIDGES[CITY_BRIDGE_COUNT] = vec4[](
  vec4(-46.0, 13.0, 2.6, 0.0), vec4(-112.0, -6.5, 1.8, 1.0), vec4(-150.0, 12.0, 2.4, 0.0), vec4(-207.0, 6.5, 1.8, 0.0),
  vec4(-236.0, -12.5, 2.6, 1.0), vec4(-300.0, -13.0, 3.0, 0.0)
);

const int CITY_LANES = 8;
const float CITY_FLOWER = -174.0;
const float CITY_KOI = -257.0;
// heights of the two low decks of cloud
const vec2 CITY_CLOUDS = vec2(-86.0, -266.0);

const int CITY_NOTHING = 0;
const int CITY_CONCRETE = 1;
const int CITY_METAL = 2;
const int CITY_GLASS = 3;
const int CITY_BLADE = 4;
const int CITY_SCREEN = 5;
const int CITY_TUBE = 6;
const int CITY_ROOF = 7;
const int CITY_MAST = 8;
const int CITY_COARSE = 9;
const int CITY_BRIDGE = 10;
const int CITY_GROUND = 11;
const int CITY_CAR = 12;

struct CityHit {
  float reach;
  int type;
  // in the space of the facade, along, up, outward
  vec3 normal;
  vec3 spot;
  vec3 course;
  vec2 cell;
  // width of a facade cell and half length of the facade
  vec2 size;
  float seed;
  float level;
  // which way the facade looks, 1 and -1 along x, 2 and -2 along z
  float side;
};

struct CitySurface {
  // light that leaves the surface by itself
  vec3 glow;
  // colour that takes part in the diffuse light
  vec3 paint;
  vec3 normal;
  // strength of the reflection of the city and how blurred it is
  float gloss;
  float rough;
};

struct CitySign {
  // 0 for none, 1 for a blade across the wall, 2 for a screen on the wall
  int type;
  // first and last floor
  vec2 span;
  vec3 hue;
  float seed;
};

#define cityCenter stateA.xyz
// stretch along the fall
#define cityStretch stateA.w
#define cityGlow stateB.xyz
// radius of the ball that is whole before the burst and grows again at the end
#define cityCore stateB.w
// height of that ball in the chain
#define cityPerch stateC.x
// one when the places of the drops are known for the current ray
#define cityReady stateC.y
// radius and half height of the leaning cylinder that holds all drops
#define cityBounds stateC.zw
// the threads of light between the drops: outer and inner radius, turn, strength
#define cityRing stateD
// two drops in each, x and z as whole numbers with height and size behind the point
#define cityDropsA stateE
#define cityDropsB stateF
#define cityDropsC stateG
#define cityDropsD stateH
#define cityDropsE stateI
#define cityDropsF stateJ

float citySum(float start, float end, float age) {
  float part = saturate((age - start) / (end - start));

  return (end - start) * part * part * part * (1.0 - 0.5 * part) + max(age - end, 0.0);
}

float cityHeight(float age) {
  return 1.8 - CITY_FALL_SPEED * (citySum(0.75, 3.25, age) - citySum(4.5, 7.3, age)) - DOOR_SPEED * citySum(6.4, 7.4, age);
}

mat3 cityTurn(float age) {
  float pitch = 0.5 * PI * smoothstep(0.55, 1.65, age) - 0.2 * window(age, 2.3, 2.9, 0.7) - 0.3 * window(age, 5.0, 5.7, 0.8);
  float spin = 0.5 * PI * smoothstep(1.0, 7.5, age);

  return rotation3(vec3(0.0, 1.0, 0.0), spin) * rotation3(vec3(1.0, 0.0, 0.0), -pitch);
}

Door cityDoor() {
  return Door(vec3(0.0, cityHeight(8.0), -10.4), mat3(vec3(0.0, 0.0, -1.0), vec3(-1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0)));
}

Camera cityCamera(float age) {
  float across = 2.6 * window(age, 2.6, 2.9, 1.2) - 2.2 * window(age, 5.0, 5.3, 1.3);
  float ahead = -8.0 * (age - citySum(0.6, 2.0, age)) + 2.2 * window(age, 4.6, 5.2, 1.4);
  float focal = FOCAL - 0.4 * window(age, 2.0, 5.6, 1.4);

  return Camera(vec3(across, cityHeight(age), ahead), cityTurn(age), focal);
}

float cityPulse(float age) {
  return exp(-3.5 * fract(2.0 * age));
}

vec3 cityHue(float slot) {
  return CITY_HUES[int(mod(slot + 60.0, float(CITY_HUE_COUNT)))];
}

vec4 cityFigure(float age) {
  float burst = age < 2.0 ? 0.0 : 1.0 - exp(-4.2 * (age - 2.0)) * cos(5.5 * (age - 2.0));

  return vec4(burst, smoothstep(3.3, 3.95, age), smoothstep(4.35, 5.15, age), 0.9 * (age - 2.0) + 1.2 * smoothstep(3.3, 4.6, age));
}

vec2 cityDrop(int index, vec4 stage, vec4 swing, vec2 spin, vec2 counter, vec2 helix, float age) {
  float slot = float(index);
  bool inner = index % 3 == 0;
  float sway = dot(CITY_SWAY[index], swing.xy);
  vec4 rings = CITY_RINGS[index];
  vec2 chain = CITY_CHAIN[index];
  vec2 turn = inner ? counter : spin;
  vec2 single = vec2(rings.x * spin.x - rings.y * spin.y, rings.x * spin.y + rings.y * spin.x) * (1.4 + 0.14 * sway);
  vec2 pair = vec2(rings.z * turn.x - rings.w * turn.y, rings.z * turn.y + rings.w * turn.x) * (inner ? 0.85 : 1.95);
  chain = vec2(chain.x * helix.x - chain.y * helix.y, chain.x * helix.y + chain.y * helix.x) * (0.5 + 0.08 * sway);
  vec2 place = mix(mix(single, pair, stage.y) * stage.x, chain, stage.z);
  float height = mix(0.25 * dot(CITY_SWAY[index].yx, swing.zw) * stage.x, (5.5 - slot) * 0.5 + 0.06 * sway, stage.z);
  float moment = 6.0 + 0.5 * floor(slot / 4.0) - 0.06 * (3.0 - mod(slot, 4.0));
  float fuse = square(saturate((age - moment + 0.55) / 0.55));
  height = mix(height, cityPerch, fuse);
  place = place * (1.0 - fuse) + CITY_TILT * height * stage.z;
  float size = CITY_SIZES[index] * smoothstep(1.96, 2.12, age) * (1.0 - smoothstep(moment, moment + 0.08, age));
  vec4 spot = clamp(vec4(vec3(place, height) / CITY_SPREAD * 0.5 + 0.5, size), 0.0, 1.0);

  return floor(spot.xy * 4095.0) + 0.999 * spot.zw;
}

void cityScatter(float age) {
  vec4 stage = cityFigure(age);
  vec4 swing = vec4(sin(1.9 * age), cos(1.9 * age), sin(1.3 * age), cos(1.3 * age));
  float back = stage.w - 5.2 * (age - 3.3) * step(3.3, age);
  vec2 spin = vec2(cos(stage.w), sin(stage.w));
  vec2 counter = vec2(cos(back), sin(back));
  cityReady = 1.0;

  for (int index = 0; index < CITY_DROP_COUNT; index += 1) {
    vec2 drop = cityDrop(index, stage, swing, spin, counter, swing.wz, age);

    if (index < 6) {
      cityDropsA = index == 0 ? vec4(drop, 0.0, 0.0) : index == 1 ? vec4(cityDropsA.xy, drop) : cityDropsA;
      cityDropsB = index == 2 ? vec4(drop, 0.0, 0.0) : index == 3 ? vec4(cityDropsB.xy, drop) : cityDropsB;
      cityDropsC = index == 4 ? vec4(drop, 0.0, 0.0) : index == 5 ? vec4(cityDropsC.xy, drop) : cityDropsC;
    } else {
      cityDropsD = index == 6 ? vec4(drop, 0.0, 0.0) : index == 7 ? vec4(cityDropsD.xy, drop) : cityDropsD;
      cityDropsE = index == 8 ? vec4(drop, 0.0, 0.0) : index == 9 ? vec4(cityDropsE.xy, drop) : cityDropsE;
      cityDropsF = index == 10 ? vec4(drop, 0.0, 0.0) : index == 11 ? vec4(cityDropsF.xy, drop) : cityDropsF;
    }
  }
}

Marble cityBall(float age) {
  vec4 places[PATH_KEYS] = vec4[](
  vec4(0.0, -0.35, -3.2, 0.2), vec4(0.0, -1.5, -4.0, 0.95), vec4(0.1, -0.2, -2.5, 1.6), vec4(0.0, -0.1, -4.3, 2.55),
  vec4(0.0, 0.0, -4.7, 4.0), vec4(-1.2, -0.3, -5.6, 5.1), vec4(0.0, -0.2, -4.2, 6.6), vec4(0.0, -0.35, -3.2, 7.7)
  );
  Camera camera = cityCamera(age);
  cityCenter = camera.origin + camera.turn * pathAt(places, vec3(0.0), vec3(0.0), age);

  if (age < 0.6 || age > 7.38) {
    cityGlow = BALL_LIGHT;
    cityRing = vec4(0.0);

    return glassMarble(cityCenter);
  }

  vec4 stage = cityFigure(age);
  float burst = stage.x;
  float after = age < 6.0 ? 0.0 : age < 6.5 ? age - 6.0 : age < 7.0 ? age - 6.5 : age - 7.0;
  float ring = age < 6.0 ? 0.0 : 0.34 * exp(-6.0 * after) * cos(19.0 * after) * (1.0 - smoothstep(7.15, 7.38, age));
  float fall = smoothstep(0.7, 1.4, age) * (1.0 - step(2.6, age)) * (0.12 - 0.3 * cos(TAU * 1.25 * (age - 1.1)));
  cityStretch = ring + fall;
  float whole =
    age < 5.0
      ? 1.0 - smoothstep(1.98, 2.2, age)
      : (smoothstep(5.9, 6.04, age) + smoothstep(6.42, 6.54, age) + smoothstep(6.92, 7.04, age)) / 3.0;
  cityCore = BALL_RADIUS * pow(max(whole, 0.0001), 1.0 / 3.0);
  cityPerch = 2.0 * (1.0 - smoothstep(5.7, 7.0, age)) * step(3.0, age);
  float flash = exp(-square((age - 2.03) / 0.09)) + 0.7 * step(6.0, age) * exp(-7.0 * after) * (1.0 - smoothstep(7.1, 7.38, age));
  cityGlow = BALL_LIGHT * (1.0 + 1.4 * flash + 0.8 * window(age, 1.2, 1.9, 0.5) + 2.2 * window(age, 5.9, 6.6, 0.4));

  cityReady = 0.0;
  cityRing = vec4(mix(1.4, 1.95, stage.y) * burst, 0.85 * stage.y, stage.w, window(age, 2.7, 4.35, 0.5));
  float spread = age < 2.0 ? 0.0 : mix(mix(1.7 * burst, 2.1, stage.y), 3.3, stage.z);
  cityBounds = vec2(mix(spread + 0.1, 0.95, stage.z), mix(0.53 + 0.5 * exp(-3.0 * max(age - 2.0, 0.0)), 3.08, stage.z));
  float reach = BALL_RADIUS * (1.0 + 0.9 * abs(cityStretch)) + 0.05 + 0.13 * smoothstep(0.9, 1.5, age) * step(age, 2.5);
  reach = max(reach, step(2.0, age) * (spread * (1.0 - square(ramp(6.45, 7.0, age))) + 0.3));
  float lift = cityPerch * smoothstep(5.6, 6.0, age);

  return Marble(cityCenter + vec3(CITY_TILT * lift, lift).xzy, reach + 1.16 * lift, 1.45);
}

Part cityShape(vec3 point, float age) {
  if (age < 0.6 || age > 7.38) {
    return wholeMarble(point);
  }

  float lift = cityPerch * smoothstep(5.6, 6.0, age);
  point += vec3(CITY_TILT * lift, lift).xzy;
  float hull = max(length(point.xz - CITY_TILT * smoothstep(4.35, 5.15, age) * point.y) - cityBounds.x, abs(point.y) - cityBounds.y);

  if (age > 1.98 && age < 7.1 && hull > 0.5) {
    return glassPart(0.86 * hull, 0.1, vec3(0.0));
  }

  float gap = FAR;
  float depth = 0.1;
  vec4 light = vec4(0.0);

  if (cityCore > 0.03) {
    vec3 scale = vec3(1.0, 1.0 + cityStretch, 1.0);
    scale.xz = vec2(1.0 / sqrt(scale.y));
    vec3 local = point - vec3(CITY_TILT * cityPerch, cityPerch).xzy;
    float swell = window(age, 1.45, 1.98, 0.6) * step(age, 2.5);
    float sway = 0.24 * swell * sin(TAU * 1.25 * (age - 1.3));
    scale.xz *= vec2(1.0 + sway, 1.0 / (1.0 + sway));
    float dent = 0.12 * smoothstep(0.8, 1.5, age) * step(age, 2.5);
    local.y += dent * dot(local.xz, local.xz) / BALL_RADIUS;
    vec2 flat2 = normalize(local.xz + 0.0001);
    float petals = 0.5 + 0.5 * (4.0 * flat2.x * flat2.x * flat2.x - 3.0 * flat2.x) * (3.0 * flat2.y - 4.0 * flat2.y * flat2.y * flat2.y);
    float lobes = 0.2 * smoothstep(1.7, 2.02, age) * step(age, 2.5) * petals * saturate(length(local.xz) / cityCore);
    gap =
      (length(local / scale) - cityCore * (1.0 + lobes)) * min(scale.x, min(scale.y, scale.z)) * (1.0 - 0.7 * dent) * (1.0 - 1.6 * lobes);
    depth = cityCore * min(scale.x, min(scale.y, scale.z));
    light = vec4(cityGlow, 1.0) / square(0.02 + max(gap, 0.0));
  }

  if (age < 1.98 || age > 7.1) {
    return glassPart(gap, depth, cityGlow);
  }

  if (cityReady < 0.5) {
    cityScatter(age);
  }

  float nearest = gap;
  float melt = age < 3.0 ? 0.04 + 0.3 * exp(-5.0 * max(age - 1.98, 0.0)) : 0.02 + 0.12 * smoothstep(5.3, 5.9, age);

  for (int index = 0; index < CITY_DROP_COUNT / 2; index += 1) {
    vec4 pack =
      index < 3
        ? index == 0
          ? cityDropsA
          : index == 1
            ? cityDropsB
            : cityDropsC
        : index == 3
          ? cityDropsD
          : index == 4
            ? cityDropsE
            : cityDropsF;
    vec4 whole = floor(pack);
    vec4 rest = (pack - whole) / 0.999;
    whole = (whole / 4095.0 * 2.0 - 1.0) * CITY_SPREAD;
    vec2 height = (rest.xz * 2.0 - 1.0) * CITY_SPREAD;
    vec2 apart = abs(height - point.y) + FAR * step(rest.yw, vec2(0.004));
    float level = min(apart.x, apart.y);

    if (level > 0.85) {
      gap = min(gap, level - 0.3);
      continue;
    }

    vec2 away = vec2(length(point - vec3(whole.x, height.x, whole.y)), length(point - vec3(whole.z, height.y, whole.w))) - rest.yw;
    away += FAR * step(rest.yw, vec2(0.004));
    vec2 weight = 1.0 / ((0.02 + max(away, 0.0)) * (0.02 + max(away, 0.0)));
    light +=
      weight.x * vec4(cityHue(2.0 * float(index)), 1.0) * vec4(vec3(11.0), 1.0) +
      weight.y * vec4(cityHue(2.0 * float(index) + 1.0), 1.0) * vec4(vec3(11.0), 1.0);
    gap = smoothMin(smoothMin(gap, away.x, melt), away.y, melt);
    float close = min(away.x, away.y);
    depth = close < nearest ? away.x < away.y ? rest.y : rest.w : depth;
    nearest = min(nearest, close);
  }

  light.rgb *= smoothstep(0.5, 0.25, gap) / max(light.w, 0.0001);

  return Part(gap, depth, 0.0, mix(vec3(1.0), normalize(light.rgb + 0.4), 0.6), light.rgb);
}

vec4 cityTower(vec2 column, float tier) {
  vec3 seed = hash3(column + 43.0);
  vec4 shift = hash4(dot(vec3(column, tier), vec3(17.31, 5.73, 71.9)) + vec4(3.0, 131.0, 257.0, 389.0));
  float top = 6.0 + floor(seed.x * 6.0);
  vec2 center = (column + 0.5) * CITY_PITCH + CITY_CROSSING;

  if (tier > top) {
    return vec4(center + 9.0 * (seed.yz - 0.5), vec2(tier < top + 1.5 ? 0.3 : -1.0));
  }

  vec2 extent = 0.5 * CITY_PITCH - 8.0 - 2.5 * seed.yz - 0.45 * tier - 2.6 * shift.xy;

  return vec4(center + (shift.zw - 0.5) * 2.0, extent);
}

CitySign citySign(float seed, float group) {
  vec4 chance = hash4(vec4(1.0, 2.0, 3.0, 4.0) * 17.3 + seed * 931.0 + group * 71.7);
  int type = chance.x < 0.42 ? 1 : chance.x > 0.76 ? 2 : 0;
  float first = floor(chance.y * 6.0);

  return CitySign(type, vec2(first, first + 3.0 + floor(chance.z * 5.0)), cityHue(floor(chance.w * 5.99)), chance.w * 61.0);
}

void cityBlock(vec3 start, vec3 inverse, vec3 low, vec3 high, int type, float reach, inout CityHit hit) {
  vec3 first = (low - start) * inverse;
  vec3 second = (high - start) * inverse;
  vec3 near = min(first, second);
  vec3 leave = max(first, second);
  float enter = maxComponent(near);

  if (enter < min(leave.x, min(leave.y, leave.z)) && enter > reach - 0.02 && enter < hit.reach) {
    hit.reach = enter;
    hit.type = type;
    hit.normal = -sign(inverse) * vec3(greaterThanEqual(near, vec3(enter)));
  }
}

void cityCell(vec3 start, vec3 inverse, float reach, inout CityHit hit) {
  vec2 corner = vec2(hit.cell.x * hit.size.x - hit.size.y, hit.level + hit.cell.y * CITY_FLOOR);
  float group = floor(hit.cell.x / 4.0);
  float place = hit.cell.x - 4.0 * group;
  CitySign panel = citySign(hit.seed, group);
  bool signed = panel.type > 0 && hit.cell.y >= panel.span.x && hit.cell.y <= panel.span.y;
  float style = floor(fract(hit.seed * 7.0) * 3.0);
  vec3 chance = hash3(vec3(hit.cell, hit.seed * 577.0));
  vec3 low = vec3(corner, 0.0);
  float width = hit.size.x;

  if (signed && panel.type == 2 && place < 2.5) {
    cityBlock(start, inverse, low, low + vec3(width, CITY_FLOOR, 1.1), CITY_SCREEN, reach, hit);

    return;
  }

  if (signed && panel.type == 1 && place == 1.0) {
    vec2 trim = vec2(hit.cell.y == panel.span.x ? 0.5 : 0.0, hit.cell.y == panel.span.y ? 0.5 : 0.0);
    vec3 foot = low + vec3(0.5 * width - 0.16, trim.x, 0.75);
    cityBlock(start, inverse, foot, foot + vec3(0.32, CITY_FLOOR - trim.x - trim.y, 1.8), CITY_BLADE, reach, hit);
  }

  vec4 opening =
    style == 0.0
      ? vec4(0.6, 0.9, width - 0.6, 3.3)
      : style == 1.0
        ? vec4(0.1, 0.4, width - 0.1, 3.9)
        : vec4(0.9, 1.6, width - 0.9, 3.0);
  bool open = style < 2.0 || chance.z < 0.45;
  float facing = (CITY_WALL - start.z) * inverse.z;

  if (inverse.z < 0.0 && facing < hit.reach) {
    vec2 spot = start.xy + facing / inverse.xy - corner;

    if (open && spot.x > opening.x && spot.x < opening.z && spot.y > opening.y && spot.y < opening.w) {
      vec3 far = max((vec3(corner + opening.xy, 0.0) - start) * inverse, (vec3(corner + opening.zw, 1.0) - start) * inverse);
      far.z = -start.z * inverse.z;
      hit.reach = min(far.x, min(far.y, far.z));
      hit.type = hit.reach == far.z ? CITY_GLASS : CITY_CONCRETE;
      hit.normal = -sign(inverse) * vec3(hit.reach == far.x, hit.reach == far.y, hit.reach == far.z);
    } else if (facing > reach - 0.02) {
      hit.reach = facing;
      hit.type = CITY_CONCRETE;
      hit.normal = vec3(0.0, 0.0, 1.0);
    }
  }

  float ledge = style == 0.0 ? 0.75 : style == 1.0 ? 0.62 : mod(hit.cell.y, 3.0) < 0.5 ? 1.2 : 0.5;
  cityBlock(start, inverse, low, low + vec3(width, 0.3, ledge), CITY_CONCRETE, reach, hit);

  if (place < 0.5) {
    float deep = style == 1.0 ? 0.9 : 1.35;
    cityBlock(start, inverse, low, low + vec3(style == 2.0 ? 1.1 : 0.45, CITY_FLOOR, deep), CITY_METAL, reach, hit);
  } else if (style == 0.0 && chance.x < 0.34) {
    cityBlock(start, inverse, low + vec3(0.2, 0.0, 0.3), low + vec3(width - 0.2, 0.22, 1.9), CITY_CONCRETE, reach, hit);
    cityBlock(start, inverse, low + vec3(0.2, 0.0, 1.78), low + vec3(width - 0.2, 1.25, 1.9), CITY_METAL, reach, hit);
  } else if (style != 1.0 && chance.y < (style == 2.0 ? 0.5 : 0.25)) {
    vec3 foot = low + vec3(0.3 + chance.x, 0.5 + 0.6 * chance.z, 0.4);
    cityBlock(start, inverse, foot, foot + vec3(1.3, 0.95, 0.75), CITY_METAL, reach, hit);
  }
}

CityHit cityTowers(Ray ray, float stop) {
  CityHit hit = CityHit(stop, CITY_NOTHING, vec3(0.0), vec3(0.0), ray.direction, vec2(0.0), vec2(1.0), 0.0, 0.0, 0.0);
  vec3 heading = ray.direction + vec3(lessThan(abs(ray.direction), vec3(0.0001))) * 0.0002;
  vec3 inverse = 1.0 / heading;
  float reach = 0.0;
  int budget = pixelWidth > 0.0 ? CITY_ECHO_STEPS : CITY_STEPS;
  budget = pixelAngle > CITY_BENT ? CITY_BENT_STEPS : budget;

  for (int index = 0; index < budget && reach < stop; index += 1) {
    vec3 point = ray.origin + heading * (reach + 0.002 + 0.00001 * reach);
    vec2 column = floor((point.xz - CITY_CROSSING) / CITY_PITCH);
    float base = CITY_STREET - CITY_TIER * hash1(column + 7.0);
    float tier = floor((point.y - base) / CITY_TIER);
    vec4 tower = cityTower(column, tier);
    vec2 local = point.xz - tower.xy;
    vec2 over = abs(local) - tower.zw;
    float relief = tower.z > 1.0 ? CITY_RELIEF : 0.0;
    hit.level = base + tier * CITY_TIER;
    float next = ((heading.y < 0.0 ? hit.level : hit.level + CITY_TIER) - ray.origin.y) * inverse.y;

    if (max(over.x, over.y) < 0.0) {
      hit.type = relief > 0.0 ? CITY_ROOF : CITY_MAST;
      hit.reach = reach;
      hit.normal = relief > 0.0 ? vec3(0.0, -sign(heading.y), 0.0) : normalize(vec3(local.x, 0.0, local.y));
      hit.spot = vec3(local.x, hit.level + CITY_TIER, local.y);
      hit.size = tower.zw;
      hit.seed = hash1(vec3(column, tier));
      break;
    }

    if (max(over.x, over.y) >= relief) {
      vec2 low = column * CITY_PITCH + CITY_CROSSING - ray.origin.xz;
      vec2 leave = max(low * inverse.xz, (low + CITY_PITCH) * inverse.xz);
      next = min(next, min(leave.x, leave.y));

      if (tower.z > 0.0) {
        vec2 middle = (tower.xy - ray.origin.xz) * inverse.xz;
        vec2 extent = (tower.zw + relief) * abs(inverse.xz);
        float enter = max(middle.x - extent.x, middle.y - extent.y);
        next = enter < min(middle.x + extent.x, middle.y + extent.y) && enter > reach ? min(next, enter) : next;
      }

      reach = max(next, reach + 0.002);
      continue;
    }

    vec2 way = vec2(local.x < 0.0 ? -1.0 : 1.0, local.y < 0.0 ? -1.0 : 1.0);

    if (min(over.x, over.y) > 0.0) {
      vec2 start = way * (ray.origin.xz - tower.xy) - tower.zw;
      vec2 course = way * heading.xz;
      vec2 leave = (step(0.0, course) * relief - start) / course;
      next = min(next, min(leave.x, leave.y));
      vec2 offset = start - 0.4;
      float square2 = dot(course, course);
      float middle = -dot(offset, course) / square2;
      vec2 side = offset + course * middle;
      float radius = max(0.11, 0.7 * footprint(reach));
      float inside = radius * radius - dot(side, side);

      if (inside > 0.0 && middle > reach) {
        hit.type = CITY_TUBE;
        hit.reach = middle - sqrt(inside / square2);
        hit.seed = hash1(vec3(column, tier));
        hit.spot = vec3(side / radius, 0.11 / radius).xzy;
        break;
      }

      reach = max(next, reach + 0.002);
      continue;
    }

    bool lateral = over.x > 0.0;
    float mirror = lateral ? way.x : way.y;
    vec3 start = ray.origin - vec3(tower.x, 0.0, tower.y);
    start = lateral ? vec3(start.z, start.y, mirror * start.x - tower.z) : vec3(start.xy, mirror * start.z - tower.w);
    vec3 course = lateral ? vec3(heading.zy, mirror * heading.x) : vec3(heading.xy, mirror * heading.z);
    vec3 slope = 1.0 / course;
    float extent = lateral ? tower.w : tower.z;
    float width = 2.0 * extent / floor(2.0 * extent / 3.2);
    hit.course = course;
    hit.size = vec2(width, extent);
    hit.side = mirror * (lateral ? 1.0 : 2.0);
    hit.seed = hash1(vec3(column, tier * 4.0 + hit.side));
    float blur = footprint(reach) / max(abs(course.z), 0.01);
    bool coarse = blur > CITY_FLOOR * (0.22 + 0.24 * dither);
    float wall = (CITY_WALL - start.z) * slope.z;
    vec3 place = start + course * (coarse && wall > reach ? wall : reach + 0.002 + 0.00001 * reach);
    hit.cell = floor(vec2((place.x + extent) / width, (place.y - hit.level) / CITY_FLOOR));

    if (coarse) {
      vec2 leave = vec2((course.z > 0.0 ? relief - start.z : FAR) * slope.z, (sign(course.x) * extent - start.x) * slope.x);
      next = min(next, min(leave.x < 0.0 ? FAR : leave.x, leave.y));

      if (course.z < 0.0 && wall < next) {
        hit.type = CITY_COARSE;
        hit.reach = max(wall, reach);
        hit.normal = vec3(0.0, 0.0, 1.0);
      }
    } else {
      vec3 low = vec3(hit.cell.x * width - extent, hit.level + hit.cell.y * CITY_FLOOR, 0.0);
      vec3 high = low + vec3(width, CITY_FLOOR, relief);
      vec3 leave = max((low - start) * slope, (high - start) * slope);
      next = min(leave.x, min(leave.y, leave.z));
      hit.reach = next;
      cityCell(start, slope, reach, hit);
    }

    if (hit.type != CITY_NOTHING) {
      hit.spot = start + course * hit.reach;
      break;
    }

    hit.reach = stop;
    reach = max(next, reach + 0.002);
  }

  if (hit.reach > stop || hit.type == CITY_NOTHING) {
    hit.reach = stop;
    hit.type = CITY_NOTHING;
  }

  return hit;
}

float cityGlyph(vec2 spot, float seed) {
  vec4 first = hash4(vec4(1.0, 2.0, 3.0, 4.0) * 7.7 + seed * 13.0);
  vec4 second = hash4(vec4(5.0, 6.0, 7.0, 8.0) * 9.1 + seed * 13.0);
  float gap = FAR;

  if (first.x < 0.6) {
    gap = min(gap, segmentDistance(spot, vec2(-0.7, 0.75), vec2(0.7, 0.75)));
  }

  if (first.y < 0.6) {
    gap = min(
      gap,
      segmentDistance(spot, vec2(-0.7, -0.75 + 0.5 * floor(second.x * 3.0)), vec2(0.7 - second.y, -0.75 + 0.5 * floor(second.x * 3.0)))
    );
  }

  if (first.z < 0.7) {
    gap = min(
      gap,
      segmentDistance(
        spot,
        vec2(-0.7 + 0.7 * floor(second.z * 3.0), 0.75),
        vec2(-0.7 + 0.7 * floor(second.z * 3.0), -0.75 + 0.75 * floor(second.y * 2.0))
      )
    );
  }

  if (first.w < 0.5) {
    gap = min(gap, segmentDistance(spot, vec2(0.7, 0.2), vec2(-0.5, -0.75)));
  } else {
    gap = min(gap, abs(length(spot - vec2(0.2, -0.3)) - 0.38));
  }

  return min(gap, segmentDistance(spot, vec2(-0.7 + 1.4 * step(0.5, second.w), 0.75), vec2(-0.7 + 1.4 * step(0.5, second.w), -0.75)));
}

vec3 cityBlade(CityHit hit, CitySign panel, float blur, float age) {
  float height = (panel.span.y - panel.span.x + 1.0) * CITY_FLOOR;
  vec2 spot = vec2((hit.spot.z - 1.65) / 0.9, (hit.spot.y - hit.level - panel.span.x * CITY_FLOOR) / 1.75);
  float row = floor(spot.y);
  float flicker = 0.8 + 0.4 * step(0.12, noise(age * 11.0 + 7.0 * panel.seed)) + 0.5 * cityPulse(age) * step(0.5, fract(panel.seed * 3.0));

  if (abs(hit.normal.x) < 0.5) {
    return panel.hue * 5.0 * flicker;
  }

  vec2 local = vec2(spot.x * -hit.normal.x * sign(hit.side), 2.0 * fract(spot.y) - 1.0) * vec2(1.25, 1.2);
  float gap = cityGlyph(local, row + panel.seed) * 0.72;
  float edge = min(
    1.0 - abs(spot.x),
    min(hit.spot.y - hit.level - panel.span.x * CITY_FLOOR - 0.5, panel.span.x * CITY_FLOOR + height - 0.5 - hit.spot.y + hit.level)
  );
  float fine = smoothstep(0.7, 0.2, blur);
  float stroke = smoothstep(0.1 + blur, 0.04, gap) * 7.0 + 0.9 * exp(-5.0 * max(gap, 0.0));
  float rim = smoothstep(0.1 + 0.5 * blur, 0.03, abs(edge - 0.1));
  vec3 paint = mix(panel.hue, vec3(1.0), 0.35 * smoothstep(0.08, 0.0, gap));

  return (paint * mix(1.9, stroke, fine) + cityHue(panel.seed) * 5.0 * rim * fine + 0.03) * flicker;
}

vec3 cityScreen(CityHit hit, CitySign panel, float blur, float age) {
  float width = 3.0 * hit.size.x;
  vec2 spot = vec2(
    hit.spot.x + hit.size.y - floor(hit.cell.x / 4.0) * 4.0 * hit.size.x,
    hit.spot.y - hit.level - panel.span.x * CITY_FLOOR
  );
  float height = (panel.span.y - panel.span.x + 1.0) * CITY_FLOOR;
  vec2 middle = spot - 0.5 * vec2(width, height);
  float mode = floor(fract(panel.seed * 5.0) * 3.0);
  vec3 second = cityHue(floor(panel.seed) + 2.0);
  vec3 color = vec3(0.0);
  float fine = smoothstep(1.4, 0.3, blur);

  if (mode < 0.5) {
    vec2 grid = vec2(spot.x / width * 2.0, spot.y / width * 2.0 + 0.25 * age);
    float gap = cityGlyph((fract(grid) * 2.0 - 1.0) * 1.2, dot(floor(grid), vec2(3.0, 7.0)) + panel.seed);
    color = mix(panel.hue * 0.5, vec3(1.0, 0.95, 0.9) * 3.0, smoothstep(0.16 + 0.3 * blur, 0.06, gap));
  } else if (mode < 1.5) {
    float reach = length(middle);
    float wave = 0.5 + 0.5 * cos(2.2 * reach - TAU * 2.0 * age);
    color = mix(second * 0.35, panel.hue * 3.4, pow(wave, 4.0)) * exp(-0.06 * reach);
    color += vec3(1.0) * smoothstep(0.3, 0.0, abs(reach - 2.6)) * 1.5;
  } else {
    float lane = floor(spot.x * 1.5);
    float bar = height * (0.25 + 0.6 * noise(vec2(lane * 1.7, 3.0 * age + panel.seed)) + 0.12 * cityPulse(age));
    color =
      spot.y < bar
        ? mix(panel.hue, second, spot.y / height) * 2.6 * smoothstep(0.02, 0.2, 0.5 - abs(fract(spot.x * 1.5) - 0.5))
        : panel.hue * 0.12;
  }

  float raster = 0.75 + 0.5 * smoothstep(0.1, 0.4, abs(fract(spot.y * 4.0) - 0.5)) * smoothstep(0.12, 0.03, blur);
  float edge = min(0.5 * width - abs(middle.x), 0.5 * height - abs(middle.y));
  color = mix((panel.hue + second) * 0.6, color, fine) * raster;

  return color * smoothstep(0.05, 0.3, edge) * 1.25 + panel.hue * 6.0 * smoothstep(0.16 + 0.5 * blur, 0.05, edge) * fine;
}

vec3 cityEcho(vec3 point, vec3 direction, float rough) {
  vec3 place = point + direction * 21.0;
  float shade = noise(vec3(place.xz * 0.05, place.y * 0.022));
  float patches = rough < 0.9 ? noise(vec3(place.z * 0.23, place.y * 0.09, place.x * 0.23) + 7.0) : 0.0;
  vec3 color = mix(cityHue(floor(shade * 9.0)), vec3(0.4, 0.3, 0.5), 0.25) * mix(square(square(patches)) * 6.0, 0.32, rough);
  float down = saturate(0.5 - 0.5 * direction.y);
  float deep = smoothstep(0.5, 0.0, (point.y - CITY_STREET) / 350.0);

  return color * (0.35 + 0.5 * down) +
  mix(vec3(0.16, 0.06, 0.24), vec3(0.6, 0.24, 0.16), deep) * down * down * 0.5 +
  vec3(0.012, 0.03, 0.08);
}

vec3 cityRoom(CityHit hit, float width, vec2 corner, float slant, float age) {
  vec4 chance = hash4(vec4(1.0, 2.0, 3.0, 4.0) * 5.3 + hit.cell.x * 13.7 + hit.cell.y * 71.3 + hit.seed * 907.0);
  float storey = hash1(hit.cell.y * 3.1 + hit.seed * 503.0);
  float lit = step(chance.x, 0.1 + 0.6 * storey * storey) * (0.4 + 1.6 * chance.w * chance.w);
  vec3 lamp =
    storey < 0.6
      ? mix(vec3(1.0, 0.45, 0.14), vec3(1.0, 0.66, 0.34), chance.y)
      : mix(vec3(0.45, 0.72, 1.0), vec3(0.6, 1.0, 0.85), chance.y);
  lamp = chance.y > 0.88 ? cityHue(floor(chance.z * 6.0)) * 1.4 : lamp;
  vec3 spot = vec3(hit.spot.xy - corner, 0.0);
  vec3 slope = 1.0 / hit.course;
  vec3 leave = max((vec3(0.0, 0.0, -4.0) - spot) * slope, (vec3(width, CITY_FLOOR, 4.0) - spot) * slope);
  float reach = min(leave.x, min(leave.y, leave.z));
  vec3 place = spot + hit.course * reach;
  vec3 bulb = vec3(width * (0.3 + 0.4 * chance.z), 2.9, -1.2 - chance.w);
  vec3 offset = place - bulb;
  vec3 surface = mix(vec3(0.6, 0.55, 0.5), vec3(0.3, 0.4, 0.45), chance.z);
  vec3 glare = vec3(0.0);

  if (reach == leave.z) {
    vec2 frame = abs(place.xy - vec2(width * (0.35 + 0.3 * chance.y), 2.1)) - vec2(0.55, 0.38);
    float edge = max(frame.x, frame.y);
    surface *= edge < 0.0 ? vec3(0.25) + 0.7 * cityHue(floor(chance.x * 60.0)) : vec3(1.0);
    surface *= place.y < 1.1 ? 0.35 + 0.3 * step(0.06, abs(fract(place.x * 1.2) - 0.5)) : 1.0;
    glare =
      chance.w > 0.55 && edge < 0.0
        ? 3.5 *
        mix(vec3(0.2, 0.5, 1.0), vec3(1.0, 0.4, 0.6), noise(vec2(age * 3.0, 9.0 * chance.x))) *
        noise(vec2(age * 9.0, 40.0 * chance.y))
        : glare;
  } else if (reach == leave.y) {
    surface *= hit.course.y < 0.0 ? 0.35 + 0.5 * step(0.5, fract(place.x * 0.6 + floor(place.z * 1.5) * 0.5)) : 1.3;
  }

  vec3 light = lamp * surface * (0.25 + 2.6 / (0.6 + dot(offset, offset)));
  vec3 miss = bulb - spot;
  miss -= hit.course * dot(miss, hit.course) / dot(hit.course, hit.course);
  glare += lamp * (9.0 * smoothstep(0.2 + slant, 0.14, length(miss * vec3(0.6, 1.3, 1.0))) + 0.25 / (0.15 + dot(miss, miss)));
  float person = -1.3 - 1.4 * chance.z;
  vec3 body = spot + hit.course * person * slope.z;
  body.x -= width * (0.25 + 0.5 * chance.y) + 0.25 * sin(0.7 * age + 30.0 * chance.w);
  float figure = min(
    length((body.xy - vec2(0.0, 1.72)) * vec2(1.0, 0.85)) - 0.14,
    boxDistance(body.xy - vec2(0.0, 0.8), vec2(0.1, 0.6)) - 0.13
  );

  if (chance.x < 0.3 && person * slope.z < reach) {
    light *= smoothstep(-0.02, 0.05 + slant, figure);
  }

  light += glare;
  float drape = chance.z < 0.4 ? smoothstep(0.25, 0.2, abs(spot.x / width - 0.5) - 0.14 - 0.1 * chance.y) : 1.0;
  light = mix(lamp * (0.15 + 0.12 * sin(spot.x * 38.0)), light, drape);
  float blind = step(0.72, chance.z) * step(0.4 + 2.6 * chance.y, spot.y);
  light = mix(light, lamp * 0.4 * (0.4 + 0.6 * smoothstep(0.2, 0.5, abs(fract(spot.y * 5.0) - 0.5))), blind);
  float bars = min(abs(abs(spot.x - 0.5 * width) - 0.12 * width), abs(spot.y - 2.75));
  light *= smoothstep(0.02, 0.05 + slant, bars) * 0.94 + 0.06;

  return light * lit * 1.2 + vec3(0.004, 0.007, 0.014);
}

CitySurface cityFacade(CityHit hit, vec3 point, vec3 normal, vec3 direction, float blur, float age) {
  vec2 corner = vec2(hit.cell.x * hit.size.x - hit.size.y, hit.level + hit.cell.y * CITY_FLOOR);
  float group = floor(hit.cell.x / 4.0);
  CitySign panel = citySign(hit.seed, group);
  float slant = blur / max(abs(hit.course.z), 0.03);
  vec2 local = hit.spot.xy - corner;
  float storey = hit.cell.y;

  if (hit.type == CITY_BLADE) {
    return CitySurface(cityBlade(hit, panel, blur / max(abs(hit.course.x), 0.05), age), vec3(0.0), normal, 0.0, 1.0);
  }

  if (hit.type == CITY_SCREEN) {
    return CitySurface(cityScreen(hit, panel, slant, age), vec3(0.0), normal, 0.0, 1.0);
  }

  float style = floor(fract(hit.seed * 7.0) * 3.0);
  float place = hit.cell.x - 4.0 * group;
  bool signed = panel.type > 0 && storey >= panel.span.x && storey <= panel.span.y;
  vec3 lamp = vec3(0.0);

  if (hit.type == CITY_COARSE) {
    float warm = hash1(storey * 3.1 + hit.seed * 503.0);
    float amount = (style == 1.0 ? 0.6 : style == 0.0 ? 0.3 : 0.07) * (0.25 + 0.5 * warm);
    lamp =
      (warm < 0.55
        ? vec3(1.0, 0.6, 0.3)
        : vec3(0.6, 0.85, 1.0)) *
      mix(step(hash1(vec3(hit.cell, hit.seed)), 0.3 + 0.4 * warm) * 1.6, 0.5, smoothstep(1.0, 4.0, slant)) *
      amount *
      0.7;

    if (signed && (panel.type == 2 && place < 2.5 || place == 1.0)) {
      vec3 glow = panel.hue * (panel.type == 2 ? 1.6 : 2.4) * mix(1.0, 0.3, smoothstep(1.5, 10.0, slant)) + lamp * 0.3;

      return CitySurface(glow, vec3(0.0), normal, 0.0, 1.0);
    }
  }

  float grime = fbm(vec2(hit.spot.x * 1.1 + 31.0 * hit.seed, hit.spot.y * 0.16), 2);
  float fine = smoothstep(0.35, 0.05, slant);
  vec3 stone = mix(vec3(0.1, 0.105, 0.12), vec3(0.2, 0.18, 0.17), fract(hit.seed * 31.0)) * (0.35 + 1.1 * grime);
  vec2 plate = fract(hit.spot.xy / vec2(0.8, 1.0));
  stone *= mix(1.0, smoothstep(0.0, 0.05, min(plate.x, plate.y)), 0.55 * fine);
  float gloss = 0.35 + 0.5 * grime;

  if (hit.type == CITY_METAL) {
    stone = mix(vec3(0.09, 0.1, 0.12), vec3(0.24, 0.1, 0.05), smoothstep(0.55, 0.8, grime) * 0.8);
    float slat = smoothstep(0.1, 0.3, abs(fract(hit.spot.y * 7.0) - 0.5));
    stone *= mix(0.8, 0.45 + 0.8 * slat, smoothstep(0.08, 0.02, slant));
    gloss = 0.7;
  }

  vec3 light = vec3(0.02, 0.035, 0.09) * (0.6 + 0.4 * normal.y);

  vec2 centre = vec2((4.0 * group + 1.5) * hit.size.x - hit.size.y, hit.level);
  vec2 rows = vec2(panel.span.x, panel.span.y + 1.0) * CITY_FLOOR + hit.level;
  vec3 offset = vec3(centre.x - hit.spot.x, clamp(hit.spot.y, rows.x, rows.y) - hit.spot.y, 1.7 - hit.spot.z);

  if (panel.type > 0) {
    float away = dot(offset, offset);
    light += panel.hue * 9.0 * saturate(0.25 + 0.75 * dot(hit.normal, offset) / sqrt(away)) / (away + 0.6) * (0.85 + 0.4 * cityPulse(age));
  }

  vec2 border = vec2(hit.size.y - abs(hit.spot.x) + 0.4, 0.4 - hit.spot.z);
  light += cityHue(floor(hash1(floor(hit.seed * 99.0)) * 6.0)) * 1.4 / (0.5 + dot(border, border));
  float occlusion = hit.normal.z > 0.5 ? 0.45 + 0.55 * smoothstep(0.0, 1.3, CITY_FLOOR - local.y) : 0.8;
  light *= occlusion;
  light += ballShine(point, normal, cityCenter) * 3.0;
  light += doorShine(point, normal, cityDoor(), MARBLE_COLORS[7]) * 2.0;
  float mirror = fresnel(-dot(direction, normal), 0.05);

  if (hit.type == CITY_GLASS) {
    vec3 room = cityRoom(hit, hit.size.x, corner, slant, age);
    float drops = noise(vec2(hit.spot.x * 9.0, hit.spot.y * 1.3 + 1.5 * age));

    return CitySurface(room * (1.0 - mirror) * (0.75 + 0.35 * drops), vec3(0.0), normal, mirror * (1.0 + 0.5 * drops), 0.0);
  }

  float accent = fract(hit.seed * 13.0);
  vec3 hue = cityHue(floor(hash1(floor(hit.seed * 99.0)) * 6.0 + 1.0));
  float run = 0.3 + 1.6 * exp(-5.0 * fract(0.012 * hit.spot.y + age + accent));
  float line =
    accent < 0.4 && place < 0.5 && hit.type == CITY_METAL
      ? abs(local.x - 0.22)
      : accent > 0.6 && mod(storey, 3.0) < 0.5
        ? abs(local.y - 0.15)
        : FAR;
  line = hit.normal.z > 0.5 ? smoothstep(0.05 + 0.5 * slant, 0.02, line) * 0.06 / (0.06 + 0.5 * slant) : 0.0;

  vec3 glow = stone * light + lamp + hue * 7.0 * line * run;

  return CitySurface(glow, stone * occlusion * (0.75 - 0.35 * normal.y), normal, mirror * gloss * occlusion, 0.4);
}

CitySurface cityRoof(inout CityHit hit, Ray ray, float blur, float age) {
  vec3 normal = hit.normal;
  vec2 spot = hit.spot.xz;
  vec2 tile = spot / 4.6;
  vec2 cell = floor(tile);
  vec3 chance = hash3(vec3(cell, hit.seed * 77.0));
  float edge = min(hit.size.x - abs(spot.x), hit.size.y - abs(spot.y));
  vec3 point = ray.origin + ray.direction * hit.reach;
  float wet = fbm(spot * 0.35 + 9.0 * hit.seed, 3);
  vec3 color = vec3(0.075, 0.08, 0.095) * (0.5 + wet);
  float pool = smoothstep(0.5, 0.62, wet);
  vec3 hue = cityHue(floor(hit.seed * 5.99));
  float occlusion = 1.0;

  if (normal.y > 0.0 && chance.x < 0.55 && edge > 2.6) {
    vec3 extent = vec3(0.8 + chance.y, 0.7 + 1.3 * chance.z, 0.8 + 0.9 * chance.x);
    vec3 middle = point + vec3((cell + 0.5) * 4.6 - spot, 0.0).xzy;
    middle.y = hit.spot.y + extent.y;
    vec2 span = boxSpan(ray, middle - extent, middle + extent);

    if (span.x < span.y && span.x > 0.0) {
      hit.reach = span.x;
      point = ray.origin + ray.direction * span.x;
      vec3 side = (point - middle) / extent;
      vec3 size = abs(side);
      normal =
        size.y > max(size.x, size.z)
          ? vec3(0.0, 1.0, 0.0)
          : size.x > size.z
            ? vec3(sign(side.x), 0.0, 0.0)
            : vec3(0.0, 0.0, sign(side.z));
      float fan = length(side.xz * extent.xz);
      float blades = 0.4 + 0.6 * smoothstep(-0.3, 0.3, sin(5.0 * atan(side.z, side.x) + 14.0 * age));
      color = vec3(0.13, 0.14, 0.16);
      color *= normal.y > 0.5 ? mix(1.0, 0.15 + 0.5 * blades, step(fan, 0.7)) : 0.5 + 0.5 * step(0.5, fract(side.y * 6.0));
      pool = 0.0;
    } else {
      occlusion = 0.35 + 0.65 * smoothstep(0.0, 1.2, boxDistance(point.xz - middle.xz, extent.xz));
    }
  }

  vec3 light = vec3(0.03, 0.05, 0.12);
  light += hue * 2.4 * exp(-0.9 * max(edge, 0.0)) * (0.8 + 0.5 * cityPulse(age));
  light += ballShine(point, normal, cityCenter) * 3.0;
  float line = smoothstep(0.1 + blur, 0.05, abs(edge - 0.35)) * 0.11 / max(0.11, blur);

  vec3 glow = color * light * occlusion + hue * 6.0 * line * step(0.0, normal.y);

  return CitySurface(glow, color * occlusion * 0.9, normal, (0.05 + 0.25 * pool) * occlusion, 0.1);
}

void cityBridges(Ray ray, inout CityHit hit) {
  for (int index = 0; index < CITY_BRIDGE_COUNT; index += 1) {
    vec4 bridge = CITY_BRIDGES[index];
    float drop = (bridge.x - ray.origin.y) / (abs(ray.direction.y) < 0.02 ? 0.02 : ray.direction.y);

    if (abs(ray.direction.y) > 0.3 && (drop < -6.0 || drop > hit.reach + 6.0)) {
      continue;
    }

    vec3 extent = vec3(abs(bridge.y) < 9.0 ? 420.0 : 14.0, 1.5, bridge.z);
    bool lateral = bridge.w > 0.5;
    vec3 origin = ray.origin - vec3(CITY_CROSSING.x, bridge.x, CITY_CROSSING.y);
    vec3 course = ray.direction;
    origin = lateral ? origin.zyx : origin;
    course = lateral ? course.zyx : course;
    origin.z -= bridge.y;
    vec2 span = boxSpan(Ray(origin, course), -extent, extent);

    if (span.x < span.y && span.x > 0.0 && span.x < hit.reach) {
      hit.reach = span.x;
      hit.type = CITY_BRIDGE;
      hit.spot = origin + course * span.x;
      hit.course = course;
      vec3 side = hit.spot / extent;
      vec3 size = abs(side);
      hit.normal = size.y > max(size.x, size.z) ? vec3(0.0, sign(side.y), 0.0) : vec3(0.0, 0.0, sign(side.z));
      hit.seed = float(index);
      hit.size = extent.xz;
      hit.side = lateral ? 1.0 : 0.0;
    }
  }
}

vec3 citySpark(Ray ray, vec3 place, vec3 squash, float size, float reach) {
  vec3 offset = (place - ray.origin) * squash;
  vec3 course = ray.direction * squash;
  float along = dot(offset, course) / dot(course, course);

  if (along < 0.3 || along > reach) {
    return vec3(0.0, 0.0, FAR);
  }

  vec3 miss = offset - along * course;
  float away = dot(miss, miss);
  float width = max(size, 0.75 * footprint(along));

  return vec3(
    exp(-away / (width * width)) * square(size / width),
    size * size / (away + 0.3 * size * size + 0.00002 * along * along) * smoothstep(400.0, 0.0, away / (size * size)),
    along
  );
}

vec3 cityTraffic(Ray ray, float age, inout CityHit hit) {
  vec3 total = vec3(0.0);

  for (int index = 0; index < CITY_LANES; index += 1) {
    float level = float(index);
    bool lateral = mod(level, 2.0) > 0.5;
    vec3 origin = ray.origin - vec3(CITY_CROSSING.x, -24.0 - 40.5 * level, CITY_CROSSING.y);
    vec3 course = ray.direction;
    origin = lateral ? origin.zyx : origin;
    course = lateral ? course.zyx : course;
    float steep = max(dot(course.xy, course.xy), 0.00001);
    float side = origin.x - course.x * dot(origin.xy, course.xy) / steep < 0.0 ? -1.0 : 1.0;
    vec2 anchor = vec2(5.0 * side, 0.7 * side);
    float travel = max(dot(anchor - origin.xy, course.xy) / steep, 0.0);
    vec2 pass = origin.xy + course.xy * travel - anchor;

    if (dot(pass, pass) > 12.0 || travel > hit.reach + 4.0) {
      continue;
    }

    float drive = side * (24.0 * age + 6.0 * level);
    float slot = round((origin.z + travel * course.z - drive) / 14.0);
    vec3 seed = hash3(vec2(slot, level * 2.0 + side));
    vec3 place = vec3(anchor + (seed.xy - 0.5) * vec2(0.9, 2.2), (slot + 0.5 * (seed.z - 0.5)) * 14.0 + drive);

    if (seed.x < 0.22) {
      continue;
    }

    Ray local = Ray(origin - place, course);
    vec3 extent = vec3(1.0, 0.3, 2.35);
    vec2 body = travel < 160.0 ? boxSpan(local, -extent, extent) : vec2(FAR, -FAR);

    if (body.x < body.y && body.x > 0.0 && body.x < hit.reach) {
      vec3 spot = local.origin + course * body.x;
      vec2 outline = abs(spot.xz) - extent.xz + 0.55;
      bool top = abs(spot.y) > extent.y - 0.001;

      if (!top || length(max(outline, 0.0)) < 0.55) {
        hit.reach = body.x;
        hit.type = CITY_CAR;
        hit.spot = spot * vec3(1.0, 1.0, side);
        hit.normal = top
          ? vec3(0.0, sign(spot.y), 0.0)
          : abs(spot.x) > extent.x - 0.001
            ? vec3(sign(spot.x), 0.0, 0.0)
            : vec3(0.0, 0.0, sign(spot.z));
        hit.seed = seed.y;
        hit.side = lateral ? 1.0 : 0.0;
      }
    }

    for (int lamp = 0; lamp < 2; lamp += 1) {
      float end = side * (lamp == 0 ? 2.4 : -2.4);
      float beside = 0.72 * (dot(local.origin.xy + course.xy * travel, vec2(1.0, 0.0)) < 0.0 ? -1.0 : 1.0);
      vec3 spark = citySpark(local, vec3(beside, 0.0, end), vec3(1.0, 1.0, 0.45), 0.13, hit.reach + 0.4);
      total += (lamp == 0 ? vec3(0.85, 0.95, 1.0) : vec3(1.0, 0.05, 0.03)) * (22.0 * spark.x + 0.6 * spark.y) * exp(-CITY_HAZE * spark.z);
    }
  }

  return total;
}

vec2 cityFace(vec2 spot) {
  float side = abs(spot.x);
  float jaw = 0.74 - 0.3 * smoothstep(0.1, -1.0, spot.y);
  float head = sqrt(max(1.0 - square(spot.x / jaw) - square(spot.y / 1.05), 0.0)) * 0.8;
  float neck = 0.45 * sqrt(max(1.0 - square(spot.x / 0.33), 0.0)) * smoothstep(-0.6, -0.85, spot.y);
  float shoulder = 0.4 * smoothstep(-1.2 - 0.3 * square(side), -1.45 - 0.3 * square(side), spot.y) * smoothstep(1.6, 1.0, side);
  float inside = smoothstep(0.1, 0.4, head);
  float socket = exp(-square((side - 0.28) / 0.17) - square((spot.y - 0.13) / 0.11));
  float lid = exp(-square((side - 0.28) / 0.12) - square((spot.y - 0.1) / 0.05));
  float nose =
    exp(-square(spot.x / (0.05 + 0.13 * smoothstep(0.1, -0.2, spot.y)))) *
    smoothstep(0.35, -0.16, spot.y) *
    smoothstep(-0.26, -0.18, spot.y);
  float lips = exp(-square(spot.x / 0.2)) * (exp(-square((spot.y + 0.44) / 0.035)) + 1.2 * exp(-square((spot.y + 0.54) / 0.05)));
  float cheek = exp(-square((side - 0.42) / 0.16) - square((spot.y + 0.14) / 0.2));
  float relief = head + inside * (0.34 * nose - 0.26 * socket + 0.16 * lid + 0.13 * lips + 0.08 * cheek);
  float brow =
    exp(-square((spot.y - 0.3 + 0.35 * square(side - 0.3)) / 0.03)) * smoothstep(0.55, 0.45, side) * smoothstep(0.08, 0.14, side);
  float lash = exp(-square((spot.y - 0.06 - 0.5 * square(side - 0.28)) / 0.022)) * smoothstep(0.17, 0.12, abs(side - 0.28));
  float mouth = exp(-square((spot.y + 0.487) / 0.016)) * smoothstep(0.24, 0.16, side);

  return vec2(max(max(relief, neck), shoulder), inside * saturate(0.6 * brow + lash + mouth + 0.35 * lips));
}

vec3 cityPortrait(vec2 spot, float blur, float age) {
  vec2 relief = cityFace(spot);
  float slope = (cityFace(spot + vec2(0.02, 0.0)).x - relief.x) / 0.02;
  float lines = (spot.y + 0.16 * relief.x) * 34.0 - 1.4 * age;
  float width = 34.0 * blur;
  float line = mix(smoothstep(0.42 + width, 0.1, abs(fract(lines) - 0.5)), 0.5, smoothstep(0.2, 0.6, width));
  float shade = saturate(0.4 - 0.42 * slope);
  float light = relief.x > 0.02 ? 0.05 + 1.5 * shade * shade + 0.5 * exp(-7.0 * relief.x) : 0.0;
  float glitch = 0.75 + 0.35 * step(0.3, noise(vec2(spot.y * 5.0, 9.0 * age)));
  vec3 color =
    mix(vec3(0.06, 0.45, 1.0), vec3(1.0, 0.12, 0.55), saturate(0.5 + 0.5 * slope)) * light + vec3(1.0, 0.1, 0.4) * relief.y * 1.4;

  return color * (0.2 + line) * glitch * (1.0 - 0.85 * relief.y * step(0.7, relief.y));
}

vec3 cityFlower(vec2 spot, float layer, float blur, float age) {
  float count = 8.0 - 1.0 * layer;
  float reach = length(spot) / (1.0 - 0.24 * layer);
  float turn = atan(spot.y, spot.x) / TAU * count + (0.05 + 0.06 * layer) * age * count * (mod(layer, 2.0) - 0.5) * 2.0;
  float across = (fract(turn) - 0.5) * TAU / count * reach;
  float along = reach / 10.5;
  float petal = 2.9 * pow(max(along, 0.0), 0.7) * sqrt(max(1.0 - pow(along, 3.0), 0.0));
  float edge = petal - abs(across);
  float bend = across / max(petal, 0.1);
  float strand = 0.5 + 0.5 * cos(bend * 24.0 + 2.0 * sin(3.0 * along));
  float ring = 0.5 + 0.5 * cos(TAU * (reach * 1.2 - 2.0 * age));
  float fine = smoothstep(0.5, 0.1, blur);
  float light =
    edge > 0.0
      ? 0.12 + 0.75 * mix(0.4, pow(strand, 4.0), fine) * (0.4 + 0.8 * mix(0.5, ring, fine)) + 1.6 * exp(-edge * 5.0 / (1.0 + 3.0 * blur))
      : 0.5 * exp(edge * 4.0);
  light *= smoothstep(1.4, 2.6, reach) * smoothstep(1.03, 0.9, along);

  return mix(vec3(1.0, 0.08, 0.5), mix(vec3(0.1, 0.5, 1.0), vec3(1.0, 0.45, 0.1), 0.5 * layer), smoothstep(0.25, 1.0, along)) * light;
}

vec3 cityKoi(vec2 spot, float blur, float age) {
  float reach = length(spot);
  float turn = atan(spot.y, spot.x) - 0.75 * age - 0.6;
  float slot = round(turn / TAU);
  float along = -(turn - slot * TAU) * 6.6 * 0.72;
  float swim = sin(0.42 * along + 6.0 * age) * (0.25 + 0.06 * saturate(-along) * 5.0);
  float across = reach - 6.6 + swim;
  float body = 1.55 * sqrt(max(1.0 - square((along - 1.2) / 5.6), 0.0)) * (along > 1.2 ? 1.0 : smoothstep(-5.2, 1.0, along) * 0.85 + 0.15);
  float tail = along < -3.2 && along > -8.4 ? 0.12 + 0.52 * (-3.2 - along) * (0.75 + 0.35 * cos(6.0 * across / (0.6 - 0.3 * along))) : 0.0;
  vec2 fin = vec2(along - 2.4, abs(across) - 1.3) * rotation2(0.75 + 0.2 * sin(6.0 * age));
  float wing = 1.0 - length(vec2(fin.x / 0.75, (fin.y - 1.2) / 1.7));
  float edge = max(max(body, tail) - abs(across), wing * 0.8);
  float patches = smoothstep(0.5, 0.56, noise(vec2(along * 0.5, across * 0.6) + 4.0));
  vec3 color = mix(vec3(0.5, 0.85, 1.0), vec3(1.0, 0.16, 0.02), body > abs(across) ? patches : 0.35);
  vec2 scale = vec2(along * 1.6, across * 2.2);
  scale.x += 0.5 * mod(floor(scale.y), 2.0);
  float net = smoothstep(0.55, 0.3, length(fract(scale) - vec2(0.2, 0.5)));
  float rays = 0.5 + 0.5 * cos(22.0 * across / (0.6 + 0.3 * abs(along + 3.0)));
  float fine = smoothstep(0.4, 0.08, blur);
  float light = edge > 0.0 ? 0.55 + 0.8 * mix(0.45, body > abs(across) ? net : rays, fine) + 2.0 * exp(-edge * 7.0) : 0.6 * exp(edge * 2.5);
  light *= smoothstep(-9.6, -7.5, along) * smoothstep(8.6, 7.0, along);
  float eye = exp(-square((along - 5.4) / 0.2) - square((abs(across) - 0.75) / 0.2));

  return color * light * (0.8 + 0.3 * sin(9.0 * reach)) + 3.0 * eye;
}

vec4 cityHolograms(Ray ray, float reach, float age) {
  vec4 total = vec4(0.0, 0.0, 0.0, 1.0);

  for (int sheet = 0; sheet < 5; sheet += 1) {
    if (sheet < 3 ? age > 4.1 : sheet == 3 ? age < 2.6 || age > 5.2 : age > 1.6) {
      continue;
    }

    vec3 offset = sheet == 4 ? vec3(0.0, 20.0, -84.0) : vec3(0.0, sheet == 3 ? CITY_KOI : CITY_FLOWER + 2.2 * float(sheet) - 1.5, -10.4);
    float slope = sheet == 4 ? ray.direction.z : ray.direction.y;
    float travel = (sheet == 4 ? offset.z - ray.origin.z : offset.y - ray.origin.y) / (abs(slope) < 0.0001 ? 0.0001 : slope);
    vec3 point = ray.origin + ray.direction * travel - offset;
    float blur = footprint(travel) / max(abs(slope), 0.05);

    if (travel < 0.05 || travel > reach || length(sheet == 4 ? point.xy : point.xz) > (sheet == 4 ? 30.0 : sheet == 3 ? 17.0 : 13.0)) {
      continue;
    }

    vec3 light = vec3(0.0);

    if (sheet == 4) {
      light = cityPortrait(point.xy / 14.0, blur / 14.0, age) * 2.4;
    } else if (sheet == 3) {
      light = cityKoi(point.xz / 1.35, blur / 1.35, age) * 1.7;
    } else {
      light = cityFlower(point.xz, float(sheet), blur, age) * 1.5;
    }

    float shimmer = 0.8 + 0.35 * noise(vec2(age * 13.0, float(sheet)));
    light *=
      shimmer *
      exp(-CITY_HAZE * travel) *
      smoothstep(0.05, 1.5, travel) *
      (0.35 + 0.65 * smoothstep(3.0, 16.0, travel)) *
      (0.85 + 0.4 * cityPulse(age));
    total.rgb += light;
    total.a *= 1.0 - 0.6 * saturate(1.6 * luminance(light));
  }

  return total;
}

vec3 cityRain(Ray ray, float reach, float age) {
  float hang = smoothstep(0.9, 1.7, age) * (1.0 - smoothstep(6.55, 6.95, age));
  float shift = mix(-15.0 * age, cityHeight(age) - 1.1 * age, smoothstep(0.9, 1.7, age));
  shift = mix(shift, -34.0 * age, smoothstep(6.55, 6.95, age));
  float size = 1.6;
  vec3 origin = (ray.origin - vec3(0.0, shift, 0.0)) / size;
  vec3 inverse = 1.0 / (ray.direction + 0.00001);
  vec3 cell = floor(origin);
  vec3 way = sign(inverse);
  vec3 border = (cell + max(way, 0.0) - origin) * inverse;
  vec3 total = vec3(0.0);

  for (int index = 0; index < 6; index += 1) {
    vec3 seed = hash3(cell + 0.5);
    float radius = mix(0.0035, 0.009 + 0.017 * seed.z * seed.z, hang);
    vec3 squash = vec3(1.0, mix(0.012, 0.3 + 0.6 * seed.x, hang), 1.0);
    vec3 offset = (cell + 0.2 + 0.6 * seed - origin) * size * squash;
    vec3 course = ray.direction * squash;
    float along = dot(offset, course) / dot(course, course);
    float width = max(radius, 0.8 * footprint(along));
    float miss = length(offset - along * course) / width;

    if (along > 0.35 && along < reach && miss < 4.0) {
      float rim = smoothstep(1.0, 0.75, miss) * (0.25 + 1.1 * square(miss)) + 0.03 * exp(-miss);
      vec3 hue = mix(cityHue(floor(seed.y * 5.99)), vec3(0.7, 0.8, 1.0), 0.35);
      float glint = 0.5 + 0.5 * sin(3.0 * age + 40.0 * seed.x);
      total += hue * rim * (1.0 + 5.0 * glint * glint) * square(radius / width) * exp(-0.1 * along) * mix(1.6, 6.0, hang);
    }

    vec3 pick = step(border.xyz, min(border.yzx, border.zxy));
    cell += pick * way;
    border += pick * way * inverse;
  }

  return total;
}

vec3 cityMist(vec3 place) {
  float depth = (place.y - CITY_STREET) / 350.0;
  float patches = noise(place * vec3(0.04, 0.018, 0.04));
  vec3 neon = mix(vec3(0.02, 0.3, 0.42), vec3(0.7, 0.05, 0.4), smoothstep(0.35, 0.65, patches));
  vec3 color = mix(vec3(1.1, 0.42, 0.25), neon, smoothstep(0.0, 0.25, depth));
  color = mix(color, vec3(0.03, 0.07, 0.24), smoothstep(0.2, 0.9, depth));

  return color * (0.35 + 1.5 * abs(patches - 0.5) * 2.0);
}

vec4 cityAir(Ray ray, float reach, float age) {
  float clear = exp(-CITY_HAZE * reach);
  vec3 total = vec3(0.0);

  bool echo = pixelWidth > 0.0;
  float share = echo ? 1.0 : 0.5;

  for (int index = 0; index < (echo ? 1 : 2); index += 1) {
    float travel = -log(1.0 - (float(index) + dither) * share * (1.0 - clear)) / CITY_HAZE;
    total += cityMist(ray.origin + ray.direction * travel) * (1.0 - clear) * share;
  }

  float height = age < 3.6 ? CITY_CLOUDS.x : CITY_CLOUDS.y;
  float slope = abs(ray.direction.y) < 0.001 ? 0.001 : ray.direction.y;
  vec2 span = (vec2(-7.0, 7.0) + height - ray.origin.y) / slope;
  span = clamp(vec2(min(span.x, span.y), max(span.x, span.y)), 0.0, min(reach, 420.0));
  float fade = smoothstep(3.6, 4.1, abs(age - 3.6) + 3.6);
  float stride = echo || fade < 0.01 ? 0.0 : (span.y - span.x) / 2.0;
  vec3 tone = mix(
    vec3(0.2, 0.42, 0.75),
    vec3(1.0, 0.32, 0.55),
    smoothstep(0.3, 0.7, noise((ray.origin.xz + ray.direction.xz * span.x) * 0.045))
  );

  for (int index = 0; index < 2 && stride > 0.0; index += 1) {
    float travel = span.x + stride * (float(index) + dither);
    vec3 place = ray.origin + ray.direction * travel;
    float layer = 1.0 - square((place.y - height) / 7.0);
    float billow = fbm(place * vec3(0.075, 0.13, 0.075) + vec3(0.25 * age, -0.1 * age, 0.0), 2);
    float dense = saturate(billow * 3.2 - 1.4) * layer * (0.1 + 0.2 * smoothstep(60.0, 15.0, abs(ray.origin.y - height))) * fade;
    float veil = (1.0 - exp(-dense * stride)) * smoothstep(0.0, 3.0, travel);
    vec3 lit = tone * (0.1 + 1.25 * billow * billow);
    total = mix(total, lit * exp(-CITY_HAZE * travel), veil);
    clear *= 1.0 - veil;
  }

  vec2 course = ray.direction.xz;
  float flat2 = max(dot(course, course), 0.00001);

  vec2 ahead = step(0.0, course) - 1.0;

  for (int index = 0; index < (echo ? 0 : 2); index += 1) {
    vec2 column = index == 0 ? ahead : abs(course.x) > abs(course.y) ? vec2(ahead.x, -1.0 - ahead.y) : vec2(-1.0 - ahead.x, ahead.y);
    float base = CITY_STREET - CITY_TIER * hash1(column + 7.0);
    vec2 way = -2.0 * column - 1.0;
    vec2 rough = CITY_CROSSING + way * vec2(-9.5) - ray.origin.xz;
    float travel = clamp(dot(rough, course) / flat2, 0.0, reach);
    rough -= course * travel;

    if (dot(rough, rough) > 70.0) {
      continue;
    }

    float tier = floor((ray.origin.y + ray.direction.y * travel - base) / CITY_TIER);
    vec4 tower = cityTower(column, tier);
    vec2 offset = tower.xy + way * (tower.zw + 0.4) - ray.origin.xz;
    travel = clamp(dot(offset, course) / flat2, 0.0, reach);
    vec2 miss = offset - course * travel;
    float away = dot(miss, miss);
    float seed = hash1(floor(hash1(vec3(column, tier)) * 99.0));
    float pulse = 0.35 + 1.5 * exp(-6.0 * fract(0.02 * (ray.origin.y + ray.direction.y * travel) + age + seed));
    total +=
      cityHue(floor(seed * 6.0)) *
      pulse *
      exp(-CITY_HAZE * travel) *
      (0.028 / (0.05 + away)) *
      smoothstep(14.0, 0.0, away) /
      sqrt(flat2 + 0.02) *
      step(1.0, tower.z);
  }

  vec3 offset = cityCenter - ray.origin;

  if (cityRing.w > 0.01 && !echo) {
    float travel = offset.y / slope;
    vec3 spot = ray.direction * travel - offset;
    float circle = length(spot.xz);

    if (abs(circle - cityRing.x) < 1.5 && travel > 0.0 && travel < reach) {
      vec2 gap = abs(circle - cityRing.xy);
      vec2 width = vec2(0.012 + 0.7 * footprint(travel));
      vec2 thread = exp(-gap * gap / (width * width)) * 0.012 / width * 4.0 + 0.02 / (0.01 + gap);
      float turn = atan(spot.z, spot.x);
      vec2 pearl = 0.35 + 0.65 * pow(vec2(0.5) + 0.5 * cos(vec2(6.0, 4.0) * (turn - cityRing.z) + vec2(-9.0, 14.0) * age), vec2(4.0));
      vec3 hue = 0.5 + 0.5 * cos(turn + 2.0 * age + vec3(0.0, 2.1, 4.2));
      thread *= pearl * vec2(1.0, step(0.05, cityRing.y));
      total += mix(hue, vec3(1.0), 0.25) * (thread.x + thread.y) * 0.8 * cityRing.w;
    }
  }

  float middle = dot(offset, ray.direction);
  float away = sqrt(max(dot(offset, offset) - middle * middle, 0.0)) + 0.35;
  total += BALL_LIGHT * 0.004 * (atan((reach - middle) / away) + atan(middle / away)) / away;

  return vec4(total, clear);
}

CitySurface cityDeck(CityHit hit, vec3 point, float blur, float age) {
  bool rail = hit.size.x > 100.0;
  vec3 hue = cityHue(hit.seed * 5.0 + 1.0);
  float across = hit.spot.z / hit.size.y;
  float rib = abs(fract(hit.spot.x / 2.4) - 0.5) * 2.4;
  float fine = smoothstep(0.8, 0.1, blur);
  float frame = smoothstep(0.1, 0.16 + blur, rib) * smoothstep(0.08, 0.14 + blur, abs(hit.spot.z)) * step(abs(across), 0.9);
  vec3 stone = vec3(0.05, 0.055, 0.07) * (0.6 + 0.8 * noise(hit.spot.xz * 1.3));
  vec3 color = stone * 0.5;
  float edge = hit.normal.y > 0.5 ? hit.size.y - abs(hit.spot.z) : abs(hit.spot.y + 1.1);

  if (hit.normal.y > 0.5) {
    vec3 place = hit.spot + hit.course * 2.6 / max(-hit.course.y, 0.15);
    float drive = rail ? 46.0 * age * (hit.seed > 2.5 ? -1.0 : 1.0) : 0.0;
    float along = hit.spot.x + drive;
    float train = rail ? step(0.3, fract(along / 110.0)) : 1.0;
    float lane = floor(place.z * 1.4);
    vec2 crowd = vec2(place.x * 0.8 + drive + (hash1(lane) - 0.5) * 3.0 * age, place.z * 1.4);
    vec3 seed = hash3(vec2(floor(crowd.x), lane));
    float people = seed.z < 0.5 ? smoothstep(0.16, 0.24, length((fract(crowd) - 0.3 - 0.4 * seed.xy) / vec2(0.8, 1.4))) : 1.0;
    float lamp = exp(-square(place.z / 0.5)) + 0.35;
    vec3 room =
      mix(vec3(0.75, 0.42, 0.24), vec3(0.2, 0.42, 0.62), step(1.0, mod(hit.seed, 5.0))) *
      lamp *
      (0.15 + 0.85 * people) *
      (0.35 + 0.3 * step(0.5, fract(place.x / 9.6)));
    float brace = abs(abs(fract(hit.spot.x / 4.8) - 0.5) * 2.0 * hit.size.y - abs(hit.spot.z)) - 0.08;
    float glass = frame * smoothstep(0.0, 0.05 + blur, brace) * step(abs(across), 0.84);

    if (rail) {
      float car = abs(fract(along / 11.0) - 0.5) * 11.0;
      float roof = smoothstep(0.05, 0.1 + blur, 5.35 - car) * step(abs(hit.spot.z), 1.3);
      vec3 shell = vec3(0.09, 0.1, 0.13) * (0.6 + 0.4 * smoothstep(0.0, 0.1, abs(fract(car * 1.1) - 0.5)));
      room =
        shell * 2.0 +
        hue * 4.0 * smoothstep(0.1 + blur, 0.03, abs(abs(hit.spot.z) - 1.0)) +
        vec3(1.0, 0.75, 0.45) * 2.0 * smoothstep(0.32, 0.26, abs(hit.spot.z)) * step(0.7, mod(car, 1.5));
      glass = roof * train;
      color = mix(color, vec3(0.25, 0.6, 1.0) * 1.5, smoothstep(0.1 + blur, 0.0, abs(hit.spot.z)) * 0.7);
    }

    color = mix(color, room, mix(0.6, glass, fine) * train);
  } else if (hit.normal.y > -0.5) {
    vec2 pane = vec2(fract(hit.spot.x / 1.2), hit.spot.y);
    color = mix(
      color,
      vec3(0.6, 0.36, 0.2) * (0.05 + square(hash1(floor(hit.spot.x / 1.2) + hit.seed))) * (1.0 - 0.7 * pane.y),
      step(0.1, pane.x) * step(abs(pane.y - 0.3), 0.7)
    );
  }

  color += hue * 7.0 * smoothstep(0.12 + blur, 0.05, abs(edge - 0.12)) * 0.12 / max(0.12, blur) + hue * 0.35 * exp(-2.0 * edge);

  return CitySurface(
    color + ballShine(point, vec3(0.0, 1.0, 0.0), cityCenter) * 0.6,
    vec3(0.0),
    vec3(0.0, 1.0, 0.0),
    0.12 * abs(hit.normal.y),
    0.0
  );
}

CitySurface cityCar(CityHit hit, vec3 normal, vec3 direction, float blur) {
  vec3 hue = cityHue(floor(hit.seed * 13.0));
  vec3 paint =
    fract(hit.seed * 7.0) > 0.6
      ? cityHue(floor(hit.seed * 6.0)) * 0.3
      : mix(vec3(0.03, 0.035, 0.05), vec3(0.3, 0.32, 0.36), step(0.3, fract(hit.seed * 11.0)));
  vec2 spot = vec2(abs(hit.spot.x), hit.spot.z);
  float edge = 0.55 - length(max(abs(hit.spot.xz) - vec2(0.45, 1.8), 0.0));
  vec2 pod = spot - vec2(0.72, spot.y > 0.0 ? 1.45 : -1.45);
  float wheel = length(pod);
  float cabin = boxDistance(spot - vec2(0.0, -0.25), vec2(0.28 - 0.06 * spot.y, 0.85)) - 0.3;
  float frame = min(abs(spot.y + 0.75), abs(spot.y - 0.3)) - 0.05;
  float soft = 0.02 + blur;
  bool top = abs(normal.y) > 0.5;
  vec3 bent = top ? normalize(vec3(hit.spot.x * 0.5 * smoothstep(0.4, 1.0, spot.x), 1.0, hit.spot.z * 0.12)) : normal;
  vec3 glow = vec3(0.0);
  float seam = smoothstep(soft, 0.0, abs(spot.x - 0.5)) * step(0.9, abs(spot.y)) + smoothstep(soft, 0.0, abs(abs(spot.y) - 1.05));
  paint *= 1.0 - 0.6 * saturate(seam);

  if (top) {
    paint = mix(paint, vec3(0.01, 0.012, 0.02), smoothstep(soft, 0.0, cabin) * smoothstep(-soft, soft, frame));
    glow = hue * 3.0 * smoothstep(0.1, 0.0, abs(wheel - 0.24));
    paint *= smoothstep(0.34, 0.34 + soft, wheel);
    glow += hue * 5.0 * smoothstep(0.06 + soft, 0.02, abs(spot.y + 0.25)) * step(spot.x, 0.24);
  } else {
    glow += hue * 3.0 * smoothstep(0.09, 0.03, abs(hit.spot.y + 0.1));
  }

  glow +=
    vec3(1.0, 0.05, 0.03) * 9.0 * smoothstep(-2.12, -2.2, spot.y) * step(0.25, spot.x) +
    vec3(0.8, 0.92, 1.0) * 10.0 * smoothstep(2.12, 2.2, spot.y) * step(0.3, spot.x);

  float rim = 0.35 + 0.65 * smoothstep(0.0, 0.2, edge + (top ? 0.0 : 1.0));

  return CitySurface((glow + paint * 0.12) * rim, paint * 2.5 * rim, bent, 0.06 + 0.5 * fresnel(-dot(direction, bent), 0.05), 0.0);
}

vec4 cityCrowd(vec2 spot, float blur, float age) {
  vec2 local = spot - vec2(0.0, -10.4);
  vec2 street = abs(spot - CITY_CROSSING);
  float lane = floor(spot.y / 1.35);
  float walk = (hash1(lane) - 0.5) * 2.2 * age;
  vec2 grid = vec2((spot.x + walk) / 1.35, spot.y / 1.35);
  vec2 cell = floor(grid);
  vec3 seed = hash3(cell + 3.0);
  vec2 offset = (fract(grid) - 0.5 - 0.3 * (seed.xy - 0.5)) * 1.35;
  vec2 middle = local - offset;
  float crowd = min(street.x, street.y) < 9.5 ? 0.62 : 0.0;
  crowd = max(street.x, street.y) > 13.0 ? 0.55 * step(5.2, min(street.x, street.y)) : crowd;
  crowd = length(middle) < 6.5 ? 0.92 : crowd;

  if (seed.z > crowd || length(middle) < 3.7) {
    return vec4(0.0);
  }

  float reach = length(offset);
  float turn = atan(offset.y, offset.x) + seed.x * 6.0 + 0.3 * sin(age + 9.0 * seed.y);
  float fold = abs(fract(turn / TAU * 8.0) - 0.5);
  float radius = 0.56 + 0.07 * seed.y;
  float cover = smoothstep(0.0, -0.02 - blur, reach - radius * (0.93 + 0.14 * fold));
  vec3 hue = seed.y < 0.35 ? vec3(0.7, 0.8, 0.9) : seed.y < 0.6 ? vec3(0.03, 0.03, 0.04) : cityHue(floor(seed.x * 6.0));
  float rib = smoothstep(0.02 + blur, 0.0, (0.5 - fold) * reach * TAU / 8.0);
  vec2 slope = offset / max(reach, 0.01);
  float door = saturate(0.35 - 0.65 * dot(slope, normalize(middle))) * 9.0 / (1.0 + 0.3 * dot(middle, middle));
  vec3 light = MARBLE_COLORS[7] * door + vec3(0.55, 0.24, 0.34) * (0.5 + 0.5 * slope.x) + vec3(0.06, 0.1, 0.2);

  return vec4(
    hue * light * (0.5 + 0.4 * reach / radius) * (1.0 - 0.5 * rib) +
      0.9 * light * pow(saturate(1.0 - 2.2 * length(offset / radius - vec2(0.3, -0.35))), 2.0),
    cover
  );
}

vec4 cityGround(vec2 spot, float blur, float age) {
  vec2 street = spot - CITY_CROSSING;
  vec2 side = abs(street);
  bool swap = side.x < side.y;
  float along = swap ? side.y : side.x;
  float across = swap ? street.x : street.y;
  float wet = fbm(spot * 0.42, 3);
  float pool = smoothstep(0.5, 0.57, wet);
  float grain = noise(spot * 7.0);
  vec3 color = vec3(0.035, 0.037, 0.045) * (0.6 + 0.8 * grain);
  float stripe =
    smoothstep(0.24 - blur, 0.24 + blur, abs(fract(across / 1.3) - 0.5)) * step(8.2, along) * step(along, 12.6) * step(abs(across), 6.4);
  vec2 slant = vec2(street.x + street.y, street.x - street.y) * 0.7071;
  float scramble =
    smoothstep(0.24 - blur, 0.24 + blur, abs(fract(max(abs(slant.x), abs(slant.y)) / 1.3) - 0.5)) *
    step(min(abs(slant.x), abs(slant.y)), 1.9) *
    step(max(side.x, side.y), 7.6);
  color = mix(color, vec3(0.42, 0.42, 0.4) * (0.5 + 0.6 * grain), max(stripe, scramble) * (0.9 - 0.4 * pool));
  float lane = smoothstep(0.1 + blur, 0.05, abs(across)) * step(14.0, along) * step(0.4, fract(along / 5.0));
  color = mix(color, vec3(0.5, 0.4, 0.1), lane);
  vec2 drop = spot / 0.7;
  vec2 seed = hash2(floor(drop));
  float beat = fract(1.7 * age + seed.x * 7.0 + seed.y);
  float splash = abs(length(fract(drop) - 0.3 - 0.4 * seed) - 0.3 * beat);
  color += vec3(0.35, 0.4, 0.55) * smoothstep(0.05 + 2.0 * blur, 0.0, splash) * square(1.0 - beat) * step(blur, 0.05);
  float walk = step(6.6, abs(across)) * step(8.2, along);
  color = mix(color, vec3(0.09, 0.085, 0.08) * (0.5 + hash1(floor(spot / 0.9))), walk);

  return vec4(color, pool);
}

CitySurface cityStreet(vec3 point, float blur, float age, out float mirror) {
  vec4 surface = cityGround(point.xz, blur, age);
  vec2 local = point.xz - vec2(0.0, -10.4);
  float away = max(length(local) - 1.8, 0.0);
  vec3 light = MARBLE_COLORS[7] * 2.5 / (0.6 + away * away);
  vec2 stall = abs(point.xz - CITY_CROSSING);
  light += vec3(1.0, 0.45, 0.12) * 5.0 * smoothstep(5.5, 9.0, min(stall.x, stall.y)) * square(noise(point.xz * 0.35));
  vec3 color = surface.rgb * light;
  vec2 flow = stall.x < stall.y ? vec2(point.x, point.z) : vec2(point.z - CITY_CROSSING.y, point.x);
  float heading = flow.x < 0.0 ? -1.0 : 1.0;
  float lane = abs(flow.x) < 3.3 ? 1.75 : 4.7;
  float drive = flow.y * heading / 8.0 - (0.35 + 0.1 * lane) * age;
  float seed = hash1(vec2(floor(drive), lane * heading));
  vec2 spot = vec2(abs(flow.x) - lane, (fract(drive) - 0.5) * 8.0 + 2.0 * seed - 1.0);
  float body = boxDistance(spot, vec2(0.6, 1.8)) - 0.35;
  float street = step(14.0, max(stall.x, stall.y)) * step(0.3, seed) * step(abs(flow.x), 6.4);
  float lamps = exp(-square((abs(spot.x) - 0.6) / (0.17 + blur)));
  vec3 beams =
    vec3(1.0, 0.9, 0.75) *
    (6.0 * lamps * exp(-square((spot.y - 2.15) / 0.22)) +
      1.2 * smoothstep(1.4, 0.0, abs(spot.x)) * smoothstep(1.8, 2.2, spot.y) * exp(-0.6 * max(spot.y - 2.0, 0.0)));
  beams +=
    vec3(1.0, 0.06, 0.03) *
    (5.0 * lamps * exp(-square((spot.y + 2.2) / 0.3)) + 0.8 * exp(-square(spot.x / 1.1) - square((spot.y + 2.6) / 0.8)));
  color = mix(
    color,
    cityHue(floor(seed * 40.0)) * (0.05 + 0.12 * step(0.25, abs(spot.y + 0.3) - 0.4)),
    smoothstep(0.05 + blur, 0.0, body) * street
  );

  color += beams * street;
  color +=
    vec3(1.6, 0.62, 0.24) * smoothstep(5.0, 8.0, min(stall.x, stall.y)) * square(noise(point.xz * 0.3)) * 2.0 * smoothstep(0.05, 0.4, blur);
  mirror = 0.3 * surface.a * smoothstep(0.035, 0.012, blur) * (1.0 - street * smoothstep(0.1, 0.0, body));
  vec2 ripple = vec2(0.0);

  if (mirror > 0.0) {
    ripple = (vec2(noise(point.xz * 1.6 + age), noise(point.zx * 1.6 - age)) - 0.5) * 0.03;
  }

  return CitySurface(color, surface.rgb * 1.6, normalize(vec3(ripple, 1.0).xzy), 0.05 + 0.1 * surface.a, 0.25);
}

vec4 cityTrace(Ray ray, float limit, float age) {
  float ground = groundReach(ray, CITY_STREET);
  float stop = min(min(limit, ground), 900.0);
  CityHit hit = cityTowers(ray, stop);
  vec3 glare = vec3(0.0);
  bool bent = pixelAngle > CITY_BENT;

  if (!bent) {
    cityBridges(ray, hit);
    glare = cityTraffic(ray, age, hit);
  }

  float canopy = groundReach(ray, CITY_STREET + 2.0);
  vec4 crowd = vec4(0.0);

  if (!bent && canopy < hit.reach && canopy < 160.0 && ray.direction.y < 0.0) {
    crowd = cityCrowd(ray.origin.xz + ray.direction.xz * canopy, footprint(canopy), age);
  }

  if (hit.type == CITY_NOTHING && stop < min(limit, 900.0)) {
    hit.type = CITY_GROUND;
  }

  float reach = hit.reach;
  float blur = footprint(reach);
  vec3 point = ray.origin + ray.direction * reach;
  CitySurface surface = CitySurface(vec3(0.0), vec3(0.0), vec3(0.0, 1.0, 0.0), 0.0, 1.0);
  float mirror = 0.0;

  if (hit.type == CITY_ROOF) {
    surface = cityRoof(hit, ray, blur, age);
    reach = hit.reach;
    point = ray.origin + ray.direction * reach;
  }

  vec4 air = cityAir(ray, reach, age);
  vec4 hologram = cityHolograms(ray, reach, age);
  air.rgb = (air.rgb + glare) * hologram.a + hologram.rgb;
  air.a *= hologram.a;

  if (pixelWidth == 0.0) {
    air.rgb += cityRain(ray, reach, age);
  }

  if (hit.type == CITY_NOTHING) {
    return limit < FAR
      ? air
      : vec4(air.rgb + air.a * vec3(0.1, 0.04, 0.12), 0.0);
  }

  if (hit.type == CITY_GROUND) {
    surface = cityStreet(point, blur, age, mirror);
  } else if (hit.type == CITY_TUBE) {
    surface.glow = cityHue(floor(hash1(floor(hit.seed * 99.0)) * 6.0)) * 11.0 * hit.spot.y;
  } else if (hit.type == CITY_MAST) {
    surface.glow = vec3(0.02) + vec3(1.0, 0.05, 0.03) * 6.0 * step(0.9, fract(point.y / 13.0)) * cityPulse(age);
  } else if (hit.type == CITY_BRIDGE) {
    surface = cityDeck(hit, point, blur, age);
  } else if (hit.type == CITY_CAR) {
    surface = cityCar(hit, hit.side > 0.5 ? hit.normal.zyx : hit.normal, ray.direction, blur);
  } else if (hit.type != CITY_ROOF) {
    vec3 normal = abs(hit.side) < 1.5 ? vec3(hit.side * hit.normal.z, hit.normal.yx) : vec3(hit.normal.xy, 0.5 * hit.side * hit.normal.z);
    surface = cityFacade(hit, point, normal, ray.direction, blur, age);
  }

  sceneReach = reach;
  sceneMirror = reflect(ray.direction, surface.normal);
  vec3 color = surface.glow;

  if (surface.gloss > 0.0) {
    color += surface.paint * cityEcho(point, normalize(surface.normal + vec3(0.0, -0.25, 0.0)), 1.0);
    color += surface.gloss * cityEcho(point, sceneMirror, surface.rough);
  }

  color = mix(color, crowd.rgb, crowd.a);
  mirror *= 1.0 - crowd.a;

  if (mirror < 0.04) {
    sceneMirror = vec3(0.0);
  }

  return vec4(air.rgb + air.a * color, air.a * mirror * step(0.04, mirror));
}
