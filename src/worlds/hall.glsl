// half width and height of the mirror hall
const vec2 HALL_SIZE = vec2(4.2, 7.0);
const vec3 HALL_IMPACT = vec3(0.0, 0.0, -6.0);
const float HALL_GATE_STEP = 7.0;
const float HALL_DOOR_DEPTH = -86.6;
const float HALL_DROPS = 14.0;
const float HALL_TUBE = 0.022;
const float HALL_HAZE = 0.02;
// the mirrors end here, everything further away has faded
const float HALL_END = 110.0;
// gates nearer than this fade, their glow would fill the picture many times a second
const float HALL_NEAR = 10.0;

// length of the light path of this pixel so far, through all mirrors
float hallPath = 0.0;

float hallGlide(float start, float end, float age) {
  float blend = ramp(start, end, age);

  return (end - start) * blend * blend * blend * (1.0 - 0.5 * blend) + max(age - end, 0.0);
}

float hallTravel(float age) {
  return 28.0 * hallGlide(4.0, 4.8, age) - 20.0 * hallGlide(6.6, 7.7, age);
}

float hallHeight(float age) {
  if (age < 1.0) {
    return BALL_RADIUS + 2.6 * (1.0 - age * age);
  }

  float since = age - 1.0;
  float spring = 0.4 * sin(PI * ramp(1.75, 2.75, since)) * (1.0 - ramp(1.75, 2.75, since));

  return BALL_RADIUS * (1.0 - smoothstep(0.0, 0.1, since)) +
  1.45 * smoothstep(1.35, 2.2, since) +
  spring +
  0.5 * smoothstep(3.6, 6.4, since);
}

Marble hallBall(float age) {
  Marble marble = glassMarble(HALL_IMPACT + vec3(0.0, hallHeight(age), -hallTravel(age)));
  float burst = window(age, 1.0, 3.6, 0.02);
  marble.reach = mix(0.5 + 0.7 * window(age, 4.2, 6.9, 0.3), 1.75, burst);

  return marble;
}

vec2 hallFold(inout vec2 point, float count, float turn) {
  float slice = TAU / count;
  float angle = atan(point.y, point.x) + turn;
  float slot = floor(angle / slice + 0.5);
  angle -= slot * slice;
  point = length(point) * vec2(cos(angle), sin(angle));

  return vec2(slot, angle);
}

float hallCrown(vec3 point, float spread, float rise) {
  float reach = length(point.xz);
  vec3 local = point;
  vec2 fold = hallFold(local.xz, HALL_DROPS, 0.0);
  float uneven = 0.85 + 0.3 * hash1(fold.x + 3.0);
  float height = 0.72 * rise * (0.89 + 0.11 * cos(HALL_DROPS * fold.y));
  vec2 rim = vec2(spread + 0.3 * height, height);
  float wall = segmentDistance(vec2(reach, point.y), vec2(spread, 0.0), rim) - 0.022;
  float edge = length(vec2(reach, point.y) - rim) - 0.045;
  vec3 root = vec3(rim, 0.0);
  vec3 tip = root + vec3(0.13, 0.26 * uneven, 0.0) * rise;
  float finger = min(segmentDistance(local, root, tip) - 0.03, length(local - tip) - 0.052 * rise);

  return smoothMin(wall, smoothMin(edge, finger, 0.09), 0.05);
}

Part hallSplash(vec3 point, float since, float height) {
  vec3 ground = point + vec3(0.0, height, 0.0);
  float reach = length(point.xz);
  float grown = smoothstep(1.3, 2.3, since);
  float spread = 0.3 + 0.62 * (1.0 - exp(-4.0 * since)) - 0.6 * smoothstep(1.2, 2.1, since);
  float rise = smoothstep(0.0, 0.4, since) * (1.0 - smoothstep(0.75, 1.45, since));
  float film = 0.03 * (1.0 - smoothstep(1.9, 2.5, since)) + 0.002;
  float gap = length(vec2(max(reach - spread, 0.0), ground.y)) - film;

  if (rise > 0.01) {
    float outer = length(max(vec2(reach - 1.32, ground.y - 1.02 * rise - 0.06), 0.0));
    gap = outer > 0.25 ? outer : smoothMin(gap, hallCrown(ground, spread, rise), 0.16);
  }

  float inside = mix(0.09, 0.05, smoothstep(0.0, 0.3, ground.y)) + 0.1 * (1.0 - smoothstep(0.0, 0.25, since));
  Part liquid = glassPart(gap, inside, vec3(1.0, 0.4, 0.09) * (4.0 + 5.0 * exp(-3.0 * since)));
  liquid.metal = 0.35;

  if (grown > 0.0) {
    float top = height * (1.0 - smoothstep(2.15, 2.8, since));
    float along = saturate(ground.y / max(height, 0.01));
    float neck = mix(0.2, 0.035, sqrt(along)) * (1.0 - smoothstep(2.2, 2.75, since));
    float column = length(vec2(reach, max(ground.y - top, 0.0))) - neck;
    liquid.gap = smoothMin(liquid.gap, column * 0.85, 0.34);
    liquid.depth = mix(liquid.depth, neck + 0.05, smoothstep(0.1, 0.5, grown));
    float squash = 1.0 + 0.16 * sin(11.0 * (since - 2.2)) * exp(-2.0 * max(since - 2.2, 0.0)) * step(2.2, since);
    vec3 local = point * vec3(sqrt(squash), 1.0 / squash, sqrt(squash));
    Part ball = glassPart((length(local) - BALL_RADIUS * grown) / 1.1, BALL_RADIUS * grown, 0.5 * BALL_LIGHT);
    liquid = joinParts(liquid, ball, 0.12);
  }

  float free = smoothstep(0.35, 0.6, since);

  if (free > 0.0) {
    float gather = smoothstep(2.35, 3.0, since);
    float orbit = mix(1.32, 0.22, gather * gather);
    float rising = smoothstep(1.2, 2.2, since);
    float level = mix(1.15 + 0.45 * sin(PI * ramp(0.35, 1.7, since)) - height, 0.0, rising);
    float outer = length(vec2(reach - orbit, point.y - level)) - 0.3;

    if (outer > 0.2) {
      liquid.gap = min(liquid.gap, outer);
    } else {
      vec3 local = point;
      float odd = hash1(hallFold(local.xz, HALL_DROPS, 2.6 * square(max(since - 0.9, 0.0))).x + 7.0);
      vec3 place = vec3(
        orbit + 0.12 * (1.0 - gather) * sin(5.0 * odd + 3.0 * since),
        level + 0.16 * rising * sin(TAU * odd + 4.0 * since),
        0.0
      );
      float radius = (0.05 + 0.035 * odd) * free;
      liquid = joinParts(liquid, glassPart(length(local - place) - radius, radius, vec3(2.6, 1.3, 0.45)), 0.02 + 0.16 * gather);
    }
  }

  liquid.gap *= 0.9;

  return liquid;
}

Part hallFlight(vec3 point, float age) {
  float since = age - 4.0;
  float wobble = exp(-3.5 * since);
  float stretch = 1.0 + 0.24 * window(age, 4.6, 6.6, 0.5) + 0.22 * wobble * cos(19.0 * since);
  vec3 local = point * vec3(sqrt(stretch), sqrt(stretch), 1.0 / stretch);
  float bump = 0.02 * wobble * sin(14.0 * point.x + 9.0 * age) * sin(14.0 * point.y) * sin(14.0 * point.z);
  Part marble = glassPart((length(local) - BALL_RADIUS) / max(sqrt(stretch), 1.0) + bump, BALL_RADIUS, BALL_LIGHT * (1.0 + 5.0 * wobble));
  float loose = smoothstep(4.4, 5.0, age) * (1.0 - smoothstep(6.4, 7.0, age));

  if (loose > 0.001) {
    vec3 drop = point;
    float slot = hallFold(drop.xy, 7.0, 3.0 * age + 6.0 * loose).x;
    float radius = 0.12 * smoothstep(0.0, 0.3, loose);
    drop -= vec3(0.64 * loose * (1.0 + 0.1 * exp(-6.0 * fract(2.0 * age))), 0.0, 0.22 * loose);
    float gap = (length(drop * vec3(1.0, 1.0, 0.6)) - radius) * 0.9;
    marble = joinParts(marble, glassPart(gap, radius, 2.4 * MARBLE_COLORS[int(mod(slot, 7.0))]), 0.14);
  }

  return marble;
}

Part hallShape(vec3 point, float age) {
  if (age < 1.0) {
    float stretch = 1.0 + 0.14 * age * age;
    vec3 local = point * vec3(sqrt(stretch), 1.0 / stretch, sqrt(stretch));

    return glassPart((length(local) - BALL_RADIUS) / sqrt(stretch), BALL_RADIUS, BALL_LIGHT);
  }

  if (age < 4.0) {
    return hallSplash(point, age - 1.0, hallHeight(age));
  }

  return hallFlight(point, age);
}

Door hallDoor() {
  return Door(vec3(0.0, 2.3, HALL_DOOR_DEPTH), mat3(1.0));
}

Camera hallCamera(float age) {
  vec3 ball = hallBall(age).center;
  float since = max(age - 1.0, 0.0);
  float settle = smoothstep(2.1, 3.1, since);
  float swing = -1.25 * (1.0 - smoothstep(1.0, 4.3, age));
  float reach = mix(4.4, 2.9, smoothstep(0.1, 1.3, age)) + 0.5 * window(age, 5.2, 6.4, 1.1) + 0.3 * smoothstep(5.0, 7.4, age);
  float shake = 0.09 * sin(34.0 * since) * exp(-7.0 * since) * step(1.0, age);
  float height = mix(1.0, 0.62, smoothstep(0.4, 1.6, age));
  height = mix(height, ball.y + 0.35, smoothstep(2.0, 3.6, since));
  vec3 origin = vec3(ball.x + sin(swing) * reach, height + shake, ball.z + cos(swing) * reach);
  float target = mix(mix(ball.y, 0.12, smoothstep(0.0, 0.45, age)), 0.52, smoothstep(0.95, 1.4, age));
  vec3 look = vec3(ball.x, mix(target, ball.y, settle), ball.z) - origin;
  look = normalize(mix(normalize(look), vec3(0.0, 0.0, -1.0), smoothstep(5.6, 7.6, age)));

  return lookAt(origin, origin + look, vec3(0.0, 1.0, 0.0), FOCAL - 0.32 * window(age, 5.0, 6.4, 1.0));
}

vec3 hallColor(float gate) {
  float along = saturate(-(gate + 0.5) / 12.0) * 4.0;
  vec3 color = mix(vec3(0.06, 0.32, 1.0), vec3(0.05, 0.75, 1.0), saturate(along));
  color = mix(color, vec3(0.42, 0.14, 1.0), saturate(along - 1.0));
  color = mix(color, vec3(1.0, 0.07, 0.42), saturate(along - 2.0));

  return mix(color, vec3(1.0, 0.42, 0.07), saturate(along - 3.0));
}

vec3 hallTube(float gap, float slant, vec3 color, float width, float blur) {
  float near = abs(gap) * slant;
  float radius = max(width, 0.8 * blur);
  float core = width / radius * smoothstep(radius * 1.4, radius * 0.5, near);
  float soft = max(0.035, blur);

  return (color + 0.35) * 9.0 * core + color * (0.9 * 0.035 / soft * exp(-near / soft) + 0.028 / (near + 0.07) * exp(-near / 0.7));
}

vec4 hallGate(vec2 spot, vec3 direction, float gate, float blur, float ball, float age) {
  float since = age - 1.0 - 0.125 * abs(gate);
  float passed = (gate * HALL_GATE_STEP + HALL_IMPACT.z - ball) * step(4.0, age);
  float behind = step(0.0, passed) * step(4.0, age);
  float group = mod(floor((-gate + 0.5) / 3.0), 3.0);
  float sides = group < 0.5 ? 6.0 : group < 1.5 ? 4.0 : 3.0;
  float turn = 0.16 * gate + 0.12 * age + behind * 1.1 * smoothstep(0.0, 20.0, passed);
  vec2 local = rotation2(turn) * (spot - vec2(0.0, 3.4));
  float slice = TAU / sides;
  float angle = (floor(atan(local.y, local.x) / slice) + 0.5) * slice;
  vec2 normal = vec2(cos(angle), sin(angle));
  float round = 0.12 + 0.12 * group;
  float circle = length(local);
  float gap = mix(dot(local, normal) - 2.62 + 0.32 * group, circle - 2.9, round);
  normal = normalize(mix(normal, local / circle, round)) * rotation2(turn);
  float along = dot(vec2(-normal.y, normal.x), direction.xy);
  float slant = abs(direction.z) / sqrt(max(1.0 - along * along, 0.0001));
  float band = smoothstep(-blur, blur, gap) * smoothstep(0.42 + blur, 0.42 - blur, gap);
  vec3 light = vec3(0.0);

  if (since > 0.0) {
    vec3 color = hallColor(gate);
    float beat = 0.75 + 0.55 * exp(-5.0 * fract(2.0 * age + 0.125 * gate));
    float flash = beat + 2.5 * exp(-5.0 * since) + behind * 2.2 * exp(-passed / 8.0);
    float flicker = since < 0.3 ? step(0.35, hash1(floor(since * 40.0) + gate)) : 1.0;
    float plate = 0.6 + 0.4 * smoothstep(0.02, 0.05, abs(fract(atan(local.y, local.x) * 5.0) - 0.5));
    light = hallTube(gap, slant, color, HALL_TUBE, blur) + 0.35 * hallTube(gap - 0.42, slant, color, 0.008, blur);
    light += band * color * plate * (0.5 * 0.1 / (0.1 + blur) * exp(-max(gap, 0.0) / (0.1 + blur)) + 0.03);
    light *= flash * flicker;
  }

  return vec4(light, band);
}

vec2 hallRipple(vec2 spot, float ball, float age) {
  vec2 offset = spot - HALL_IMPACT.xz;
  float reach = length(offset);
  float since = age - 1.0;
  vec2 slope = 0.006 * (vec2(noise(spot * 1.7 + age), noise(spot * 1.7 - age + 40.0)) - 0.5);

  if (since > 0.0) {
    float front = 3.6 * since;
    float ring = sin(11.0 * (reach - front)) * smoothstep(front, front - 0.7, reach) * exp(-0.9 * since - 0.5 * max(front - reach, 0.0));
    slope += offset / max(reach, 0.05) * ring * 0.3 / (0.6 + 0.5 * reach);
  }

  float wake = (spot.y - ball) * step(4.0, age);

  if (wake > 0.0) {
    float side = abs(spot.x) - 0.22 * wake;
    slope.x += spot.x / (abs(spot.x) + 0.1) * 0.05 * sin(9.0 * side) * exp(-square(side / 0.5) - 0.16 * wake);
  }

  return slope;
}

vec4 hallTrace(Ray ray, float limit, float age) {
  vec3 direction = ray.direction + vec3(lessThan(abs(ray.direction), vec3(1e-5))) * 1e-5;
  vec2 border = vec2(direction.x > 0.0 ? HALL_SIZE.x : -HALL_SIZE.x, direction.y > 0.0 ? HALL_SIZE.y : 0.0);
  vec2 walls = max((border - ray.origin.xy) / direction.xy, 0.0);
  float reach = min(walls.x, walls.y);
  float end = min(reach, limit);
  vec3 ball = hallBall(age).center;
  float before = hallPath;
  float heading = direction.z < 0.0 ? -1.0 : 1.0;
  float slot = (ray.origin.z - HALL_IMPACT.z) / HALL_GATE_STEP - 0.5;
  float gate = (heading < 0.0 ? floor(slot) : ceil(slot)) + 0.5;
  vec3 total = vec3(0.0);
  float clear = 1.0;

  for (int index = 0; index < 16; index += 1) {
    float distance = (gate * HALL_GATE_STEP + HALL_IMPACT.z - ray.origin.z) / direction.z;

    if (distance > end) {
      break;
    }

    hallPath = before + max(distance, 0.0);
    vec4 frame = hallGate(ray.origin.xy + direction.xy * distance, direction, gate, footprint(distance), ball.z, age);
    total += clear * frame.rgb * exp(-HALL_HAZE * hallPath) * smoothstep(HALL_END, 70.0, distance) * smoothstep(0.0, HALL_NEAR, hallPath);
    clear *= 1.0 - frame.a;
    gate += heading;

    if (clear < 0.01) {
      sceneReach = distance;

      return vec4(total, 0.0);
    }
  }

  hallPath = before + min(end, HALL_END);

  if (limit < reach || reach > HALL_END) {
    return vec4(total, limit < FAR ? clear : 0.0);
  }

  vec3 point = ray.origin + direction * reach;
  float front = 24.0 * (age - 1.0) - length(point - HALL_IMPACT);
  float seen = smoothstep(0.0, 1.5, front);
  float shock = exp(-abs(front) / 0.12) * step(1.0, age) * exp(-1.4 * (age - 1.0));
  float fade = clear * exp(-HALL_HAZE * hallPath);
  vec3 normal = vec3(0.0, 1.0, 0.0);
  float mirror = 0.0;
  sceneReach = reach;

  if (walls.y < walls.x && direction.y < 0.0) {
    vec2 slope = hallRipple(point.xz, ball.z, age);
    normal = normalize(vec3(-slope.x, 1.0, -slope.y));
    mirror = 0.42 + 0.55 * pow(1.0 - saturate(-direction.y), 3.0);
    total += fade * (0.02 * ballShine(point, normal, ball) * step(age, 1.0) + shock * vec3(0.5, 1.4, 3.0));
  } else {
    bool side = walls.x < walls.y;
    vec2 panel = vec2(point.z / 2.5, side ? point.y / 2.3333 : point.x / 2.1);
    vec2 inner = (abs(fract(panel) - 0.5) - 0.5) * -2.4;
    vec2 tilt = (hash2(floor(panel) + (side ? 17.0 * sign(direction.x) : 5.0)) - 0.5) * 0.012;
    normal = side ? normalize(vec3(-sign(direction.x), tilt)) : normalize(vec3(tilt.x, -1.0, tilt.y));
    float blur = footprint(reach);
    mirror = 0.5 * seen * smoothstep(0.004 - blur, 0.012 + blur, min(inner.x, inner.y));
    float lamp = length(inner);
    float radius = max(0.022, blur);
    float odd = hash1(floor(panel + 0.5) + 3.0);
    vec3 glow = mix(vec3(0.55, 0.75, 1.0), vec3(1.0, 0.75, 0.5), step(0.72, odd)) * (0.7 + 0.3 * sin(3.0 * age + 40.0 * odd));
    float dot = 5.0 * square(0.022 / radius) * smoothstep(1.4 * radius, 0.6 * radius, lamp) + 0.0008 / (lamp * lamp + 0.004);
    total += fade * (glow * dot * seen + shock * vec3(0.1, 0.4, 1.4));
  }

  sceneMirror = reflect(direction, normal);

  return vec4(total, clear * mirror);
}
