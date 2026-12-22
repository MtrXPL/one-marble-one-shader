const vec3 OCEAN_SUN = normalize(vec3(-0.075, 0.12, -1.0));
const vec3 OCEAN_SUNLIGHT = vec3(1.0, 0.56, 0.24);
const float OCEAN_LEVEL = -1.5;
const vec2 OCEAN_RADII = vec2(3.6, 2.6);
// how far right of the middle of the barrel its lip falls into the water
const float OCEAN_IMPACT = 2.55;
const int OCEAN_DROPS = 5;
// distance flown when the camera reaches the exit door
const float OCEAN_LENGTH = 112.0;
// heading at the exit door, the slope of oceanAxis there
const float OCEAN_TURN = 0.09772;
const vec3 OCEAN_COLORS[OCEAN_DROPS] = vec3[](
  vec3(1.0, 0.5, 0.12), vec3(1.0, 0.16, 0.34), vec3(0.2, 0.9, 1.0), vec3(0.62, 0.3, 1.0), vec3(0.95, 0.9, 0.25)
);
// angle on the wall of the barrel, distance ahead of the middle, radius
const vec3 OCEAN_LANES[OCEAN_DROPS] = vec3[](
  vec3(0.5, 0.3, 0.33), vec3(0.98, -0.9, 0.27), vec3(1.5, 0.2, 0.32), vec3(2.05, -0.8, 0.26), vec3(2.65, 0.1, 0.29)
);

struct OceanTube {
  vec2 center;
  vec2 radii;
  // 0 for open water, 1 for a closed barrel
  float form;
  // angle at which the falling lip ends
  float lip;
  // height of the unbroken wave that carries the barrel
  float ridge;
};

struct OceanSpot {
  // signed distance to the inner face, negative in the air of the barrel
  float ring;
  // angle on the wall, 0 at the floor, rising over the wave face
  float turn;
  // thickness of the wall in the air
  float sheet;
  // distance to the right of the lowest line of the floor
  float side;
};

// centre of each drop, in w how far it has left the others
#define oceanAmber stateA
#define oceanRose stateB
#define oceanAqua stateC
#define oceanViolet stateD
#define oceanLime stateE
#define oceanBase stateF.xyz
// distance at which the barrel opens
#define oceanMouth stateF.w
#define oceanForm stateG.xyz
// how far the wave has risen
#define oceanGrow stateG.w
#define oceanSplash stateH.xyz
#define oceanSplashAge stateH.w
#define oceanCrest stateI.x
// 1 on the falling lip of the barrel
#define oceanLip stateI.y
// billows of the white water
#define oceanBoil stateI.z

// distance between the falling lip and the water it lands on
#define oceanLanding stateI.w
// how much the tube has closed
#define oceanClose stateJ.x
// distance to the inner face of the barrel
#define oceanRing stateJ.y
// angle beyond the end of the lip
#define oceanPast stateJ.z

float oceanAxis(float along) {
  float beyond = max(along - 20.0, 0.0);

  return -0.1 * beyond * beyond / (beyond + 15.0);
}

OceanTube oceanTube(float along) {
  float form = oceanGrow * smoothstep(25.0, 38.0, along) * (1.0 - smoothstep(oceanMouth - 2.0, oceanMouth + 15.0, along));
  float squeeze = 1.0 - 0.22 * oceanClose * smoothstep(54.0, 68.0, along);
  vec2 radii = OCEAN_RADII * mix(0.55, 1.0, form) * mix(0.5, 1.0, smoothstep(0.1, 0.95, oceanGrow)) * squeeze;
  float ridge = oceanGrow * smoothstep(10.0, 36.0, along) * (1.0 - smoothstep(oceanMouth + 2.0, oceanMouth + 27.0, along));

  return OceanTube(
    vec2(oceanAxis(along), OCEAN_LEVEL - 0.2 + radii.y),
    radii,
    form,
    mix(0.3, 1.84, smoothstep(0.08, 0.9, form)) * PI,
    ridge * (2.0 * OCEAN_RADII.y * squeeze + 0.55)
  );
}

vec2 oceanWave(float turn) {
  float saw = 2.0 * fract(turn) - 1.0;
  float side = abs(saw);
  float bell = 1.0 - side * side * (3.0 - 2.0 * side);

  return vec2(bell * (0.4 + 0.6 * bell), -1.91 * side * (1.0 - side) * (0.4 + 1.2 * bell) * sign(saw));
}

float oceanRagged(float along, float age) {
  float wide = oceanWave(along * 0.23 + 0.7 * age).x * oceanWave(along * 0.61 - 0.4 * age).x;

  return (0.4 * wide + 0.4 * noise(vec2(along * 3.7, age * 2.0)) + 0.75 * square(noise(vec2(along * 11.0, age * 3.0 + 7.0))) - 0.45) *
  mix(0.12, 1.0, smoothstep(0.75, 1.0, oceanGrow));
}

float oceanThreads(float along, float turn, float age) {
  float fall = 3.0 * turn - 4.6 * age;

  return noise(vec2(along * 6.5, fall * 0.8)) * 0.6 + noise(vec2(along * 17.0, fall * 1.7)) * 0.5;
}

OceanSpot oceanLocate(vec2 point, OceanTube tube) {
  vec2 offset = point - tube.center;
  vec2 unit = vec2(offset.x * 0.957 - offset.y * 0.29, offset.x * 0.29 + offset.y * 0.957) / tube.radii;
  float size = length(unit);
  float turn = atan(-unit.x, -unit.y);
  turn += turn < 0.0 ? TAU : 0.0;
  size /= 1.0 + 0.17 * (0.726 * unit.y + 0.688 * unit.x) / max(size, 0.01);
  float sheet = mix(1.0, 0.16, smoothstep(2.2, 4.4, turn));

  return OceanSpot(size * (size - 1.0) / max(length(unit / tube.radii), 0.05), turn, sheet, unit.x * tube.radii.x);
}

vec3 oceanCenter(float age) {
  const vec4 keys[PATH_KEYS] = vec4[](
  vec4(0.0, 1.45, -3.2, 0.0), vec4(-0.1, -0.5, -13.7, 1.0), vec4(-0.4, 0.12, -25.2, 2.0), vec4(-1.7, 1.0, -40.6, 3.0),
  vec4(-1.9, 1.3, -59.0, 4.0), vec4(-0.7, 0.9, -78.0, 5.0), vec4(0.4, 1.7, -95.4, 6.2), vec4(0.0, 1.25, -OCEAN_LENGTH - 3.1847, 8.0)
  );
  vec3 center = pathAt(keys, vec3(0.0, 0.0, -DOOR_SPEED), vec3(0.0, 0.0, -DOOR_SPEED * cos(OCEAN_TURN)), age);
  float fall = saturate(age);
  float hop = saturate(age - 1.0);
  float leap = saturate(age - 2.0);
  center.y += 1.6 * fall * (1.0 - fall) * fall + 5.2 * hop * (1.0 - hop) + 1.4 * leap * (1.0 - leap);
  center.x += oceanAxis(-center.z);

  return center;
}

float oceanLaneTurn(int index, float age) {
  float order = float(index);

  return OCEAN_LANES[index].x + 0.26 * sin(2.6 * age + 1.9 * order) + 0.08 * sin(5.3 * age + 2.7 * order);
}

vec3 oceanSquash(float age) {
  float first = age - 1.0;
  float second = age - 2.0;
  float third = age - 5.12;
  float swing = 0.0;

  if (first > -0.08 && age < 2.0) {
    swing = 0.62 * smoothstep(-0.08, 0.04, first) * exp(-2.6 * max(first, 0.0)) * cos(12.0 * max(first, 0.0));
  }

  if (second > -0.06) {
    swing += 0.5 * smoothstep(-0.06, 0.04, second) * exp(-3.4 * max(second, 0.0)) * cos(13.0 * max(second, 0.0));
  }

  if (third > -0.1) {
    swing += 0.5 * smoothstep(-0.1, 0.05, third) * exp(-2.3 * max(third, 0.0)) * cos(12.5 * max(third, 0.0));
  }

  swing *= 1.0 - smoothstep(6.7, 7.35, age);
  float speed = 0.12 * window(age, 0.6, 5.0, 0.3);

  return vec3(1.0 + 0.45 * swing, 1.0 - 0.72 * max(swing, 0.0) - 0.5 * min(swing, 0.0), 1.0 + 0.6 * swing + speed);
}

vec4 oceanPlaceDrop(int index, vec3 center, float age) {
  vec3 lane = OCEAN_LANES[index];
  float order = float(index);
  float pair = smoothstep(2.0, 2.55, age);
  float free = smoothstep(2.5 + 0.09 * order, 3.15 + 0.09 * order, age);
  float pull = 1.0 - smoothstep(4.62 + 0.05 * order, 5.02 + 0.05 * order, age);
  float along = -center.z + lane.y + 0.45 * sin(1.9 * age + 2.1 * order);
  float turn = oceanLaneTurn(index, age);
  OceanTube tube = oceanTube(along);
  vec2 spot = vec2(-sin(turn), -cos(turn)) * (tube.radii - 0.36) * (1.0 + 0.17 * cos(turn - 3.9));
  vec3 wall = vec3(tube.center + vec2(spot.x * 0.957 + spot.y * 0.29, spot.y * 0.957 - spot.x * 0.29), -along);
  vec3 side = center + (index < 2 ? vec3(0.5, -0.35, 0.3) : vec3(-0.5, 0.35, -0.3));
  vec3 place = mix(mix(center, side, pair), wall, free);

  return vec4(mix(center, place, pull), max(pair * 0.5, free) * pull);
}

vec4 oceanDrop(int index) {
  if (index == 0) {
    return oceanAmber;
  }

  if (index == 1) {
    return oceanRose;
  }

  if (index == 2) {
    return oceanAqua;
  }

  return index == 3
    ? oceanViolet
    : oceanLime;
}

vec3 oceanDropRadii(int index, float free) {
  float size = mix(mix(BALL_RADIUS, 0.28, min(2.0 * free, 1.0)), OCEAN_LANES[index].z, max(2.0 * free - 1.0, 0.0));

  return mix(oceanForm, vec3(0.94, 0.94, 1.2), min(1.4 * free, 1.0)) * size;
}

Door oceanDoor() {
  float cosine = cos(OCEAN_TURN);
  float sine = sin(OCEAN_TURN);

  return Door(vec3(oceanAxis(OCEAN_LENGTH), 1.6, -OCEAN_LENGTH), mat3(cosine, 0.0, -sine, 0.0, 1.0, 0.0, sine, 0.0, cosine));
}

Camera oceanCamera(float age) {
  const vec4 eyes[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(0.5, 1.15, -9.0, 1.0), vec4(0.9, 0.9, -20.2, 2.0), vec4(0.9, 0.55, -35.6, 3.0),
  vec4(0.75, 0.45, -54.0, 4.0), vec4(0.4, 0.55, -73.0, 5.0), vec4(0.2, 1.25, -91.0, 6.2), vec4(0.0, 1.6, -OCEAN_LENGTH, 8.0)
  );
  const vec4 targets[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, -12.0, 0.0), vec4(0.1, 0.8, -21.0, 1.0), vec4(-0.2, 1.1, -32.0, 2.0), vec4(-0.7, 1.2, -47.5, 3.0),
  vec4(-0.7, 1.1, -66.0, 4.0), vec4(-0.1, 0.95, -85.0, 5.0), vec4(0.2, 1.45, -103.0, 6.2), vec4(0.0, 1.6, -OCEAN_LENGTH - 11.943, 8.0)
  );
  vec3 stop = vec3(0.0, 0.0, -DOOR_SPEED * cos(OCEAN_TURN));
  vec3 eye = pathAt(eyes, vec3(0.0, 0.0, -DOOR_SPEED), stop, age);
  vec3 target = pathAt(targets, vec3(0.0, 0.0, -DOOR_SPEED), stop, age);
  float inside = window(age, 3.2, 4.8, 1.1);
  float middle = window(age, 1.5, 6.0, 1.4);
  vec3 door = oceanDoor().center;
  float last = smoothstep(6.0, 8.0, age);
  eye.x += oceanAxis(-eye.z);
  target.x += mix(oceanAxis(-target.z), door.x + (target.z - door.z) * tan(OCEAN_TURN), last);
  eye.xy += 0.05 * inside * vec2(sin(17.0 * age) + sin(11.3 * age), sin(14.1 * age + 1.0) + sin(9.2 * age));
  float roll = 0.05 * middle * sin(1.7 * age + 0.6) - 0.12 * inside;

  return lookAt(eye, target, vec3(sin(roll), cos(roll), 0.0), mix(FOCAL, 1.12, inside));
}

vec2 oceanSwell(vec2 spot, float age) {
  float along = -spot.y;
  float side = smoothstep(3.0, 24.0, abs(spot.x - oceanAxis(along)));
  float path = mix(0.62, 1.0, smoothstep(2.0, 12.0, along)) * (1.0 - 0.86 * smoothstep(24.0, 36.0, along));
  path += 0.95 * smoothstep(124.0, 165.0, along) + 0.8 * smoothstep(9.0, 22.0, along) * smoothstep(0.9, -0.6, age);
  float envelope = mix(path, 1.7, side);
  float first = oceanWave(0.01219 * spot.x + 0.05984 * spot.y - 0.3072 * age + 0.627).x;
  float second = oceanWave(-0.01305 * spot.x + 0.02706 * spot.y - 0.2165 * age + 0.425).x;
  float third = oceanWave(0.0493 * spot.x + 0.0605 * spot.y - 0.35 * age + 0.887).x;

  return vec2(envelope * (1.7 * first + 1.5 * second + 0.5 * third - 1.45), first * first * envelope * (0.55 + 0.45 * second));
}

Marble oceanBall(float age) {
  oceanMouth = 47.0 + 11.5 * (clamp(age, 2.0, 4.9) - 3.0) + 2.0 * max(age - 4.9, 0.0);
  oceanGrow = smoothstep(0.4, 2.6, age) * smoothstep(6.6, 5.4, age);
  oceanClose = smoothstep(4.1, 5.1, age);
  oceanForm = oceanSquash(age);
  vec3 center = oceanCenter(age);
  float reach = BALL_RADIUS;
  oceanBase = center;
  oceanAmber = vec4(center, 0.0);

  if (age > 1.95 && age < 5.7) {
    for (int index = 0; index < OCEAN_DROPS; index += 1) {
      vec4 drop = oceanPlaceDrop(index, center, age);
      reach = max(reach, length(drop.xyz - center) + 1.7 * OCEAN_LANES[index].z * step(0.001, drop.w));

      if (index == 0) {
        oceanAmber = drop;
      } else if (index == 1) {
        oceanRose = drop;
      } else if (index == 2) {
        oceanAqua = drop;
      } else if (index == 3) {
        oceanViolet = drop;
      } else {
        oceanLime = drop;
      }
    }
  }

  oceanSplashAge = -1.0;

  if (age > 1.0 && age < 3.0) {
    float start = age < 2.0 ? 1.0 : 2.0;
    vec3 place = oceanCenter(start) + vec3(0.0, 0.0, -3.5 * (age - start));
    oceanSplash = vec3(place.x, OCEAN_LEVEL + oceanSwell(place.xz, age).x - 0.05, place.z);
    oceanSplashAge = (age - start) / 0.9;
  }

  float soft = window(age, 0.8, 6.6, 0.4);

  return Marble(center, reach + 0.26 * soft, mix(1.45, mix(1.36, 1.16, window(age, 2.9, 4.6, 0.4)), soft));
}

Part oceanShape(vec3 point, float age) {
  if (age < 0.35 || age > 7.35) {
    return wholeMarble(point);
  }

  int count = age < 1.95 || age > 5.7 ? 1 : OCEAN_DROPS;
  float total = FAR;
  vec2 nearest = vec2(FAR);
  ivec2 which = ivec2(0);

  for (int index = 0; index < count; index += 1) {
    vec4 drop = oceanDrop(index);
    vec3 local = point - drop.xyz + oceanBase;
    float free = drop.w;
    float gap = length(local) - 0.58;

    if (gap < 0.2) {
      vec3 radii = oceanDropRadii(index, free);
      local.xy *= 1.0 + 0.1 * free * saturate(0.25 + local.z / radii.z);
      gap = (length(local / radii) - 1.0) * min(radii.x, radii.y);
    }

    total = index == 0 ? gap : smoothMin(total, gap, 0.02 + 1.3 * free * (1.0 - free));

    if (gap < nearest.x) {
      nearest = vec2(gap, nearest.x);
      which = ivec2(index, which.x);
    } else if (gap < nearest.y) {
      nearest.y = gap;
      which.y = index;
    }
  }

  vec2 free = min(1.5 * vec2(oceanDrop(which.x).w, oceanDrop(which.y).w), 1.0);
  vec3 radii = oceanDropRadii(which.x, oceanDrop(which.x).w);
  Part whole = glassPart(total, min(radii.x, radii.y), mix(BALL_LIGHT, 2.6 * OCEAN_COLORS[which.x], free.x));
  whole.tint = mix(whole.tint, 0.35 + 0.65 * OCEAN_COLORS[which.x], 0.65 * free.x);
  whole.light = mix(
    mix(BALL_LIGHT, 2.6 * OCEAN_COLORS[which.y], free.y),
    whole.light,
    0.5 + 0.5 * smoothstep(0.0, 0.25, nearest.y - nearest.x)
  );

  return whole;
}

float oceanFlash(float age) {
  float since = age - 5.5;

  if (since < 0.0) {
    return 0.0;
  }

  return exp(-9.0 * since) + 0.8 * step(0.17, since) * exp(-14.0 * (since - 0.17)) + 0.55 * step(0.33, since) * exp(-5.0 * (since - 0.33));
}

float oceanCloud(vec3 direction, float around, float age, int octaves) {
  float height = direction.y;
  float left = exp(-square((around + 0.62) / 0.3));
  float right = exp(-square((around - 0.66) / 0.3));
  float tops = 0.045 + 0.4 * left + 0.5 * right + 0.14 * smoothstep(0.9, 1.6, abs(around));
  float tower = min(tops - height, (height - 0.035) * 4.0 + 0.1);
  float ceiling = 0.75 * (height - 0.3 - 0.05 * sin(3.0 * around)) - 0.16 * exp(-square((height - 0.62) / 0.12));
  vec3 position = direction * vec3(3.4, 5.2, 3.4) + vec3(0.02, -0.012, 0.0) * age;
  float puffs = 0.0;
  float weight = 0.5;

  for (int octave = 0; octave < octaves; octave += 1) {
    puffs += weight * abs(2.0 * noise(position) - 1.0);
    position =
      mat3(
         0.0 ,  1.6 ,  1.2 ,
        -1.6 ,  0.72, -0.96,
        -1.2 , -0.96,  1.28
      ) *
        position +
      vec3(3.7, 1.9, 0.03 * age);
    weight *= 0.52;
  }

  return smoothMax(tower * 1.5, ceiling, 0.1) + 0.62 * (puffs - 0.34);
}

vec3 oceanHaze(vec3 direction) {
  float facing = max(dot(direction, OCEAN_SUN), 0.0);
  float low = exp(-7.0 * max(direction.y, 0.0));

  return mix(vec3(0.07, 0.095, 0.14), vec3(0.3, 0.17, 0.16), low * (0.25 + 0.75 * facing)) +
  vec3(1.15, 0.48, 0.17) * (0.75 * pow(facing, 14.0) + 1.3 * pow(facing, 90.0)) * low;
}

float oceanShafts(vec3 direction, float age) {
  vec3 side = normalize(vec3(-OCEAN_SUN.z, 0.0, OCEAN_SUN.x));
  vec2 offset = vec2(dot(direction, side), direction.y - OCEAN_SUN.y);
  float reach = length(offset);
  vec2 spoke = offset / max(reach, 0.001);
  float beams = noise(spoke * 4.0 + vec2(0.05 * age, 3.0)) * noise(spoke * 11.0 - vec2(0.09 * age, 7.0));

  return smoothstep(0.12, 0.62, beams) * exp(-3.2 * reach) * smoothstep(0.02, 0.14, reach) * step(0.0, -direction.z);
}

vec3 oceanSky(vec3 direction, float age, int octaves) {
  vec2 level = direction.xz;
  vec2 ahead = normalize(OCEAN_SUN.xz);
  float around = atan(ahead.x * level.y - ahead.y * level.x, dot(level, ahead));
  float facing = dot(direction, OCEAN_SUN);
  float angle = acos(clamp(facing, -1.0, 1.0));
  float height = max(direction.y, 0.0);
  vec3 clear = mix(vec3(1.25, 0.46, 0.17), vec3(0.6, 0.3, 0.27), smoothstep(0.0, 0.13, height));
  clear = mix(clear, vec3(0.1, 0.2, 0.31), smoothstep(0.06, 0.32, height));
  clear *= 0.35 + 0.9 * exp(-1.6 * angle);
  clear += vec3(2.4, 1.05, 0.38) * (exp(-angle / 0.055) + 0.42 * exp(-angle / 0.17));
  float density = oceanCloud(direction, around, age, octaves);
  vec3 toSun = normalize(direction + 0.085 * (OCEAN_SUN - direction * facing) / max(angle, 0.2));
  float shadow = oceanCloud(toSun, around * (1.0 - 0.085 / max(angle, 0.2)), age, octaves - 1);
  float cover = smoothstep(0.0, 0.09, density);
  float lit = exp(-7.0 * max(shadow, 0.0));
  float rim = exp(-13.0 * max(density, 0.0));
  float near = exp(-angle / 0.42);
  vec3 body = mix(vec3(0.016, 0.028, 0.05), vec3(0.075, 0.1, 0.145), saturate(0.5 + 2.4 * (density - shadow)));
  body += vec3(0.24, 0.1, 0.1) * near * saturate(0.5 + 3.0 * (density - shadow)) * exp(-3.0 * height);
  body += mix(vec3(0.42, 0.19, 0.16), vec3(2.4, 0.95, 0.3), near) * (0.7 * lit * lit * (0.06 + near) + 1.0 * rim * (0.08 + 1.4 * near));
  float flash = oceanFlash(age);

  if (flash > 0.001) {
    vec2 spot = vec2(around - 0.6, height - 0.27);
    float glow = exp(-dot(spot, spot) / 0.009) + 0.16 * exp(-length(spot) / 0.12);
    float bolt = around - 0.55 - 0.07 * noise(height * 24.0) - 0.02 * noise(height * 90.0) + 0.2 * height;
    body += vec3(0.5, 0.66, 1.35) * flash * glow * (0.25 + 3.4 * exp(-8.0 * max(density, 0.0)) + 2.4 * saturate(3.0 * (density - shadow)));
    clear += vec3(5.0, 6.0, 9.0) * smoothstep(0.2, 0.7, flash) * exp(-abs(bolt) / 0.0022) * smoothstep(0.24, 0.2, height);
    cover *= 1.0 - 0.9 * smoothstep(0.2, 0.7, flash) * exp(-square(bolt / 0.004)) * smoothstep(0.24, 0.2, height);
  }

  vec3 color = mix(clear, body, cover) * (1.0 - 0.45 * smoothstep(0.2, 0.75, height));

  if (octaves > 3) {
    float rain = smoothstep(0.35, 0.7, noise(vec2(around * 26.0 + 9.0 * height, 1.0)) * 0.5 + noise(vec2(around * 5.0, 7.0)) * 0.6);
    rain *= smoothstep(0.26, 0.5, abs(around)) * smoothstep(0.17, 0.02, height);
    color = mix(color, vec3(0.075, 0.075, 0.1) + vec3(0.3, 0.12, 0.08) * near, 0.8 * rain);
    color += vec3(1.0, 0.5, 0.24) * 0.5 * oceanShafts(direction, age);
  }

  return mix(color, oceanHaze(direction), exp(-26.0 * height) * 0.65);
}

vec3 oceanChop(vec2 spot, float age, int count, float blur) {
  const mat2 swing = mat2(
    -0.7374,  0.6755,
    -0.6755, -0.7374
  );
  float frequency = 0.9;
  float speed = 0.4727;
  float weight = 0.19;
  float height = 0.0;
  vec2 gradient = vec2(0.0);
  vec2 spoke = vec2(0.64, 0.77);

  for (int index = 0; index < 13; index += 1) {
    if (index >= count || frequency * blur > 1.4) {
      break;
    }

    vec2 heading = vec2(0.85 * spoke.x, 0.35 + 0.65 * abs(spoke.y));
    vec2 wave = oceanWave(dot(spot, heading) * frequency * 0.15915 - speed * age + 1.1 * spoke.x);
    float share = weight * saturate(1.55 - 1.1 * frequency * blur);
    height += share * (wave.x - 0.44);
    gradient += heading * share * frequency * wave.y;
    spot -= heading * wave.y * weight * 0.5;
    spoke = swing * spoke;
    frequency *= 1.42;
    speed *= 1.1916;
    weight *= 0.7;
  }

  return vec3(height, gradient);
}

OceanTube oceanTubeNear(vec3 point, float age) {
  float along = -point.z;
  float offset = point.x - oceanAxis(along);

  if (age > 0.4 && age < 6.6 && along > 10.0 && along < oceanMouth + 27.0 && offset < 4.7 && offset > -26.0) {
    return oceanTube(along);
  }

  return OceanTube(vec2(point.x - offset, 0.0), vec2(1.0), 0.0, 0.0, 0.0);
}

float oceanMap(vec3 point, OceanTube tube, float age, int count) {
  float along = -point.z;
  OceanSpot spot = OceanSpot(FAR, 0.0, 0.0, 0.0);

  oceanRing = FAR;

  if (tube.form > 0.002) {
    spot = oceanLocate(point.xy, tube);
    oceanRing = spot.ring;
    oceanPast = spot.turn - tube.lip;

    float foot = smoothstep(0.0, 0.8, spot.turn) * smoothstep(0.0, 1.2, TAU - spot.turn);

    if (abs(spot.ring) < 1.2) {
      vec2 lumps = vec2(
        oceanWave(along * 0.17 + spot.turn * 0.21 - 0.31 * age).x,
        oceanWave(along * 0.39 - spot.turn * 0.43 + 0.5 * age).x
      );
      spot.ring += tube.form * foot * (0.17 * lumps.x + 0.09 * lumps.y - 0.12) * smoothstep(1.2, 0.5, abs(spot.ring));
    }

    if (tube.form > 0.72 && spot.ring < 0.05 && point.y > OCEAN_LEVEL + 1.6 && spot.turn > 0.8 && spot.turn < tube.lip - 0.8) {
      oceanCrest = 0.0;
      oceanLip = 1.0;
      oceanLanding = 3.0;

      return min(-spot.ring - 0.05 * tube.form * smoothstep(3.9, 3.0, spot.turn), 0.6 * (point.y - OCEAN_LEVEL - 0.5));
    }

    if (count > 0 && abs(spot.ring) < 1.2 && abs(spot.turn - tube.lip - 0.25) < 0.9) {
      tube.lip += oceanRagged(along, age) * smoothstep(3.3, 4.4, tube.lip);
    }

    spot.side = foot;
  }

  oceanBoil = 0.0;
  vec2 swell = oceanSwell(point.xz, age);
  float height = OCEAN_LEVEL + swell.x;
  float offset = point.x - tube.center.x;
  oceanCrest = swell.y;
  oceanLanding = 3.0;
  float steep = 0.72;

  if (tube.ridge > 0.01) {
    float share = min(tube.form / max(oceanGrow, 0.05), 1.0);
    float slope = 1.0 - smoothstep(mix(-5.2, -1.7, share), mix(0.1, 1.9, share), offset);
    height += tube.ridge * slope * exp(-square(min(offset + mix(4.6, 1.6, share), 0.0) / 8.5));
    steep = mix(0.72, 0.64, min(tube.ridge, 1.0));
  }

  if (count > 0 && point.y - height < 0.6) {
    float smoothness = 1.0 - 0.7 * min(tube.ridge, 1.0) * smoothstep(9.0, 4.0, abs(offset));
    height += smoothness * oceanChop(point.xz, age, count, 0.0).x;
  } else {
    height += count > 0 ? 0.35 : 0.0;
  }

  float gap = (point.y - height) * steep;

  if (tube.form > 0.002) {
    gap = smoothMax(gap, -(spot.ring + 3.4 * (1.0 - smoothstep(0.0, 0.7, tube.form))), 0.3);
    float width = (spot.sheet + 0.3 * smoothstep(0.95, 0.4, tube.form)) * mix(0.1, 1.0, smoothstep(0.0, 0.9, tube.lip - spot.turn));
    float sheet = abs(spot.ring - 0.5 * width - 0.8 * (1.0 - spot.side)) - 0.5 * width;
    float beyond = (spot.turn - tube.lip) * max(length(point.xy - tube.center), 0.6) * 0.8;
    vec2 outside = vec2(sheet, beyond);
    float shell = length(max(outside, 0.0)) + min(max(outside.x, outside.y), 0.0) + 0.9 * smoothstep(0.55, 0.15, tube.form);
    oceanLip = step(shell, gap);
    oceanLanding = spot.turn > 3.1416 ? max(shell, gap) + 3.0 * smoothstep(4.5, 3.3, spot.turn) : 3.0;
    gap = smoothMin(gap, shell, 0.2 * tube.form + 0.001);
    float impact = tube.form * max(exp(-square(max(oceanLanding, 0.0) / 0.48)) - 0.03, 0.0);

    if (impact > 0.0 && gap < 0.7) {
      vec3 flow = point * vec3(2.3, 2.3, 1.7) + vec3(1.1 * age, -3.6 * age, 0.0);
      flow += 0.9 * noise(flow * 0.7);
      oceanBoil = 0.62 * abs(2.0 * noise(flow) - 1.0) + 0.42 * abs(2.0 * noise(flow * 2.9 + 4.0) - 1.0);
      gap = (gap - impact * (0.75 * oceanBoil - 0.05)) * mix(1.0, 0.7, min(4.0 * impact, 1.0));
    }
  }

  return gap;
}

float oceanLace(vec2 spot, float blur) {
  vec2 bend = vec2(noise(spot * 0.9 + 3.0), noise(spot * 0.9 + 21.0));
  float wide = 1.0 - abs(2.0 * noise(spot * 1.3 + 2.2 * bend) - 1.0);
  float middle = 1.0 - abs(2.0 * noise(spot * 3.1 + 3.0 * bend + 9.0) - 1.0);
  float fine = 1.0 - abs(2.0 * noise(spot * 8.3 + 5.0 * bend + 17.0) - 1.0);

  return mix(0.52 * wide * wide + 0.3 * middle * middle + 0.22 * fine * fine, 0.42, saturate(blur * 3.0));
}

vec4 oceanDroplets(Ray ray, float limit, float age) {
  int event = int(step(2.0, age) + step(4.9, age));
  float since = age - (event == 0 ? 1.0 : event == 1 ? 2.0 : 4.9);

  if (age < 1.0 || since > 1.1) {
    return vec4(0.0);
  }

  float power = event == 2 ? 1.7 : 1.0;
  vec3 origin = oceanCenter(age - since) + vec3(0.0, -0.1, -(event == 2 ? 13.0 : 5.0) * since);
  float along = dot(origin - ray.origin, ray.direction);

  if (length(origin - ray.origin - ray.direction * along) > 0.4 + 4.9 * power * since) {
    return vec4(0.0);
  }

  vec4 total = vec4(0.0);

  for (int index = 0; index < 16; index += 1) {
    vec3 seed = hash3(float(index) + 71.0 * float(event));
    vec2 spin = normalize(seed.xz - 0.5);
    float speed = power * (0.6 + 4.2 * seed.y);
    vec3 place = origin + vec3(spin.x * speed, power * (1.3 + 3.4 * fract(7.0 * seed.x + seed.y)), spin.y * speed) * since;
    place.y -= 4.9 * since * since;
    float reach = dot(place - ray.origin, ray.direction);
    float radius = (0.007 + 0.05 * pow(fract(17.0 * seed.y + seed.x), 4.0)) * smoothstep(1.1, 0.7, since);
    vec3 offset = ray.origin + ray.direction * reach - place;
    offset.y *= 0.8;
    float size = length(offset) / radius;
    float soft = footprint(reach) / radius;

    if (reach > 0.3 && reach < limit && size < 1.0 + soft) {
      float cover = smoothstep(1.0 + soft, 1.0 - soft, size) * (1.0 - total.a);
      vec2 spot = vec2(dot(offset, normalize(cross(ray.direction, vec3(0.0, 1.0, 0.0)))), offset.y) / radius;
      vec3 color = mix(vec3(0.75, 0.42, 0.24), vec3(0.012, 0.035, 0.045), smoothstep(-0.35, 0.25, spot.y)) * smoothstep(1.05, 0.55, size);
      color +=
        9.0 * OCEAN_SUNLIGHT * exp(-square((spot.y + 0.4) / 0.2) - square(spot.x / 0.25)) +
        vec3(0.5, 0.6, 0.7) * exp(-square((spot.y - 0.55) / 0.12) - square(spot.x / 0.3));
      color += 0.5 * BALL_LIGHT / (0.3 + dot(place - oceanBase, place - oceanBase));
      total += vec4(color, 1.0) * cover;
    }
  }

  return total;
}

vec4 oceanFringe(Ray ray, float reach, float age) {
  vec3 point = ray.origin + ray.direction * reach;
  float along = -point.z;
  OceanTube tube = oceanTube(along);
  OceanSpot spot = oceanLocate(point.xy, tube);
  float past = max(spot.turn - tube.lip, 0.0) * tube.radii.y;
  float fall = 3.0 * spot.turn - 4.6 * age;
  float threads = oceanThreads(along, spot.turn, age);

  float cover = smoothstep(0.0, 0.22, threads - 0.3 - 0.42 * past);
  vec2 grid = vec2(along * 9.0, fall * 6.0);
  vec3 seed = hash3(floor(grid));
  float size = 0.36 * seed.z * step(seed.x, 0.95 * exp(-0.9 * past));
  float bead = smoothstep(size, 0.45 * size - 0.02, length(fract(grid) - 0.36 - 0.28 * seed.xy));
  float facing = max(dot(ray.direction, OCEAN_SUN), 0.0);
  vec3 color = vec3(0.14, 0.24, 0.26) + OCEAN_SUNLIGHT * (0.25 + 1.1 * pow(facing, 5.0)) * (0.5 + threads);
  cover =
    max(cover * 0.8, bead) *
    smoothstep(0.1, 0.3, tube.form) *
    smoothstep(0.5, 0.9, oceanGrow) *
    smoothstep(2.6, 1.4, past) *
    smoothstep(0.6, 2.0, reach) *
    smoothstep(4.6, 4.1, age);

  return vec4(color, 1.0) * cover;
}

vec4 oceanCrown(Ray ray, float limit, float age) {
  if (oceanSplashAge < 0.0 || oceanSplashAge > 0.7) {
    return vec4(0.0);
  }

  float ring = 0.3 + 1.5 * sqrt(oceanSplashAge);
  float rising = (age < 2.0 ? 1.25 : 0.75) * smoothstep(0.0, 0.2, oceanSplashAge) * (1.0 - square(oceanSplashAge / 0.7));
  vec3 local = ray.origin - oceanSplash;
  float base = ring + 1.1 * local.y;
  float pace = dot(ray.direction.xz, ray.direction.xz) - square(1.1 * ray.direction.y);
  float middle = dot(local.xz, ray.direction.xz) - 1.1 * ray.direction.y * base;
  float inside = middle * middle - pace * (dot(local.xz, local.xz) - base * base);

  if (inside < 0.0 || abs(pace) < 0.001) {
    return vec4(0.0);
  }

  vec2 roots = (-middle + vec2(-1.0, 1.0) * sqrt(inside) * sign(pace)) / pace;
  vec4 total = vec4(0.0);

  for (int index = 0; index < 2; index += 1) {
    float reach = index == 0 ? roots.x : roots.y;
    vec3 point = local + ray.direction * reach;
    float level = point.y;

    if (reach < 0.2 || reach > limit || level < -0.5 || level > 2.0 * rising || ring + 1.1 * level < 0.05) {
      continue;
    }

    vec2 around = normalize(point.xz);
    vec2 streaks = vec2(noise(vec3(around * 8.0, 2.0 * level)), noise(vec3(around * 23.0, 5.0 * level))) - 0.5;
    float fingers =
      0.25 + 1.1 * square(noise(around * 4.0 + 9.0 + 3.0 * oceanSplash.x)) + 1.3 * square(square(noise(around * 13.0 + 30.0)));
    float rise = rising * fingers * (0.3 + 1.3 * noise(vec3(around * 13.0, 3.6 * level - 2.0 * oceanSplashAge)));
    float cover = smoothstep(0.0, 0.05 + 4.0 * footprint(reach), rise - level);
    vec3 normal = normalize(
      vec3(around.x, -1.1, around.y) + vec3(-around.y, 0.0, around.x) * 3.4 * (streaks.x + streaks.y) + vec3(0.0, 3.0 * streaks.y, 0.0)
    );
    normal *= -sign(dot(normal, ray.direction));
    float rim = square(1.0 + dot(normal, ray.direction));
    float tip = smoothstep(0.2, 0.0, (rise - level) / (0.3 + rise));
    vec3 bent = normalize(ray.direction - 0.6 * normal);
    vec3 color = vec3(0.02, 0.1, 0.09) + oceanHaze(vec3(bent.x, abs(bent.y), bent.z)) * smoothstep(-0.25, 0.2, bent.y);
    color += OCEAN_SUNLIGHT * (2.2 * pow(max(dot(bent, OCEAN_SUN), 0.0), 40.0) + 0.5 * tip) + vec3(0.34, 0.33, 0.34) * (rim + 0.6 * tip);
    cover *= mix(0.42, 1.0, saturate(rim + tip + 0.8 * smoothstep(0.1, 0.4, abs(streaks.y)))) * smoothstep(0.8, 3.0, reach);
    total += vec4(color, 1.0) * cover * (1.0 - total.a);
  }

  return total;
}

vec4 oceanMist(Ray ray, float limit, float age) {
  float burst = smoothstep(4.6, 5.05, age) * (1.0 - smoothstep(5.0, 5.75, age));
  float front = oceanMouth + 9.0 + 5.0 * smoothstep(4.5, 5.6, age);
  vec2 span = (front + ray.origin.z + vec2(-9.0, 9.0)) / max(-ray.direction.z, 0.05);
  span = vec2(max(span.x, 0.3), min(min(span.y, 24.0), limit));
  float puffs = 0.0;

  if (oceanSplashAge > 0.0 && oceanSplashAge < 1.0) {
    span = sphereSpan(ray, oceanSplash + vec3(0.0, 0.5, 0.0), 2.6);
    span = vec2(max(span.x, 0.0), min(span.y, limit));
    puffs = smoothstep(0.0, 0.12, oceanSplashAge) * square(1.0 - oceanSplashAge);
  }

  float steam = window(age, 2.7, 4.9, 0.5);

  if (steam > 0.01 && burst < 0.01) {
    float along = -ray.origin.z;
    vec2 start = ray.origin.xy - vec2(oceanAxis(along) + OCEAN_IMPACT, OCEAN_LEVEL + 0.5);
    vec2 course = vec2(ray.direction.x + 0.125 * (oceanAxis(along + 8.0) - oceanAxis(along)) * ray.direction.z, ray.direction.y);
    float pace = max(dot(course, course), 0.0001);
    float middle = -dot(start, course) / pace;
    float inside = middle * middle - (dot(start, start) - 2.2) / pace;
    span = inside > 0.0 ? middle + vec2(-1.0, 1.0) * sqrt(inside) : vec2(0.0);
    span = vec2(max(span.x, 0.3), min(min(span.y, 26.0), limit));
  } else {
    steam = 0.0;
  }

  if (burst + puffs + steam < 0.01 || span.x >= span.y) {
    return vec4(0.0, 0.0, 0.0, 1.0);
  }

  float clear = 1.0;
  float light = 0.0;
  float stride = (span.y - span.x) / 5.0;

  for (int index = 0; index < 5; index += 1) {
    vec3 point = ray.origin + ray.direction * (span.x + stride * (float(index) + dither));
    float along = -point.z;
    vec2 offset = point.xy - vec2(oceanAxis(along), OCEAN_LEVEL);
    vec2 cloud = (offset - vec2(1.2, 2.7)) / vec2(4.4, 2.6);
    float density =
      0.75 * burst * mix(0.08, 1.0, smoothstep(-1.0, 4.0, along + oceanBase.z)) * exp(-dot(cloud, cloud) - square((along - front) / 5.0));

    if (puffs > 0.0) {
      vec3 local = (point - oceanSplash - vec3(0.0, 0.35, 0.0)) / vec3(1.1, 0.7, 1.1);
      density = 0.9 * puffs * exp(-dot(local, local) / (0.25 + 1.9 * oceanSplashAge));
    }

    if (steam > 0.0) {
      vec2 local = (offset - vec2(OCEAN_IMPACT, 0.45)) / vec2(0.75, 0.6);
      density = 0.3 * steam * exp(-dot(local, local)) * oceanTube(along).form;
    }

    if (density > 0.01) {
      vec3 position = point * vec3(1.1, 1.1, 0.6) + vec3(0.0, -1.2 * age, 7.0 * age);
      float cells = noise(position * 1.2) * 0.62 + 0.4 * noise(position * 4.7 + 5.0);
      density *= 9.0 * square(smoothstep(0.44, 0.72, cells));
      float kept = exp(-density * stride);
      light += clear * (1.0 - kept) * (2.1 - 2.0 * cells);
      clear *= kept;
    }
  }

  float facing = max(dot(ray.direction, OCEAN_SUN), 0.0);
  vec3 color = vec3(0.11, 0.17, 0.24) + vec3(1.0, 0.56, 0.26) * (0.16 * facing + 1.1 * pow(facing, 8.0) + 2.4 * pow(facing, 70.0));

  return vec4(light * (color + vec3(0.4, 0.5, 0.9) * oceanFlash(age) + steam * vec3(0.2, 0.25, 0.24)), clear);
}

vec4 oceanTrace(Ray ray, float limit, float age) {
  float reach = 0.0;
  float stop = min(limit, 260.0);
  float top = age > 0.4 && age < 6.0 ? 5.4 : 2.9;

  if (ray.origin.y > top) {
    reach = ray.direction.y < 0.0 ? (top - ray.origin.y) / ray.direction.y : FAR;
  } else if (ray.direction.y > 0.0) {
    stop = min(stop, (top - ray.origin.y) / ray.direction.y);
  }

  bool hit = false;
  float gap = FAR;
  float stride = 0.0;
  float passed = 0.0;
  float veil = 0.0;
  float veilReach = 0.0;
  float fringe = FAR;
  oceanRing = FAR;

  for (int index = 0; index < 64 && reach < stop; index += 1) {
    vec3 point = ray.origin + ray.direction * reach;
    OceanTube tube = oceanTubeNear(point, age);
    float before = gap;
    float ring = oceanRing;
    float offset = point.x - tube.center.x;

    gap = oceanMap(point, tube, age, reach < 14.0 ? 3 : reach < 45.0 ? 2 : 1);

    if (gap < 0.5 * footprint(reach)) {
      reach -= gap < 0.0 ? stride * gap / (gap - before) : 0.0;
      hit = true;
      break;
    }

    if (offset > 4.7 && point.y > 2.9 && min(ray.direction.x, ray.direction.y) > 0.0) {
      gap = FAR;
      break;
    }

    stride = gap;

    if (ring * oceanRing < 0.0 && max(ring, oceanRing) < 8.0 && oceanPast > -0.25 && oceanPast < 1.1 && tube.form > 0.1) {
      fringe = min(fringe, reach - passed * oceanRing / (oceanRing - ring));
    }

    float spindrift = stride * exp(-2.4 * gap) * smoothstep(0.75, 1.7, oceanCrest);
    veil += spindrift;
    veilReach += spindrift * reach;
    bool open = tube.ridge < 0.4 || tube.form < 0.01 && offset > 0.6;
    float slope = mix(0.6, 0.5, smoothstep(4.0, 30.0, reach)) - ray.direction.y;
    stride *= 1.39 / (open ? max(slope, 0.12) : 0.42 + 1.0 * smoothstep(41.0, 35.0, -point.z) + 1.05 * length(ray.direction.xy));
    stride += (0.012 + 0.0001 * reach) * reach + 0.012;

    if (offset > 4.7 && ray.direction.x < 0.0 && age > 0.4 && age < 6.6) {
      stride = min(stride, 0.2 + (offset - 4.7) / max(-ray.direction.x, 0.05));
    }

    passed = stride;
    reach += stride;
  }

  hit = hit || reach < stop && gap < 0.3 + 0.01 * reach;
  vec3 skyRay = ray.direction;
  vec3 skyWeight = vec3(hit || limit >= FAR ? 1.0 : 0.0);
  vec3 color = vec3(0.0);
  vec3 point = ray.origin + ray.direction * reach;

  if (hit) {
    sceneReach = reach;
    float nudge = max(0.012, 1.2 * footprint(reach));
    vec3 normal = vec3(0.0);
    float along = -point.z;
    OceanTube tube = oceanTubeNear(point, age);
    OceanTube next = oceanTubeNear(point + vec3(0.0, 0.0, nudge), age);

    for (int index = 0; index < 4; index += 1) {
      vec3 corner = vec3(index == 1 ? nudge : 0.0, index == 2 ? nudge : 0.0, index == 3 ? nudge : 0.0);

      OceanTube near = tube;

      if (index == 3) {
        near = next;
      }

      float change = oceanMap(point + corner, near, age, 0);
      normal += index == 0 ? vec3(-change) : change * corner / nudge;
    }

    normal = normalize(normal);

    float lip = oceanLip;
    OceanSpot spot = oceanLocate(point.xy, tube);
    float landing =
      smoothstep(0.4, 0.9, tube.form) *
      max(1.1 * exp(-square(max(oceanLanding, 0.0) / mix(0.95, 0.65, smoothstep(-0.1, -0.8, oceanPast)))) - 0.1, 0.0) *
      smoothstep(TAU, TAU - 0.5, spot.turn);
    float pull = tube.form * exp(-0.9 * max(oceanLanding, 0.0));
    float boil = oceanBoil;
    float blur = footprint(reach) / max(-dot(normal, ray.direction), 0.12);
    float offset = point.x - tube.center.x;
    bool curtain = tube.form > 0.05 && spot.turn > 3.1416 && lip > 0.5;
    bool inner = tube.form > 0.001 && spot.ring < spot.sheet + 0.6 && (spot.turn < 3.1416 || curtain);
    float wall = inner ? smoothstep(0.1, 0.6, tube.form) * smoothstep(0.15, 0.9, spot.turn) : 0.0;
    float arc = inner ? 3.3 * spot.turn + 2.4 * max(spot.ring, 0.0) : -0.92 * spot.side;
    arc = mix(-offset, arc, smoothstep(0.0, 0.25, tube.form));
    vec2 stretch = mix(vec2(1.0), vec2(0.4, 1.35), tube.form);
    vec2 place = vec2(-(arc - 4.6 * age * tube.form), point.z + 60.0 + 0.3 * arc * tube.form) * stretch + vec2(tube.center.x, -60.0);
    vec3 ripple = oceanChop(place, age, 13, max(blur, 0.06 * smoothstep(72.0, 90.0, along)));
    float thickness = mix(4.0, 0.7, smoothstep(2.6, 5.0, point.y - OCEAN_LEVEL));
    thickness = mix(
      thickness,
      spot.sheet + 3.2 * smoothstep(2.6, 1.1, spot.turn),
      smoothstep(0.1, 0.5, tube.form) * smoothstep(1.4, 0.8, spot.ring - spot.sheet) * (curtain || inner ? 1.0 : 0.0)
    );
    thickness = max(thickness - 0.55 * ripple.x, 0.05);
    vec3 across = normalize(cross(normal, vec3(0.0, 0.0, 1.0)) + 1e-4);
    vec3 bump = across * (ripple.y * stretch.x - 0.3 * tube.form * ripple.z) + vec3(0.0, 0.0, ripple.z * stretch.y);

    normal = normalize(normal - mix(1.0, 0.5, tube.form) * (1.0 - 0.8 * landing) * bump);
    normal = normalize(normal - ray.direction * max(dot(normal, ray.direction) + 0.02, 0.0));
    float facing = saturate(-dot(normal, ray.direction));
    float rim = curtain
      ? exp(-square(min(spot.turn - tube.lip + 0.1, 0.0) / 0.45)) *
      (1.0 - landing) *
      smoothstep(4.9, 4.3, age) *
      smoothstep(3.1416, 4.0, spot.turn)
      : 0.0;
    float strands =
      rim > 0.02
        ? smoothstep(0.28, 0.72, oceanThreads(along + 1.3 * max(spot.ring, 0.0), spot.turn + 0.7 * max(spot.ring, 0.0), age))
        : 0.0;
    float mirror =
      fresnel(facing, 0.02) *
      (inner
        ? mix(1.0, mix(0.35, 0.1, smoothstep(0.04, 0.2, spot.ring)), smoothstep(0.8, 2.4, spot.turn) * smoothstep(0.05, 0.4, tube.form))
        : 1.0);
    vec3 thin = max(exp(-thickness * vec3(4.2, 1.35, 1.25)) - vec3(0.0, 0.018, 0.024), 0.0);
    float crest = smoothstep(0.4, 1.5, oceanSwell(point.xz, age).y + 1.3 * ripple.x) * (1.0 - wall) * smoothstep(220.0, 90.0, reach);
    float tilt = saturate(0.35 - 1.1 * dot(normal.xz, normalize(OCEAN_SUN.xz)) - 0.25 * normal.y);
    vec3 glow = thin * vec3(0.5, 0.95, 0.74) + vec3(0.03, 0.62, 0.5) * crest * tilt * (0.5 + 1.0 * crest);
    glow *= mix(1.0, 0.25 + 1.0 * strands, rim);
    float back = 0.12 + 0.88 * pow(saturate(dot(ray.direction, OCEAN_SUN)), 3.0);
    float veins = 0.45 + 1.1 * smoothstep(-0.35, 0.45, ripple.x);
    color = vec3(0.0018, 0.012, 0.0165) + vec3(0.002, 0.017, 0.021) * saturate(normal.y);
    float lace = oceanLace(place * mix(vec2(0.8), vec2(0.75, 1.5), tube.form), blur);
    veins = mix(veins, veins * (0.25 + 2.6 * lace * lace), wall);
    color += 0.9 * glow * back * veins;
    float amount =
      mix(0.1 + 0.34 * crest + 0.18 * ripple.x, 0.13 + 0.2 * smoothstep(3.6, 5.6, spot.turn) + 0.22 * ripple.x, wall) -
      0.2 * saturate(blur * 2.0);
    amount =
      mix(
        amount + (spot.turn > 3.1416 ? 0.34 * pull * smoothstep(TAU, TAU - 1.2, spot.turn) : 0.0),
        0.62 + 0.5 * ripple.x + 0.3 * boil,
        landing
      ) +
      0.65 * rim * strands;
    float foam = smoothstep(0.6, 1.0, lace + amount);
    vec3 white =
      vec3(0.085, 0.14, 0.185) * (0.6 + 0.4 * normal.y) +
      OCEAN_SUNLIGHT * (0.4 * saturate(dot(normal, OCEAN_SUN)) + 0.12 * exp(-1.8 * thickness)) * mix(0.3, 1.0, smoothstep(1.0, 6.0, reach));
    white += 0.6 * glow * back + vec3(0.15, 0.18, 0.3) * oceanFlash(age);
    float grit = 0.0;

    if (landing > 0.05) {
      vec3 flow = point * vec3(2.3, 2.3, 1.7) + vec3(1.1 * age, -3.6 * age, 0.0);
      grit = noise(flow * 7.0) + 0.6 * noise(flow * 19.0);
    }

    vec3 froth =
      vec3(0.3, 0.4, 0.42) * (0.55 + 0.45 * normal.y) + OCEAN_SUNLIGHT * (0.35 + 0.5 * saturate(-normal.z)) + vec3(0.02, 0.09, 0.075);
    white = mix(white, froth * (0.3 + 0.95 * smoothstep(0.0, 0.6, boil)) * (0.35 + 0.85 * grit), landing);
    white += rim * (0.45 * OCEAN_SUNLIGHT + 0.12);
    vec3 inside = vec3(0.0);
    vec3 surface = vec3(0.0);

    int count = age < 1.95 || age > 5.7 ? 1 : OCEAN_DROPS;

    for (int index = 0; index < count; index += 1) {
      vec4 drop = oceanDrop(index);
      vec3 gapTo = drop.xyz - point;
      float spread = dot(gapTo, gapTo);
      vec3 light = mix(BALL_LIGHT, 1.6 * OCEAN_COLORS[index], min(1.5 * drop.w, 1.0));
      surface += light * saturate(0.1 + dot(normal, gapTo) / sqrt(spread)) * 0.45 / (spread + 0.08);
      inside += light * 0.8 / square(1.0 + 1.7 * spread);
      float behind = -drop.z - along;

      if (drop.w > 0.05 && inner && behind > -0.2 && behind < 6.0) {
        float order = 2.0 * float(index);
        float past = oceanLaneTurn(index, age - behind / 17.0);
        float width = 0.05 + 0.05 * max(behind, 0.0);
        float drift =
          abs(3.0 * (spot.turn - past - 0.05 * behind - 0.02 * behind * behind) + 0.45 * ripple.x + 0.1 * sin(1.9 * behind + order)) /
          width;
        float laid = smoothstep(2.6, 3.1, age - behind / 17.0 - 0.045 * order);
        float trail = laid * smoothstep(-0.2, 0.2, behind) * exp(-0.6 * max(behind, 0.0)) * drop.w * wall;
        inside += light * trail * (0.8 / (1.0 + drift * drift * drift * drift) + 0.16 / (1.0 + drift)) * (0.1 + 1.5 * lace * lace);
        foam = max(foam, trail * exp(-square((drift - 1.8) / 0.45)) * smoothstep(0.35, 0.65, lace));
      }
    }

    color += inside * vec3(0.7, 1.0, 0.95) * (0.6 + 0.8 * veins);
    Door door = oceanDoor();
    vec3 shine = along > 80.0 ? doorShine(point, normal, door, MARBLE_COLORS[3]) : vec3(0.0);
    color = mix(color, white + surface * 0.8 + shine * 0.5, foam * 0.88);
    float rough = 0.1 + 0.24 * saturate(blur * 3.0) + 0.4 * foam;
    vec3 local = (point - door.center) * door.turn;
    vec3 shadow = OCEAN_SUN * door.turn;
    float sun = specular(normal, -ray.direction, OCEAN_SUN, rough);
    sun *=
      local.z > 0.0
        ? max(smoothstep(-0.2, 0.3, boxDistance(local.xy - shadow.xy * local.z / shadow.z, DOOR_HALF)), smoothstep(8.0, 24.0, local.z))
        : 1.0;
    color += OCEAN_SUNLIGHT * min(9.0 * sun, 5.0) * mix(1.0, 0.25, wall) * mix(0.15, 1.0, smoothstep(1.0, 9.0, reach)) * (1.0 - 0.7 * foam);

    float clearness = curtain
      ? smoothstep(3.1416, 4.2, spot.turn) *
      smoothstep(0.3, 1.1, point.y - OCEAN_LEVEL) *
      (1.0 - landing) *
      (1.0 - 0.85 * rim) *
      smoothstep(0.55, 0.9, oceanGrow)
      : 0.0;
    vec3 through = normalize(ray.direction - 0.3 * normal + 0.25 * bump);

    vec3 mirrored = reflect(ray.direction, normal);
    mirrored.y = sqrt(square(mirrored.y) + 0.012);
    through.y = abs(through.y) + 0.05;
    skyRay = normalize(mix(mirrored, through, clearness));
    skyWeight = mix(vec3(mirror), 0.75 * thin * vec3(0.7, 1.0, 0.8), clearness) * (1.0 - 0.85 * foam);
    color *= 1.0 - 0.3 * clearness;
    vec3 heading = skyRay * door.turn;

    if (heading.z < -0.01 && local.z > 0.0) {
      float away = -local.z / heading.z;
      float edge = boxDistance(local.xy + heading.xy * away, DOOR_HALF);
      float smear = 0.16 + 0.06 * min(away, 12.0);
      color +=
        skyWeight *
        smoothstep(26.0, 10.0, away) *
        MARBLE_COLORS[3] *
        (4.0 * smoothstep(smear, -smear, edge) + 3.4 / smear * exp(-square(edge / smear)) + 2.2 * exp(-max(edge, 0.0) / 0.6));
    }

    float enclosed = (1.0 - clearness) * smoothstep(0.3, 0.8, tube.form) * smoothstep(1.4, 0.0, spot.ring - 0.5 * ripple.x);

    if (enclosed > 0.01) {
      vec2 start = (point.xy - tube.center) / tube.radii;
      vec2 course = skyRay.xy / tube.radii;
      float pace = max(dot(course, course), 1e-5);
      float middle = dot(start, course);
      float crossing = (sqrt(max(middle * middle - pace * (min(dot(start, start), 0.99) - 1.0), 0.0)) - middle) / pace;
      vec2 other = start + course * crossing;
      float turn = atan(-other.x, -other.y);
      turn += turn < 0.0 ? TAU : 0.0;
      OceanTube far = oceanTube(along - skyRay.z * crossing);
      float covered =
        enclosed * smoothstep(far.lip + 0.3, far.lip - 0.3, turn) * smoothstep(0.0, 0.7, turn) * smoothstep(0.2, 0.7, far.form);
      color += skyWeight * mix(vec3(0.008, 0.04, 0.045), vec3(0.2, 0.6, 0.4), smoothstep(1.4, 4.2, turn)) * covered;
      skyWeight *= 1.0 - covered;
    }
  }

  if (skyWeight.g > 0.004) {
    vec3 sky = oceanSky(skyRay, age, hit ? 2 : pixelAngle > 0.01 ? 3 : 5);
    color += skyWeight * sky;

    if (!hit) {
      float disc = acos(clamp(dot(ray.direction, OCEAN_SUN), -1.0, 1.0));
      color += vec3(60.0, 34.0, 14.0) * smoothstep(0.031, 0.021, disc) * smoothstep(0.55, 0.35, max(sky.b - sky.r, 0.0));
    }
  }

  float alpha = 0.0;
  float far = min(hit ? reach : FAR, limit);

  if (far < FAR) {
    float clear = exp(-0.0045 * far);
    alpha = hit ? 0.0 : clear;
    color = color * clear + oceanHaze(ray.direction) * (1.0 - clear);
    color += hit ? OCEAN_SUNLIGHT * 0.5 * oceanShafts(ray.direction, age) * (1.0 - exp(-0.02 * reach)) : vec3(0.0);
  }

  if (veil > 0.02) {
    vec3 veilPoint = (ray.origin + ray.direction * veilReach / max(veil, 0.001)) * vec3(0.8, 2.2, 1.6) - vec3(3.4, 0.0, -2.4) * age;
    veil = (1.0 - exp(-0.8 * veil)) * smoothstep(0.3, 0.75, 0.6 * noise(veilPoint) + 0.4 * noise(veilPoint * 3.1));
    color = mix(color, vec3(0.12, 0.14, 0.17) + 1.1 * oceanHaze(ray.direction), veil);
  }

  if (fringe < far && age < 4.6) {
    vec4 threads = oceanFringe(ray, fringe, age);
    color = color * (1.0 - threads.a) + threads.rgb;
    alpha *= 1.0 - threads.a;
  }

  vec4 mist = oceanMist(ray, far, age);
  color = color * mist.a + mist.rgb;
  alpha *= mist.a * (1.0 - veil);
  vec4 crown = oceanCrown(ray, far, age);
  color = color * (1.0 - crown.a) + crown.rgb;
  alpha *= 1.0 - crown.a;
  vec4 beads = oceanDroplets(ray, far, age);

  return vec4(color * (1.0 - beads.a) + beads.rgb, alpha * (1.0 - beads.a));
}
