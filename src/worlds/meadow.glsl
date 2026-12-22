#define meadowDropA stateA
#define meadowDropB stateB
#define meadowDropC stateC
#define meadowDropD stateD
#define meadowDropE stateE
#define meadowDropF stateF
#define meadowDropG stateG
#define meadowCenter stateH.xyz
#define meadowReach stateH.w
#define meadowLocal stateI.xyz
#define meadowCore stateI.w
#define meadowMelt stateJ.x
#define meadowSwirl stateJ.y
#define meadowSize stateJ.z

const int MEADOW_DROPS = 7;
const int MEADOW_TREES = 7;
const int MEADOW_BUTTERFLIES = 4;
const vec3 MEADOW_SUN = vec3(0.06937, 0.11397, -0.99106);
const vec3 MEADOW_SUN_COLOR = vec3(1.0, 0.5, 0.15);
const vec3 MEADOW_SHADE = vec3(0.1, 0.17, 0.3);
const vec3 MEADOW_DOOR = vec3(-4.0, -3.7, -82.0);
const float MEADOW_LAKE = -7.0;
// distance between two rows of blades and between two blades of a row
const float MEADOW_ROW = 0.155;
const float MEADOW_CELL = 0.125;
// distance between two flowers of a row
const float MEADOW_BED = 0.6;
// beyond this distance the blades have merged into a carpet
const float MEADOW_CARPET = 38.0;
// age when the dewdrop bursts, when the drops leap and when they are one again
const float MEADOW_BURST = 2.0;
const float MEADOW_LEAP = 3.4;
const float MEADOW_JOIN = 6.95;
const vec3 MEADOW_LIGHTS[MEADOW_DROPS] = vec3[](
  vec3(1.0, 0.7, 0.25), vec3(1.0, 0.22, 0.12), vec3(0.3, 0.5, 1.0), vec3(0.65, 1.0, 0.25), vec3(1.0, 0.35, 0.7), vec3(0.25, 0.9, 0.85),
  vec3(1.0, 0.85, 0.5)
);
// place beside and ahead of the centre, phase of the hop, radius
const vec4 MEADOW_HABIT[MEADOW_DROPS] = vec4[](
  vec4(-0.7, 0.35, 0.1, 0.19), vec4(0.1, 0.6, 0.47, 0.165), vec4(0.7, 0.2, 0.85, 0.2), vec4(-0.35, -0.35, 0.22, 0.155),
  vec4(0.45, -0.45, 0.6, 0.18), vec4(-0.95, -0.15, 0.97, 0.16), vec4(0.02, 0.0, 0.35, 0.2)
);
// foot of the trunk, height
const vec3 MEADOW_TREE[MEADOW_TREES] = vec3[](
  vec3(-36.0, -66.0, 10.0), vec3(38.0, -76.0, 13.0), vec3(-98.0, -128.0, 17.0), vec3(112.0, -146.0, 19.0), vec3(-124.0, -178.0, 21.0),
  vec3(24.0, -61.0, 8.0), vec3(134.0, -205.0, 22.0)
);
const vec3 MEADOW_WINGS[MEADOW_BUTTERFLIES] = vec3[](
  vec3(0.95, 1.25, -8.2), vec3(-0.2, 1.75, -14.0), vec3(1.0, 5.2, -39.0), vec3(-3.8, 3.4, -47.0)
);

float meadowLane(float depth) {
  return 1.1 * smoothstep(5.0, 15.0, depth) - 2.3 * smoothstep(14.0, 31.0, depth) - 2.8 * smoothstep(36.0, 70.0, depth);
}

float meadowSlope(float depth) {
  return -0.2 + 1.95 * smoothstep(4.0, 33.0, depth) - 8.0 * smoothstep(35.0, 72.0, depth);
}

float meadowGround(vec2 position) {
  float depth = -position.y;
  float side = abs(position.x - MEADOW_DOOR.x * ramp(10.0, 70.0, depth));
  float height = meadowSlope(depth);

  if (depth > 80.0) {
    height += 9.0 * smoothstep(390.0, 520.0, depth) - 4.0 * smoothstep(88.0 + 9.0 * sin(position.x * 0.045), 112.0, depth);
  }

  if (side > 4.0) {
    height += smoothstep(4.0, 30.0, side) * 1.1 * sin(position.x * 0.13 - depth * 0.05 + 0.7) * sin(depth * 0.09 + 0.6);
  }

  if (side > 14.0) {
    float shore = smoothstep(40.0, 150.0, side + 14.0 * sin(depth * 0.021));
    height += shore * smoothstep(30.0, 90.0, depth) * (10.0 + 4.0 * sin(position.x * 0.05) * sin(depth * 0.043 + 1.0));
  }

  return height;
}

float meadowCanopy(float depth) {
  return 1.05 + 0.15 * smoothstep(6.0, 14.0, depth) - 0.58 * smoothstep(58.0, 74.0, depth);
}

float meadowDrift(vec2 position) {
  float bed = sin(position.x * 0.55 + 1.3 * sin(position.y * 0.37)) * sin(position.y * 0.43 + 0.8 * sin(position.x * 0.29 + 1.0));

  return bed * smoothstep(2.5, 4.0, length(position - MEADOW_DOOR.xz));
}

vec2 meadowWind(vec2 position, float age) {
  vec2 wave = position * vec2(0.42, 0.3) + vec2(-1.5, 1.1) * age;
  float gust = 0.5 + 0.5 * sin(wave.x + 1.7 * sin(wave.y * 0.6)) * sin(wave.y + 0.4 * wave.x);

  return vec2(0.3, 0.13) * (0.15 + gust);
}

vec3 meadowPath(float age) {
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 1.45, -3.2, 0.0), vec4(0.0, 0.98, -10.8, 1.0), vec4(0.0, 1.33, -15.8, 2.0), vec4(0.0, 2.1, -21.4, 3.0),
  vec4(0.0, 3.9, -26.8, 3.6), vec4(0.0, 6.0, -36.8, 4.4), vec4(0.0, -1.9, -64.5, 6.2),
  vec4(0.0, MEADOW_DOOR.y - 0.35, MEADOW_DOOR.z - 3.2, 8.0)
  );
  vec3 center = pathAt(keys, vec3(0.0, 0.0, -DOOR_SPEED), vec3(0.0, 0.0, -DOOR_SPEED), age);
  center.x += meadowLane(-center.z);

  return center;
}

Camera meadowCamera(float age) {
  vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(0.0, 1.2, -7.2, 1.0), vec4(-0.08, 0.95, -12.45, 2.0), vec4(0.1, 1.5, -17.2, 3.0),
  vec4(0.2, 2.75, -22.6, 3.6), vec4(0.3, 4.9, -34.0, 4.5), vec4(0.0, -0.4, -57.5, 6.0), vec4(0.0, MEADOW_DOOR.yz, 8.0)
  );
  vec3 origin = pathAt(keys, vec3(0.0, 0.0, -DOOR_SPEED), vec3(0.0, 0.0, -DOOR_SPEED), age);
  origin.x += meadowLane(-origin.z);
  float follow = smoothstep(0.0, 1.4, age) * (1.0 - smoothstep(6.3, 7.9, age));
  vec3 aim = meadowPath(age) + vec3(0.3, 0.45, 0.0) - origin;
  aim = mix(vec3(0.0, 0.0, -5.0), aim, 0.8 * follow);
  float roll = 0.09 * follow * sin(1.9 * age - 0.6);

  return lookAt(origin, origin + aim, vec3(roll, 1.0, 0.0), FOCAL);
}

float meadowHop(float age) {
  return 2.6 + 1.45 * (age - MEADOW_BURST);
}

vec4 meadowDrop(int index, float age) {
  vec4 habit = MEADOW_HABIT[index];
  float late = MEADOW_LEAP + 0.05 * float(index % 4);
  float lift = smoothstep(late, late + 0.75, age);
  float angle = float(index) * TAU / float(MEADOW_DROPS);
  vec4 drop = vec4(0.0);

  if (age < MEADOW_LEAP + 0.9) {
    float apart = smoothstep(MEADOW_BURST - 0.03, MEADOW_BURST + 0.45, age);
    float part = fract((age - MEADOW_BURST) * 2.0 + habit.z);
    float flight = ramp(0.32, 1.0, part);
    float along = 0.18 * smoothstep(0.0, 0.32, part) + 0.82 * mix(flight, smoothstep(0.0, 1.0, flight), 0.4);
    float ahead = habit.y + meadowHop(age) * (along - part);
    vec3 place = vec3(meadowLocal.x * ahead + habit.x, meadowLocal.y + meadowLocal.z * ahead + 1.1 - meadowCenter.y, -ahead);
    place.y += 3.0 * flight * (1.0 - flight) - 0.26 * sin(PI * saturate(part / 0.32));
    vec3 cluster = vec3(cos(angle), sin(angle), 0.4 * cos(3.0 * angle)) * 0.2;
    drop.xyz = mix(cluster, place, apart) + cluster * 3.5 * apart * (1.0 - apart);
    drop.w = (1.0 - 2.0 * flight) * smoothstep(0.0, 0.2, flight) * smoothstep(1.0, 0.8, flight) * apart * (1.0 - lift);
  }

  if (age > MEADOW_LEAP) {
    float fold = smoothstep(5.9, MEADOW_JOIN + 0.05, age);
    float turn = angle + 2.1 * (age - 4.0) + 5.0 * fold * fold;
    vec2 wheel = vec2(cos(turn), sin(turn));
    float wide = mix(1.0 + 0.2 * sin(2.0 * angle + 1.7 * age), 0.12, fold);
    vec3 ring = vec3(wheel.x, wheel.y * (1.1 - 0.45 * wheel.y * wheel.y), 0.34 * wheel.y + 0.43 * wheel.x);
    drop.xyz = mix(drop.xyz, ring * wide, lift);
  }

  return drop;
}

Marble meadowBall(float age) {
  float watery = smoothstep(0.3, 1.2, age) * (1.0 - smoothstep(6.9, 7.4, age));

  meadowCenter = meadowPath(age);
  meadowReach = BALL_RADIUS;

  if (age <= 0.3 || age >= 7.4) {
    return glassMarble(meadowCenter);
  }

  meadowCore =
    BALL_RADIUS *
    (1.0 - smoothstep(MEADOW_BURST - 0.02, MEADOW_BURST + 0.22, age) + smoothstep(MEADOW_JOIN - 0.3, MEADOW_JOIN + 0.12, age));
  meadowMelt = 0.02 + 0.3 * (1.0 - smoothstep(MEADOW_BURST, MEADOW_BURST + 0.4, age) + smoothstep(MEADOW_JOIN - 0.6, MEADOW_JOIN, age));
  float reach = meadowCore * 1.3;

  if (age > MEADOW_BURST - 0.03 && age < MEADOW_JOIN + 0.2) {
    float depth = -meadowCenter.z;
    float ground = meadowSlope(depth);
    meadowLocal = vec3(2.0 * (meadowLane(depth + 0.5) - meadowCenter.x), ground, 2.0 * (meadowSlope(depth + 0.5) - ground));
    meadowSwirl = 0.3 * smoothstep(MEADOW_LEAP + 0.2, MEADOW_LEAP + 0.9, age);
    meadowSize = 1.0 + 0.32 * smoothstep(MEADOW_LEAP, MEADOW_LEAP + 0.8, age) * (1.0 - smoothstep(6.0, 6.9, age));
    meadowDropA = meadowDrop(0, age);
    meadowDropB = meadowDrop(1, age);
    meadowDropC = meadowDrop(2, age);
    meadowDropD = meadowDrop(3, age);
    meadowDropE = meadowDrop(4, age);
    meadowDropF = meadowDrop(5, age);
    meadowDropG = meadowDrop(6, age);
    float widest = max(
      max(dot(meadowDropA.xyz, meadowDropA.xyz), dot(meadowDropB.xyz, meadowDropB.xyz)),
      dot(meadowDropC.xyz, meadowDropC.xyz)
    );
    widest = max(widest, max(dot(meadowDropD.xyz, meadowDropD.xyz), dot(meadowDropE.xyz, meadowDropE.xyz)));
    widest = max(widest, max(dot(meadowDropF.xyz, meadowDropF.xyz), dot(meadowDropG.xyz, meadowDropG.xyz)));
    reach = max(reach, sqrt(widest) + 0.29);
  }

  meadowReach = reach;

  return Marble(meadowCenter, reach, mix(1.45, 1.36, watery));
}

void meadowBead(inout Part blob, vec3 point, vec4 drop, int index) {
  vec3 pull = meadowSwirl * vec3(-drop.y, drop.x, 0.0) + vec3(0.0, 0.5 * drop.w, -0.25 * abs(drop.w));
  vec3 offset = point - drop.xyz;
  offset -= pull * dot(offset, pull);
  float radius = MEADOW_HABIT[index].w * meadowSize;
  float gap = length(offset) - radius * (1.0 - 0.35 * dot(pull, pull));
  float share = saturate(0.5 + 0.5 * (blob.gap - gap) / meadowMelt);
  blob.gap = mix(blob.gap, gap, share) - 0.5 * meadowMelt * share * (1.0 - share);
  blob.light = mix(blob.light, MEADOW_LIGHTS[index], share);
  blob.depth = mix(blob.depth, radius, share);
}

Part meadowShape(vec3 point, float age) {
  if (age <= 0.3 || age >= 7.4) {
    return wholeMarble(point);
  }

  Part blob = glassPart(FAR, BALL_RADIUS, BALL_LIGHT);

  if (meadowCore > 0.01) {
    float size = length(point);
    float along = dot(point, vec3(0.0, 0.29, -0.957)) / max(size, 0.001);
    float drop = point.y / max(size, 0.001);
    float early = smoothstep(0.3, 1.0, age) * (1.0 - smoothstep(6.0, 6.5, age));
    float late = smoothstep(6.0, 6.5, age) * (1.0 - smoothstep(7.0, 7.4, age));
    float pulse = early * (0.1 * sin(11.0 * age) + 0.12 * smoothstep(1.6, 1.95, age)) + late * 0.17 * cos(21.0 * (age - MEADOW_JOIN));
    float surface =
      1.0 + pulse * (1.5 * along * along - 0.5) + 0.05 * (early + late) * sin(8.0 * age + 1.0) * drop * (2.5 * drop * drop - 1.5);
    surface -= 0.09 * early * drop;
    blob.gap = (size - meadowCore * surface) * 0.86;
  }

  if (age > MEADOW_BURST - 0.03 && age < MEADOW_JOIN + 0.2) {
    meadowBead(blob, point, meadowDropA, 0);
    meadowBead(blob, point, meadowDropB, 1);
    meadowBead(blob, point, meadowDropC, 2);
    meadowBead(blob, point, meadowDropD, 3);
    meadowBead(blob, point, meadowDropE, 4);
    meadowBead(blob, point, meadowDropF, 5);
    meadowBead(blob, point, meadowDropG, 6);
    blob.light *= mix(1.7, 0.8, smoothstep(0.0, 0.3, meadowCore));
  }

  return blob;
}

Door meadowDoor() {
  return Door(MEADOW_DOOR, mat3(1.0));
}

vec3 meadowHaze(float toSun) {
  float away = 1.0 - toSun;

  return vec3(0.16, 0.12, 0.21) + MEADOW_SUN_COLOR * (0.6 * exp(-4.0 * away) + 1.1 * exp(-32.0 * away));
}

float meadowRidge(float around, float scale, float seed) {
  float place = around * scale + seed;

  return 0.55 * (1.0 - abs(2.0 * noise(place) - 1.0)) +
  0.26 * (1.0 - abs(2.0 * noise(place * 2.3 + 5.0) - 1.0)) +
  0.19 * noise(place * 6.3);
}

vec3 meadowSky(vec3 direction, float age) {
  float toSun = dot(direction, MEADOW_SUN);
  float away = 1.0 - toSun;
  float height = direction.y / max(length(direction.xz), 0.05);
  float around = atan(direction.x, -direction.z);
  float rise = saturate(direction.y * 1.7);
  vec3 color = mix(vec3(0.62, 0.25, 0.25), vec3(1.7, 0.62, 0.1), exp(-2.8 * away));
  color = mix(color, vec3(0.26, 0.19, 0.36) + vec3(0.6, 0.2, 0.0) * exp(-4.0 * away), smoothstep(0.0, 0.34, rise));
  color = mix(color, vec3(0.012, 0.075, 0.3), smoothstep(0.12, 0.95, rise));

  if (direction.y > 0.02) {
    vec2 spot = direction.xz / (direction.y + 0.12);
    float cloud = fbm(spot * vec2(0.5, 1.6) + vec2(0.02 * age, 3.0) + 0.35 * sin(1.3 * spot.yx + 0.7 * spot), 4);
    float thin = smoothstep(0.44, 0.76, cloud) * smoothstep(0.02, 0.14, direction.y);
    vec3 lit = mix(vec3(1.05, 0.36, 0.4), vec3(3.4, 1.15, 0.24), exp(-4.0 * away));
    color = mix(color, lit * (0.2 + 1.3 * cloud * cloud), thin * (0.55 + 0.4 * exp(-3.0 * away)));
  }

  float angle = sqrt(max(2.0 * away, 0.0));
  color += vec3(1.0, 0.75, 0.4) * 42.0 * smoothstep(0.041, 0.037, angle);
  color += MEADOW_SUN_COLOR * (3.4 * exp(-angle / 0.035) + 0.9 * exp(-angle / 0.14));
  float saddle = 0.4 + 0.6 * smoothstep(0.05, 0.6, abs(around - 0.07));

  for (int layer = 0; layer < 3 && height < 0.24; layer += 1) {
    float near = 0.5 * float(layer);
    float ridge =
      meadowRidge(around, mix(4.0, 9.0, near), 11.0 + 17.0 * float(layer)) * mix(0.225, 0.052, sqrt(near)) * mix(saddle, 1.0, near) - 0.008;
    float below = ridge - height;

    if (below > -0.002) {
      float fold = noise(vec2(around * 38.0 + 70.0 * below, 6.0 * near)) - noise(vec2(around * 45.0 - 60.0 * below, 9.0 + near));
      float grain = noise(vec2(around * 160.0 + 90.0 * below, height * 190.0 - 60.0 * around));
      vec3 rock = mix(vec3(0.04, 0.075, 0.2), vec3(0.01, 0.03, 0.05), near) * (0.75 + 0.9 * fold + 0.7 * grain);
      float snow = (1.0 - near) * smoothstep(0.07, 0.125, height + 0.05 * fold) * smoothstep(-0.25, 0.25, fold + 0.5 * grain - 0.2);
      rock = mix(rock, vec3(0.5, 0.3, 0.34) * (0.75 + 0.8 * fold + 0.3 * grain), 0.85 * snow);
      float veil = mix(0.52, 0.2, near) + 0.4 * exp(-max(height, 0.0) / 0.018);
      rock = mix(rock, meadowHaze(toSun), saturate(veil));
      rock += MEADOW_SUN_COLOR * exp(-max(below, 0.0) / 0.003) * exp(-22.0 * away);
      color = mix(color, rock, smoothstep(-0.0012, 0.0012, below));
    }
  }

  return color;
}

float meadowShaft(vec3 position, float age) {
  vec2 across = vec2(position.x + position.z * 0.07, position.y + position.z * 0.115);
  float leaf = noise(vec2(across.x * 4.3 + 0.35 * sin(1.3 * age) + 0.5 * sin(0.6 * position.z), across.y * 1.7 + 0.2 * age));

  return smoothstep(0.3, 0.74, leaf);
}

vec3 meadowStrand(vec3 offset, vec3 rise, vec3 bend, vec3 right, vec3 over, float guess) {
  vec2 start = vec2(dot(offset, right), dot(offset, over));
  vec2 straight = vec2(dot(rise, right), dot(rise, over));
  vec2 curve = vec2(dot(bend, right), dot(bend, over));
  float along = guess;
  vec2 spot = start + along * (straight + along * curve);
  vec2 slope = straight + 2.0 * along * curve;

  for (int index = 0; index < 2; index += 1) {
    along = clamp(along - dot(spot, slope) / (dot(slope, slope) + 1e-5), 0.0, 1.0);
    spot = start + along * (straight + along * curve);
    slope = straight + 2.0 * along * curve;
  }

  return vec3(along, length(spot) * sign(spot.x * slope.y - spot.y * slope.x), length(slope));
}

vec3 meadowBladeColor(vec3 position, vec2 strand, float level, float bright, float through, vec4 seeds, float shaft, float blur) {
  float along = strand.x;
  float side = strand.y;
  float dry = smoothstep(0.8, 0.9, seeds.z);
  vec3 leaf = mix(vec3(0.13, 0.4, 0.025), vec3(0.56, 0.62, 0.05), saturate(seeds.w * 0.8 + 0.5 * along * along));
  leaf = mix(leaf, vec3(0.8, 0.6, 0.27), dry);
  float fine = smoothstep(0.012, 0.003, blur);
  float rib = smoothstep(0.16, 0.05, abs(side));
  float veins = 1.0 - fine * (0.16 + 0.16 * cos(side * 21.0)) * (1.0 - rib);
  float light = mix(0.16, 1.0, shaft) * level * (0.15 + 0.85 * level);
  vec3 color = leaf * MEADOW_SUN_COLOR * vec3(1.0, 1.35, 1.0) * (3.4 * through * light * veins * (1.0 - 0.45 * rib * fine));
  float edge = smoothstep(0.55, 1.0, abs(side));
  color += MEADOW_SUN_COLOR * (edge * edge * light * (0.1 + 3.4 * bright));
  color += leaf * MEADOW_SHADE * (0.12 + 0.75 * level * level) * (1.0 + 0.5 * side);
  vec3 offset = position - meadowCenter;
  color += leaf * BALL_LIGHT * (0.5 / (dot(offset, offset) + 0.12));

  return color;
}

vec4 meadowFlower(Ray ray, vec3 center, vec4 seeds, float toSun, float kind, float light, float blur) {
  bool poppy = kind < 0.5;
  bool daisy = kind > 0.5 && kind < 1.5;
  float radius = poppy ? 0.135 + 0.045 * seeds.x : daisy ? 0.17 : 0.115;
  float open = poppy ? 1.95 : daisy ? 0.68 : 1.15;
  vec3 axis = normalize(vec3(seeds.y - 0.5, 0.75, 0.55 * seeds.z - 0.15));
  vec3 across = normalize(cross(axis, vec3(0.0, 0.3, 1.0)));
  vec3 beside = cross(axis, across);
  float forward = square(saturate(toSun));
  float glow = light * (0.2 + 0.6 * forward + 1.6 * square(square(square(forward))));
  vec3 middle = center + axis * radius * 0.9;
  vec2 span = sphereSpan(ray, middle, radius);
  vec4 result = vec4(0.0);
  blur /= radius * open;

  for (int index = 0; index < 2 && span.x < span.y; index += 1) {
    vec3 local = (ray.origin + ray.direction * (index == 0 ? span.x : span.y) - middle) / radius;
    float place = acos(clamp(-dot(local, axis), -1.0, 1.0)) / open;

    if (place > 1.15) {
      continue;
    }

    float turn = atan(dot(local, across), dot(local, beside));
    float petal = abs(sin((poppy ? 2.0 : daisy ? 8.0 : 4.5) * turn + 6.0 * seeds.w));
    float crinkle = noise(vec2(turn * 5.0 + 9.0 * seeds.x, 2.5 * place));
    float fine = smoothstep(0.06, 0.015, blur);
    float vein = 0.86 + 0.3 * (noise(vec2(turn * 26.0, place * 2.0)) - 0.5) * fine + 0.3 * (crinkle - 0.5);
    float border = poppy
      ? 0.76 + 0.2 * sqrt(petal) + 0.16 * (crinkle - 0.5)
      : 0.6 + 0.4 * sqrt(petal) - (daisy ? 0.0 : 0.14 * abs(sin(22.5 * turn)));
    float cover = smoothstep(blur + 0.015, -blur - 0.015, place - border);
    vec3 color = mix(vec3(0.95, 0.025, 0.008), vec3(1.5, 0.17, 0.02), smoothstep(0.4, 0.95, place) * vein);
    color *= (glow * 2.2 * vein * (0.45 + 0.55 * smoothstep(0.05, 0.6, petal)) + 0.05) * (0.06 + 0.94 * smoothstep(0.32, 0.55, place));
    color += vec3(1.5, 0.6, 0.25) * glow * 0.8 * exp(-abs(place - border) / 0.018);

    if (!poppy) {
      color = (daisy ? vec3(1.0, 0.86, 0.68) : vec3(0.13, 0.18, 1.4)) * (glow * vein * (0.4 + 0.7 * petal) + 0.1);
      color = mix(color, (daisy ? vec3(1.4, 0.55, 0.03) : vec3(0.35, 0.05, 0.6)) * (0.8 * glow + 0.08), smoothstep(0.36, 0.3, place));
    }

    cover *= 0.95;
    result.rgb += (1.0 - result.a) * cover * color;
    result.a += (1.0 - result.a) * cover;
  }

  return result;
}

vec3 meadowExitLight(vec3 position) {
  if (position.z > -64.0) {
    return vec3(0.0);
  }

  return vec3(0.35, 0.5, 0.3) * doorShine(position, vec3(0.0, 1.0, 0.0), meadowDoor(), MARBLE_COLORS[2]);
}

vec3 meadowCarpet(vec3 position, float reach, float toSun, float age) {
  float depth = -position.z;
  vec2 wind = meadowWind(position.xz, age);
  float gust = wind.x / 0.345;
  float strands = noise(vec2(position.x * 3.1, depth * 1.5 + gust));
  float patches = noise(position.xz * 0.09);
  float clumps = noise(position.xz * vec2(0.75, 0.3));
  vec3 leaf = mix(vec3(0.07, 0.19, 0.025), vec3(0.33, 0.36, 0.05), saturate(patches * 0.8 + 0.35 * gust - 0.1));
  float fine = smoothstep(0.25, 0.04, footprint(reach));
  float forward = saturate(toSun);
  float light = 0.16 + 0.35 * gust + 0.5 * (clumps - 0.5) + fine * 0.6 * (strands - 0.45);

  for (int index = 0; index < MEADOW_TREES; index += 1) {
    vec3 tree = MEADOW_TREE[index];
    float along = tree.y - position.z;
    float width = tree.z * 0.3;
    float shadow =
      smoothstep(width, 0.4 * width, abs(position.x - tree.x + along * 0.07)) *
      smoothstep(-1.0, 2.0, -along) *
      smoothstep(8.0 * tree.z, 2.0 * tree.z, -along);
    light *= 1.0 - 0.75 * shadow;
  }

  vec3 color = leaf * MEADOW_SUN_COLOR * vec3(1.0, 1.35, 1.0) * max(light, 0.03) * (1.0 + 2.6 * pow(forward, 9.0));
  float drift = smoothstep(0.6, 0.8, noise(position.xz * 0.16 + 40.0));
  float bloom = drift * smoothstep(0.55, 0.8, noise(position.xz * vec2(2.0, 0.9)));
  color = mix(color, vec3(1.1, 0.09, 0.02) * (0.35 + light), 0.5 * bloom * fine);

  return color + leaf * MEADOW_SHADE * 0.9 + meadowExitLight(position);
}

vec4 meadowTreeCover(Ray ray, float age, float toSun, inout float reach) {
  vec4 result = vec4(0.0);

  for (int index = 0; index < MEADOW_TREES; index += 1) {
    vec3 tree = MEADOW_TREE[index];
    float hit = (tree.y - ray.origin.z) / ray.direction.z;
    vec2 local = (ray.origin.xy + ray.direction.xy * hit - vec2(tree.x, 0.0)) / tree.z;

    if (hit > 0.0 && hit < reach && abs(local.x) < 0.55) {
      local.y -= meadowGround(tree.xy) / tree.z;

      if (local.y < -0.05 || local.y > 1.1) {
        continue;
      }

      float seed = float(index) * 9.7;
      local.x += 0.012 * sin(1.7 * age + seed) * local.y;
      float rough = 0.13 * (fbm(local * 9.0 + seed, 4) - 0.5);
      float crown = length((local - vec2(0.02, 0.66)) * vec2(0.86, 1.0)) - 0.27;
      crown = min(crown, length((local - vec2(-0.2, 0.5)) * vec2(0.85, 1.2)) - 0.17);
      crown = min(crown, length((local - vec2(0.21, 0.52)) * vec2(0.85, 1.2)) - 0.18);
      crown = min(crown, length((local - vec2(0.05, 0.86)) * vec2(0.9, 1.0)) - 0.13) + 1.5 * rough;
      float holes = smoothstep(0.66, 0.8, noise(local * 26.0 + seed)) * smoothstep(-0.16, -0.03, crown);
      float trunk = abs(local.x - 0.03 * sin(5.0 * local.y + seed)) - 0.022 * (1.5 - local.y);
      float blur = footprint(hit) / tree.z;
      float leaves = smoothstep(blur, -blur, crown) * (1.0 - holes);
      float wood = smoothstep(blur, -blur, trunk) * step(local.y, 0.6);
      float cover = max(leaves, wood);
      vec3 color = mix(vec3(0.02, 0.022, 0.02), vec3(0.035, 0.055, 0.02), leaves);
      color += MEADOW_SUN_COLOR * vec3(0.8, 0.9, 0.3) * leaves * exp(min(crown, 0.0) / 0.035) * (0.25 + 1.6 * pow(saturate(toSun), 20.0));
      color = mix(meadowHaze(toSun), color, exp(-hit / 700.0));

      if (cover > 0.02) {
        result = mix(result, vec4(color, 1.0), cover);
        reach = cover > 0.6 ? hit : reach;
      }
    }
  }

  return result;
}

vec4 meadowButterflies(Ray ray, float end, float age, float toSun) {
  vec4 result = vec4(0.0);

  for (int index = age < 3.2 ? 0 : 2; index < (age < 3.2 ? 2 : MEADOW_BUTTERFLIES); index += 1) {
    vec3 seeds = hash3(float(index) * 5.3 + 2.0);
    vec3 center = MEADOW_WINGS[index] + vec3(0.35, 0.2, 0.35) * sin(vec3(1.7, 3.0, 1.3) * age + 6.0 * seeds);
    vec2 span = sphereSpan(ray, center, 0.24);

    if (span.x < span.y && span.x > 0.0 && span.x < end) {
      float heading = 6.0 * seeds.x + 0.8 * sin(age + 6.0 * seeds.y);
      vec3 body = normalize(vec3(cos(heading), 0.35, sin(heading)));
      vec3 side = normalize(cross(body, vec3(0.0, 1.0, 0.0)));
      vec3 back = cross(side, body);
      float flap = 0.35 + 0.95 * sin(21.0 * age + 6.0 * seeds.z);

      for (int wing = 0; wing < 2; wing += 1) {
        vec3 wide = side * (wing == 0 ? 1.0 : -1.0) * cos(flap) + back * sin(flap);
        vec3 normal = cross(wide, body);
        float facing = dot(ray.direction, normal);
        vec3 local = ray.origin + ray.direction * (dot(center - ray.origin, normal) / (abs(facing) < 0.02 ? 0.02 : facing)) - center;
        vec2 spot = vec2(dot(local, wide), dot(local, body)) / 0.2;
        float turn = atan(spot.x, spot.y);
        float fore = 1.05 * sqrt(max(cos((turn - 0.95) * 1.5), 0.0));
        float hind = 0.72 * sqrt(max(cos((turn - 2.15) * 1.4), 0.0));
        float edge = length(spot) - max(max(fore, hind), 0.12) - 0.02 * sin(turn * 19.0);
        float cover = smoothstep(0.02, -0.02, edge);

        if (cover > 0.0) {
          float dark = max(smoothstep(-0.3, -0.04, edge), smoothstep(0.35, 0.1, length(spot)));
          vec3 color = mix(index % 2 == 0 ? vec3(1.9, 0.55, 0.04) : vec3(0.3, 0.6, 1.7), vec3(0.03, 0.015, 0.01), 0.9 * dark);
          color *= 0.45 + 1.8 * pow(saturate(toSun), 6.0);
          result.rgb += (1.0 - result.a) * cover * color;
          result.a += (1.0 - result.a) * cover;
        }
      }
    }
  }

  return result;
}

vec3 meadowPollen(Ray ray, float end, float age, float toSun) {
  vec3 total = vec3(0.0);
  float heading = ray.direction.z < 0.0 ? -1.0 : 1.0;
  float slab = floor(ray.origin.z / 1.2);

  for (int index = 0; index < 6; index += 1) {
    slab += heading;
    float hit = (slab * 1.2 - ray.origin.z) / (abs(ray.direction.z) < 0.05 ? 0.05 * heading : ray.direction.z);

    if (hit > end) {
      break;
    }

    vec2 spot = ray.origin.xy + ray.direction.xy * hit - vec2(0.35, 0.08) * age;
    vec2 cell = floor(spot / 0.7);
    vec3 seeds = hash3(cell + slab * vec2(17.3, 5.1));
    vec2 center = (cell + 0.2 + 0.6 * seeds.xy) * 0.7 + 0.08 * sin(age * 1.3 + 6.0 * seeds.zx);
    vec2 offset = spot - center;
    float span = length(offset);
    float size = 0.004 + 0.008 * seeds.z * seeds.z + footprint(hit);
    float glow = exp(-square(span / size)) * square(0.008 / size);

    if (seeds.z > 0.82) {
      float turn = atan(offset.y, offset.x);
      float spokes = smoothstep(0.75, 1.0, abs(sin(turn * 8.0 + seeds.x * 6.0)));
      glow = 0.16 * spokes * smoothstep(0.075, 0.06, span) * smoothstep(-0.03, 0.02, offset.y) + exp(-square(span / 0.01));
    }

    total += glow * smoothstep(0.2, 1.0, hit) * step(1.15, seeds.x + seeds.y) * MEADOW_SUN_COLOR;
  }

  return total * (0.05 + 4.0 * pow(saturate(toSun), 12.0));
}

vec4 meadowTrace(Ray ray, float limit, float age) {
  float toSun = dot(ray.direction, MEADOW_SUN);
  float bright = pow(saturate(toSun), 14.0);
  float through = 0.05 + 0.3 * square(saturate(toSun)) + 2.3 * bright;
  float dazzle = 2.0 + 30.0 * square(square(saturate(toSun)));
  vec3 right = normalize(vec3(-ray.direction.z, 0.0, ray.direction.x) + vec3(1e-4, 0.0, 0.0));
  vec3 over = cross(right, ray.direction);
  bool crosswise = abs(ray.direction.x) > 3.0 * abs(ray.direction.z);
  float heading = crosswise ? ray.direction.x : ray.direction.z;
  heading = abs(heading) < 0.02 ? 0.02 : heading;
  float start = crosswise ? ray.origin.x : ray.origin.z;
  float lake = groundReach(ray, MEADOW_LAKE);
  float end = min(limit, lake);
  bool blurred = pixelAngle > 0.006;
  float reach = 0.0;
  float row = 0.0;
  bool walking = false;
  bool tops = false;
  bool solid = false;
  vec3 carpet = vec3(0.0);
  vec3 total = vec3(0.0);
  float clear = 1.0;
  float ground = 0.0;
  float canopy = 1.0;
  float slope = 0.0;
  float drift = 0.0;
  float push = 0.0;
  float middle = 0.0;
  float ceiling = 0.0;
  float patchReach = 0.0;
  float patchEnd = 0.0;
  float groundNext = 0.0;
  float ahead = 1.0;
  float fall = 1.0;
  float carpetReach = 0.0;
  vec2 windNext = vec2(0.0);
  float patchStride = 1.0;
  float coarse = 0.0;
  float vanish = 0.0;
  float swell = 1.0;
  float block = 8.0;
  vec2 wind = vec2(0.0);
  float hero = FAR;
  vec4 heroColor = vec4(0.0);

  if (age > MEADOW_BURST - 0.03 && age < MEADOW_LEAP + 0.8) {
    vec2 span = sphereSpan(ray, meadowCenter - vec3(0.0, 0.5, 0.0), meadowReach + 0.6);

    for (int index = 0; index < 2 * MEADOW_DROPS && span.x < span.y; index += 1) {
      vec4 habit = MEADOW_HABIT[index / 2];
      float part = fract((age - MEADOW_BURST) * 2.0 + habit.z);
      float next = float(index % 2);
      float ahead = habit.y + meadowHop(age) * (next - part);
      vec3 root = vec3(meadowCenter.x + meadowLocal.x * ahead + habit.x, meadowLocal.y + meadowLocal.z * ahead, meadowCenter.z - ahead);
      float since = max(part - 0.32, 0.0);
      float rest = 1.0 - next;
      vec3 swing = vec3(0.1, 0.12, -0.25) * exp(-5.0 * since) * cos(24.0 * since) * smoothstep(0.0, 0.05, since);
      swing += vec3(
        0.0,
        -0.26 * sin(PI * saturate(part / 0.32)),
        -0.18 * meadowHop(age) * smoothstep(0.0, 0.32, part) * smoothstep(0.08, 0.0, since)
      );
      float sunk = next > 0.5 ? smoothstep(0.4, 0.0, part) : smoothstep(0.75, 1.0, part);
      sunk = max(sunk, smoothstep(MEADOW_LEAP + 0.2, MEADOW_LEAP + 0.7, age));
      vec3 tip = vec3(-0.12, 0.98 - 0.7 * sunk, -0.3) + swing * rest;
      root += vec3(0.12, 0.0, 0.3);
      vec3 toBlade = root + 0.5 * tip - ray.origin;
      float beside = dot(toBlade, ray.direction);

      if (dot(toBlade, toBlade) - beside * beside > 0.6) {
        continue;
      }

      vec3 strand = meadowStrand(root - ray.origin, vec3(0.0, 1.35 * tip.y, 0.0), vec3(tip.x, -0.35 * tip.y, tip.z), right, over, 0.7);
      float width = 0.045 * (1.0 - 0.9 * strand.x * strand.x);
      float cover = smoothstep(0.5, -0.5, (abs(strand.y) - width) / footprint(length(root - ray.origin)));

      if (cover > 0.02) {
        vec3 place = root + vec3(tip.x * strand.x * strand.x, tip.y * strand.x * (1.35 - 0.35 * strand.x), tip.z * strand.x * strand.x);
        float hit = dot(place - ray.origin, ray.direction);

        if (hit > 0.2 && hit < hero) {
          hero = hit;
          strand.y /= width;
          heroColor = vec4(meadowBladeColor(place, strand.xy, strand.x, bright, through, vec4(0.5, 0.5, 0.3, 0.6), 0.9, 0.001), cover);
        }
      }
    }
  }

  for (int index = 0; index < 64; index += 1) {
    if (reach >= end || clear < 0.05) {
      break;
    }

    vec3 position = ray.origin + ray.direction * reach;

    if (!walking || (row - patchEnd) * sign(heading) > -0.5) {
      ground = walking ? groundNext : meadowGround(position.xz);
      canopy = meadowCanopy(-position.z);
      ceiling = canopy * (reach > MEADOW_CARPET ? 0.9 : 1.22);
      float level = position.y - ground;

      if (level > canopy * 1.22 + 0.45 && (ray.direction.y > 0.14 || ray.direction.y > 0.0 && level > 24.0)) {
        break;
      }

      if (level < ceiling + 0.45 && reach < MEADOW_CARPET) {
        drift = meadowDrift(position.xz);
        ceiling += drift > 0.05 ? 0.45 : 0.0;
      }

      if (level > ceiling) {
        reach += max((level - canopy * 1.22 - 0.45) / max(0.24 - ray.direction.y, 0.08), 0.12 + 0.03 * reach);
        walking = false;
        continue;
      }

      float depth = abs(heading) * reach;
      float scale = log2(max(depth, footprint(depth) * 300.0) / 3.2);
      coarse = clamp(floor(scale), 0.0, 4.0);
      vanish = smoothstep(0.4, 1.0, scale - coarse);
      patchStride = exp2(coarse);
      swell = exp2(0.678 * coarse);
      block = max(8.0, 4.0 * patchStride);
      patchReach = reach;
      wind = windNext;

      if (!walking) {
        row = (start + heading * reach) / MEADOW_ROW;
        patchEnd = (heading < 0.0 ? ceil(row / block) : floor(row / block)) * block;
        row = heading < 0.0 ? ceil(row) : floor(row);
        patchReach = (patchEnd * MEADOW_ROW - start) / heading;
        position = ray.origin + ray.direction * patchReach;
        ground = meadowGround(position.xz);
        wind = meadowWind(position.xz, age) * meadowCanopy(-position.z);
      }

      ahead = block * MEADOW_ROW / abs(heading);
      patchEnd += sign(heading) * block;
      vec2 next = position.xz + ray.direction.xz * ahead;
      groundNext = meadowGround(next);
      windNext = meadowWind(next, age) * meadowCanopy(-next.y);
      slope = (groundNext - ground) / ahead;
      level = ray.origin.y + ray.direction.y * reach - ground - slope * (reach - patchReach);
      fall = max(slope - ray.direction.y, 0.05);

      if (level < 0.0 || reach > MEADOW_CARPET) {
        reach += max((level < 0.0 ? level : level - 0.7 * canopy) / fall, -2.0);
        solid = true;
        break;
      }

      if (reach > 16.0) {
        carpetReach = reach + clamp((level - 0.7 * canopy) / fall, -4.0, ahead);
        carpet = meadowCarpet(ray.origin + ray.direction * carpetReach, carpetReach, toSun, age);
      }

      middle = meadowLane(-position.z);
      float behind = position.z - meadowCenter.z;
      float inGrass = crosswise
        ? 0.0
        : smoothstep(2.4, 1.2, meadowCenter.y - ground) * (1.0 - 0.5 * smoothstep(MEADOW_BURST, MEADOW_BURST + 0.8, age));
      push =
        0.75 * inGrass * smoothstep(-0.9, 0.1, behind) * (0.45 + 0.55 * exp(-0.35 * max(behind, 0.0)) * (0.75 + 0.25 * cos(3.2 * behind)));
      walking = true;
    }

    float stride = tops ? max(patchStride, coarse < 1.5 ? 4.0 : 8.0) : patchStride;
    row = heading < 0.0 ? ceil(row / stride - 1.0) * stride : floor(row / stride + 1.0) * stride;
    reach = max((row * MEADOW_ROW - start) / heading, reach);
    position = ray.origin + ray.direction * reach;
    float level = position.y - ground - slope * (reach - patchReach);
    tops = level > canopy * 1.22;

    if (level < 0.0) {
      reach += max(level / fall, -2.0);
      solid = true;
      break;
    }

    if (level > ceiling) {
      if (ray.direction.y > slope) {
        row = patchEnd;
        reach = max((row * MEADOW_ROW - start) / heading, reach);
      }

      continue;
    }

    if (mod(row, patchStride) > 0.5) {
      continue;
    }

    vec4 habit = hash4(row * 1.7 + vec4(0.5, 37.3, 91.7, 153.1));
    vec2 gust = mix(wind, windNext, (reach - patchReach) / ahead) + 0.02 * sin(age * (4.0 + 3.0 * habit.z) + 6.0 * habit.y);
    vec4 wave = sin(vec4(1.7, 2.9, 7.7, 2.1) * (crosswise ? position.z : position.x) + vec4(2.4 * row, 40.0 * habit.xyz));
    float jitter = (0.7 * wave.x + 0.3 * wave.z) * patchStride * MEADOW_ROW;

    if (drift > 0.05 && coarse < 2.5 && mod(row, coarse < 1.5 ? 4.0 : 8.0) < 0.5) {
      float height = canopy * (0.86 + 0.24 * habit.z);
      vec2 tilt = gust + 0.12 * (habit.xy - 0.5);
      float plane = reach + (jitter + (crosswise ? tilt.x : tilt.y)) / heading;
      vec3 place = ray.origin + ray.direction * plane;
      float beside = crosswise ? place.z - tilt.y : place.x - tilt.x;
      float cell = floor(beside / MEADOW_BED + habit.w);
      vec4 seeds = hash4(cell * 1.37 + row * 71.7 + vec4(3.0, 41.3, 97.1, 163.7));
      vec4 more = fract(seeds * 23.7);
      float across = (cell + 0.5 + 0.1 * (seeds.x - 0.5) - habit.w) * MEADOW_BED;
      vec2 root = crosswise ? vec2(row * MEADOW_ROW + jitter, across) : vec2(across, row * MEADOW_ROW + jitter);
      float sparse = coarse > 1.5 || coarse > 0.5 && mod(row, 8.0) > 0.5 ? 1.0 - vanish : 1.0;
      bool grows = abs(across - middle) > 0.6 || position.z < meadowCenter.z - 1.0;

      if (grows && more.w < sparse * smoothstep(0.15, 0.6, meadowDrift(root)) && plane > 0.2 && plane < limit) {
        float foot = ground + slope * (plane - patchReach);
        vec3 head = vec3(root.x + tilt.x, foot + height, root.y + tilt.y);
        vec3 toHead = head - ray.origin;
        float middleReach = dot(toHead, ray.direction);
        float lit = 0.35 + 0.65 * meadowShaft(head, age);
        float blur = footprint(plane);

        if (dot(toHead, toHead) - middleReach * middleReach < 0.05 && middleReach < limit) {
          float kind = floor(2.99 * fract(1.5 * noise(root * 0.3) + 0.3 * seeds.w));
          vec4 bloom = meadowFlower(ray, head, more, toSun, kind, lit, blur);
          bloom *= smoothstep(0.2, 0.6, middleReach);
          total += clear * bloom.rgb;
          clear *= 1.0 - bloom.a;
        }

        float grown = saturate((place.y - foot) / height);
        float stem = abs(beside - across + (crosswise ? tilt.y : tilt.x) * (1.0 - grown * grown));
        float cover =
          saturate((0.008 - stem) / blur + 0.5) * min(1.0, 0.016 / blur) * step(place.y, head.y) * smoothstep(0.15, 0.45, plane);
        total += clear * cover * vec3(0.12, 0.2, 0.04) * lit * grown * (0.3 + through);
        clear *= 1.0 - cover;
      }
    }

    vec2 lean = gust + 0.3 * (habit.xy - 0.5) + 0.13 * wave.wy;
    float tall = canopy * (0.76 + 0.09 * wave.x + 0.12 * wave.y + 0.1 * wave.z);
    float sag = 0.12 + 0.28 * habit.w + 0.25 * saturate(length(lean));
    float along = saturate((1.25 - sqrt(max(1.5625 - 4.0 * sag * level / tall, 0.0))) / (2.0 * sag));
    float hit = reach + ((crosswise ? lean.x : lean.y) * along * along + jitter) / heading;
    position = ray.origin + ray.direction * hit;
    level = position.y - ground - slope * (hit - patchReach);
    level += 0.85 * push * smoothstep(0.75, 0.1, abs(position.x - middle));
    float top = tall * (1.25 - sag);

    if (level > top || hit < 0.0) {
      continue;
    }

    along = saturate((1.25 - sqrt(max(1.5625 - 4.0 * sag * level / tall, 0.0))) / (2.0 * sag));
    float bent = along * along;
    float lane = crosswise ? position.z - lean.y * bent : position.x - lean.x * bent;
    vec3 tangent = vec3(2.0 * along * lean.x, tall * (1.25 - 2.0 * sag * along), 2.0 * along * lean.y);
    float aside = lane - middle;
    float parted = push * bent;

    if (push > 0.01) {
      if (abs(aside) < parted) {
        continue;
      }

      lane = middle + sign(aside) * sqrt(aside * aside - parted * parted);
      tangent.x += 2.0 * along * bent * push * push / aside;
    }

    float cell = floor(lane / MEADOW_CELL + habit.w);
    vec4 seeds = hash4(cell * 1.37 + row * 71.7 + vec4(3.0, 41.3, 97.1, 163.7));
    vec4 more = fract(seeds * 23.7);
    float across = (cell + 0.5 + 0.45 * (seeds.x - 0.5) - habit.w) * MEADOW_CELL;
    float even = mod(row / patchStride, 2.0);
    float share = swell * (even < 0.5 ? 1.0 + 0.6 * vanish : 1.0 - vanish);
    float rooted = across - middle;
    float beside = push > 0.01 ? aside - (rooted < 0.0 ? -1.0 : 1.0) * sqrt(rooted * rooted + parted * parted) : lane - across;

    if (abs(beside) * abs(heading) < 0.09 * share) {
      vec3 normal = cross(tangent, ray.direction);
      vec2 strand = vec2(
        along + beside * (crosswise ? tangent.z : tangent.x) / dot(tangent, tangent),
        beside * (crosswise ? normal.z : normal.x) / length(normal)
      );
      float blur = footprint(max(hit, 0.1));
      float facing = 0.4 + 0.6 * abs(sin(6.0 * more.y + 2.4 * strand.x));
      float width =
        0.036 *
        min(1.0, 0.35 + 0.65 * canopy) *
        (0.7 + 0.6 * seeds.w) *
        facing *
        min(1.0, 0.45 + 2.0 * strand.x) *
        (1.0 - strand.x * strand.x);

      if (seeds.z > 0.93) {
        float grain = 0.5 + 0.5 * cos(strand.x * 190.0 + 1.5 * sign(strand.y));
        width = 0.006 + smoothstep(0.62, 0.7, strand.x) * smoothstep(1.0, 0.85, strand.x) * (0.013 + 0.006 * grain);
      }

      width *= share;
      float cover =
        saturate((width - abs(strand.y)) / blur + 0.5) *
        min(1.0, 2.0 * width / blur) *
        smoothstep(0.25, 0.7, hit) *
        step(hit, limit) *
        step(level, top);

      if (cover > 0.01) {
        strand.y /= width;
        vec3 color = meadowBladeColor(position, strand, saturate(level / canopy), bright, through, seeds, meadowShaft(position, age), blur);

        if (blur < 0.02 && more.y > 0.72 && strand.x > 0.45) {
          vec2 dew = vec2((fract(strand.x * 6.0 + more.x) - 0.5) * tall / 6.0, strand.y * width) / 0.012;
          float bead = smoothstep(1.1, 0.85, length(dew)) * smoothstep(0.02, 0.006, blur) * smoothstep(0.1, 0.3, through);
          float spark = exp(-dot(dew - 0.35, dew - 0.35) * 14.0) * (0.2 + 0.8 * square(sin(2.3 * age + 40.0 * more.x)));
          vec3 lens =
            mix(vec3(0.5, 0.36, 0.26) * saturate(0.1 + 1.5 * through), 0.35 * color, smoothstep(-0.5, 0.5, dew.x)) *
            (1.15 - 0.9 * dot(dew, dew));
          color = mix(color, max(lens, 0.0) + vec3(1.0, 0.7, 0.4) * spark * dazzle, bead);
        }

        color += meadowExitLight(position) * (0.3 + 1.4 * strand.x);
        color = mix(color, carpet, smoothstep(20.0, 38.0, hit));
        total += clear * cover * color;
        clear *= 1.0 - cover;
      }
    }

    if (heroColor.a > 0.0 && reach > hero) {
      total += clear * heroColor.a * heroColor.rgb;
      clear *= 1.0 - heroColor.a;
      heroColor.a = 0.0;
    }
  }

  if (solid && clear > 0.0) {
    vec3 position = ray.origin + ray.direction * reach;
    vec3 offset = position - meadowCenter;
    vec3 soil = vec3(0.028, 0.052, 0.016) + vec3(0.09, 0.07, 0.015) * bright * meadowShaft(position, age);
    soil += vec3(0.1, 0.17, 0.04) * BALL_LIGHT * (0.4 / (dot(offset, offset) + 0.3));

    if (reach > 16.0 && abs(reach - carpetReach) > 1.5) {
      carpet = meadowCarpet(position, reach, toSun, age);
    }

    total += clear * mix(soil, carpet, smoothstep(16.0, 26.0, reach));
    clear = 0.0;
  }

  float share = heroColor.a * step(hero, limit);
  total += clear * share * heroColor.rgb;
  clear *= 1.0 - share;
  float seen = min(reach, end);
  float mirror = 0.0;

  if (clear > 0.03) {
    float backdrop = end;
    vec4 trees = ray.direction.y < 0.12 && ray.direction.z < 0.0 ? meadowTreeCover(ray, age, toSun, backdrop) : vec4(0.0);
    total += clear * trees.a * trees.rgb;
    clear *= 1.0 - trees.a;
    seen = trees.a > 0.5 ? backdrop : end;

    if (lake < limit && clear > 0.03) {
      vec2 spot = ray.origin.xz + ray.direction.xz * lake;
      float wide = 2.2 / (1.0 + 0.025 * lake);
      float calm = 0.002 + 0.011 * smoothstep(0.35, 0.8, noise(spot * vec2(0.015, 0.05) + 0.1 * age));
      vec2 ripple = vec2(noise(spot * vec2(0.9, 2.2) * wide + age), noise(spot * vec2(0.2, 2.6) * wide - 1.4 * age)) - 0.5;
      ripple.y += 0.6 * noise(spot * vec2(0.5, 6.0) * wide + 2.0 * age) - 0.3;
      vec3 normal = normalize(vec3(ripple.x * calm * 2.0, 1.0, ripple.y * calm * 6.0));
      vec3 facing = normalize(MEADOW_SUN - ray.direction);
      vec2 grain = spot * vec2(2.6, 0.8);
      vec2 cell = floor(grain);
      float flash = square(square(0.5 + 0.5 * sin(6.0 * age + 60.0 * hash1(cell))));
      vec2 inner = fract(grain) - 0.5;
      float glint = flash * exp(-9.0 * dot(inner, inner)) * exp(-dot(facing.xz * facing.xz, vec2(260.0, 60.0)) / square(facing.y));
      mirror = mix(0.42, 1.0, fresnel(-dot(ray.direction, normal), 0.03));
      total += clear * (vec3(0.008, 0.03, 0.045) + 30.0 * glint * MEADOW_SUN_COLOR);
      sceneMirror = reflect(ray.direction, normal);
      sceneMirror.y = abs(sceneMirror.y);
    } else if (limit >= FAR) {
      total += clear * meadowSky(ray.direction, age);
      clear = 0.0;
    }
  } else {
    clear = 0.0;
  }

  if (seen < FAR && (clear < 0.5 || mirror > 0.0)) {
    sceneReach = min(seen, limit);
  }

  float far = min(min(seen, limit), 700.0);
  float drop = 0.35 * ray.direction.y;
  drop = abs(drop) < 1e-4 ? 1e-4 : drop;
  float valley = 0.0016 * exp(-0.35 * (ray.origin.y - MEADOW_LAKE)) * (1.0 - exp(-min(drop * far, 40.0))) / drop;
  float mist = 1.0 - exp(-max(valley, 0.0) - far / 2600.0);
  float above = ray.origin.y - meadowSlope(-ray.origin.z);
  float depth = min(far, 12.0);
  float shafts = 0.35 * smoothstep(2.4, 0.5, above);
  depth = ray.direction.y > 0.01 ? min(depth, max(2.4 - above, 0.0) / ray.direction.y) : depth;

  if (!blurred && depth > 0.1) {
    float fall = (ray.origin.y + ray.direction.y * depth - meadowSlope(-ray.origin.z - ray.direction.z * depth) - above) / 4.0;
    shafts = 0.0;

    for (int index = 0; index < 4; index += 1) {
      float along = float(index) + dither;
      shafts += 0.25 * smoothstep(2.4, 0.5, above + fall * along) * meadowShaft(ray.origin + ray.direction * depth * along / 4.0, age);
    }
  }

  mist = mix(mist, 1.0, 0.02 * shafts * depth);
  total = mix(total, meadowHaze(toSun), mist);
  clear *= 1.0 - mist;

  if (!blurred) {
    vec4 wings = meadowButterflies(ray, far, age, toSun);
    total = total * (1.0 - wings.a) + wings.rgb;
    clear *= 1.0 - wings.a;

    if (toSun > 0.6) {
      total += meadowPollen(ray, min(far, 8.0), age, toSun);
    }
  }

  if (mirror > 0.0) {
    clear *= mirror;

    if (blurred || clear < 0.05) {
      total += clear * min(meadowSky(sceneMirror, age), 20.0);
      sceneMirror = vec3(0.0);
      clear = 0.0;
    }
  }

  return vec4(total, limit < FAR || mirror > 0.0 ? clear : 0.0);
}
