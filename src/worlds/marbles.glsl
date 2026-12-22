const int MARBLES_WORLDS = 10;
const float MARBLES_CELL = 1.25;
const float MARBLES_GALAXY = 46.0;
const float MARBLES_BIRTH = 1.0;
const float MARBLES_WAVE = 7.0;
const float MARBLES_COLLAPSE = 15.0;
// distance of the camera from the marble in the first frame of the film
const float MARBLES_LOOP = 4.813;
// moment of each world that is on show when the film time is one
const float MARBLES_OFFSET[MARBLES_WORLDS] = float[](4.6, 0.6, 5.0, 5.2, 5.2, 4.8, 5.6, 5.2, 5.4, 4.6);
// world in each marble of the first ring, neighbours have to differ in colour
const int MARBLES_ORDER[MARBLES_WORLDS] = int[](1, 0, 4, 5, 2, 6, 8, 9, 3, 7);
const vec3 MARBLES_SKY[MARBLES_WORLDS] = vec3[](
  vec3(0.05, 0.2, 0.7), vec3(1.0, 0.6, 0.3), vec3(0.9, 0.45, 0.3), vec3(0.08, 0.16, 0.6), vec3(0.45, 0.1, 0.3), vec3(0.8, 0.45, 0.12),
  vec3(0.6, 0.06, 0.4), vec3(0.02, 0.3, 0.6), vec3(0.1, 0.8, 0.4), vec3(0.9, 0.35, 0.08)
);
const vec3 MARBLES_GROUND[MARBLES_WORLDS] = vec3[](
  vec3(0.01, 0.05, 0.25), vec3(0.12, 0.25, 0.03), vec3(0.02, 0.16, 0.18), vec3(0.05, 0.08, 0.2), vec3(0.06, 0.03, 0.08),
  vec3(0.2, 0.09, 0.02), vec3(0.03, 0.04, 0.16), vec3(0.0, 0.06, 0.12), vec3(0.02, 0.08, 0.14), vec3(0.03, 0.01, 0.01)
);

float marblesSettle(float start, float age) {
  float since = max(age - start, 0.0);

  return 1.0 - exp(-4.5 * since) * cos(6.5 * since);
}

Camera marblesCamera(float age) {
  if (age > MARBLES_COLLAPSE) {
    float near = smoothstep(15.0, 16.0, age) * (1.0 - smoothstep(16.0, 17.8, age));

    return Camera(vec3(0.0, 0.0, mix(MARBLES_LOOP, 1.9, near)), mat3(1.0), FOCAL);
  }

  vec4 keys[PATH_KEYS] = vec4[](
  vec4(1.5, 0.0, log(2.5), 1.0), vec4(1.4, 0.4, log(5.4), 4.1), vec4(0.34, 1.0, log(4.6), 5.6), vec4(0.24, 1.7, log(4.8), 7.0),
  vec4(0.36, 2.2, log(15.0), 8.7), vec4(0.8, 2.8, log(48.0), 10.8), vec4(1.0, 3.2, log(54.0), 13.0), vec4(1.1, 3.8, log(640.0), 15.0)
  );
  vec3 polar = pathAt(keys, vec3(0.0, 0.05, 0.1), vec3(0.0, 0.3, 1.8), age);
  vec2 rise = vec2(cos(polar.x), sin(polar.x));
  vec2 around = vec2(cos(polar.y), sin(polar.y));
  vec3 outward = vec3(rise.x * around.x, rise.y, rise.x * around.y);

  return lookAt(outward * exp(polar.z), vec3(0.0), vec3(-rise.y * around.x, rise.x, -rise.y * around.y), FOCAL);
}

Marble marblesBall(float age) {
  Marble marble = glassMarble(vec3(0.0));
  marble.reach = age > MARBLES_COLLAPSE ? BALL_RADIUS : -MARBLE_HALO;

  return marble;
}

Part marblesShape(vec3 point) {
  return wholeMarble(point);
}

vec4 marblesPlace(int index, float age) {
  vec3 split = vec3(marblesSettle(2.0, age), marblesSettle(3.0, age), marblesSettle(4.0, age));
  float place = float(index);
  float second = PI * (index < 4 ? 0.5 : 1.5);
  float third = TAU * (floor(place / 2.0) + 0.5) / 5.0;
  float fourth = TAU * (place + 0.5) / 10.0;
  vec2 spot = mix(vec2(0.0), 1.05 * vec2(cos(second), sin(second)), split.x);
  spot = mix(spot, 1.8 * vec2(cos(third), sin(third)), split.y);
  spot = mix(spot, 2.75 * vec2(cos(fourth), sin(fourth)), split.z);
  spot *= rotation2(0.12 * age + 0.55 * max(age - 4.0, 0.0));
  float radius = mix(mix(mix(1.0, 0.86, split.x), 0.74, split.y), 0.64, split.z) * marblesSettle(MARBLES_BIRTH, age);

  return vec4(spot.x, 0.0, spot.y, radius);
}

float marblesDensity(vec3 point) {
  float reach = length(point.xz);
  float arm = abs(fract((atan(point.z, point.x) - 1.5 * log(reach + 1.0)) / TAU * 10.0) - 0.5) * 2.0;
  float width = mix(1.0, 0.5, smoothstep(6.0, 22.0, reach));
  float layer = 1.9 * exp(-reach / 30.0);

  return smoothstep(1.0, 0.0, arm / width) *
  smoothstep(3.8, 5.4, reach) *
  smoothstep(MARBLES_GALAXY, 32.0, reach) *
  exp(-square(point.y / layer));
}

vec3 marblesTone(float arm) {
  float place = mod(arm - 0.5, 10.0);
  int index = int(place);

  return mix(MARBLE_COLORS[index], MARBLE_COLORS[(index + 1) % MARBLES_WORLDS], smoothstep(0.25, 0.75, place - float(index)));
}

vec3 marblesDust(vec3 origin, vec3 direction, float start, float end, float front) {
  vec2 slab = (vec2(-1.9, 1.9) - origin.y) / direction.y;
  start = max(start, min(slab.x, slab.y));
  float stride = max(min(end, max(slab.x, slab.y)) - start, 0.0) / 12.0;
  vec3 total = vec3(0.0);

  for (int index = 0; index < 12; index += 1) {
    vec3 point = origin + direction * (start + stride * (float(index) + dither));
    float reach = length(point.xz);
    float lean = atan(point.z, point.x) - 1.5 * log(reach + 1.0);
    float height = exp(-square(point.y / (0.3 + 0.55 * exp(-reach / 18.0))));
    float cloud = height * exp(-reach / 17.0) * smoothstep(0.0, 9.0, front - reach) * smoothstep(1.0, 4.5, reach);

    if (cloud < 0.002) {
      continue;
    }

    vec3 unwound = vec3(reach * cos(lean), 1.6 * point.y, reach * sin(lean));
    float grain = fbm(unwound * 0.62, 4);
    float ridge = exp(-square((fract(lean / TAU * 10.0 + 0.7 * (grain - 0.5)) - 0.5) / 0.2));
    float lane = smoothstep(0.6, 0.4, fbm(unwound * 1.3 + 9.0, 3));
    float wisp = 0.04 + ridge * (0.12 + 9.0 * grain * grain * grain * grain + 2.0 * pow(1.0 - abs(2.0 * grain - 1.0), 9.0));
    total += mix(marblesTone(lean / TAU * 10.0), vec3(0.75, 0.8, 1.0), 0.12) * cloud * mix(0.15, 1.0, lane) * wisp;
  }

  return total * stride * 1.3;
}

vec3 marblesSparks(vec3 origin, vec3 direction, float limit, float front) {
  vec3 total = vec3(0.0);

  for (int layer = 0; layer < 4; layer += 1) {
    float level = (0.4 * float(layer) - 0.6 - origin.y) / direction.y;

    if (level < 0.0 || level > limit) {
      continue;
    }

    vec3 spot = origin + direction * level;
    float reach = length(spot.xz);
    float scale = layer % 2 == 0 ? 0.42 : 0.9;
    vec2 cell = floor(spot.xz / scale);
    vec3 seed = hash3(cell + 37.0 * float(layer));
    float arm = (atan(spot.z, spot.x) - 1.5 * log(reach + 1.0)) / TAU * 10.0;
    float ridge = 0.12 + exp(-square((fract(arm) - 0.5) / 0.22));
    float wide = 0.012 + 0.8 * footprint(level);
    vec2 beside = spot.xz - (cell + 0.2 + 0.6 * seed.xy) * scale;
    float side = length(vec3(beside, dot(beside, direction.xz)) * vec3(1.0, 1.0, 0.0));
    float shine = pow(seed.z, 7.0) * square(0.012 / wide) * exp(-square(side / wide));
    total +=
      mix(marblesTone(arm), vec3(1.0), 0.25) *
      shine *
      ridge *
      smoothstep(0.0, 3.0, front - reach) *
      smoothstep(3.0, 5.0, reach) *
      smoothstep(58.0, 24.0, reach);
  }

  return total * 120.0;
}

int marblesArm(vec3 point) {
  return int(mod(floor((atan(point.z, point.x) - 1.5 * log(length(point.xz) + 1.0)) / TAU * 10.0), 10.0));
}

vec3 marblesShade(vec3 normal, vec3 direction, int world) {
  float facing = saturate(-dot(normal, direction));
  vec3 color = mix(MARBLES_GROUND[world], MARBLES_SKY[world], smoothstep(-0.3, 0.3, normal.y));
  color += MARBLE_COLORS[world] * 2.6 * pow(saturate(dot(normal, normalize(vec3(0.3, 0.45, 0.2) - direction))), 24.0);

  return color * (0.5 + 0.9 * facing) + MARBLE_COLORS[world] * 0.5 * pow(1.0 - facing, 3.0);
}

float marblesOpen(vec3 normal, vec3 direction, float radius, float reach, int world, float moment, vec3 upright) {
  float facing = saturate(-dot(normal, direction));
  vec3 right = normalize(cross(direction, upright));
  vec3 upward = cross(right, direction);
  vec2 disc = vec2(dot(normal, right), dot(normal, upward));
  float size = min(length(disc), 0.999);
  float bend = 0.95 * size + 0.35 * size * size * size * size;
  float phase = mod(moment + MARBLES_OFFSET[world], 6.0);
  sceneWorld = world;
  sceneAge = 1.0 + phase;
  sceneView = vec3(sin(bend) * disc / max(size, 0.001), -cos(bend));
  scenePixel = min(1.1 * footprint(reach) / radius, 0.2);

  return (1.0 - fresnel(facing, 0.04)) * smoothstep(0.0, 0.25, facing) * smoothstep(0.0, 0.25, phase) * smoothstep(6.0, 5.75, phase);
}

vec4 marblesGroup(Ray ray, float age, vec3 upright) {
  vec2 span = sphereSpan(ray, vec3(0.0), 3.7);
  float reach = max(span.x, 0.0);
  float blend = 0.1;
  vec3 split = vec3(marblesSettle(2.0, age), marblesSettle(3.0, age), marblesSettle(4.0, age));
  float share = -log(10.0) + log(2.0) * split.x + log(2.5) * split.y + log(2.0) * split.z;
  vec3 glow = vec3(0.0);

  for (int visit = 0; visit < 40 && reach < span.y; visit += 1) {
    vec3 point = ray.origin + ray.direction * reach;
    float total = 0.0;
    float most = 0.0;
    int nearest = 0;
    vec3 slope = vec3(0.0);

    for (int index = 0; index < MARBLES_WORLDS; index += 1) {
      vec4 place = marblesPlace(index, age);
      vec3 offset = point - place.xyz;
      float distance = length(offset);
      float weight = exp(clamp((place.w - distance) / blend + share, -40.0, 20.0));
      total += weight;
      slope += offset / max(distance, 0.001) * weight;

      if (weight > most) {
        most = weight;
        nearest = index;
      }
    }

    float gap = -blend * log(max(total, 1e-17));

    if (gap < 0.002) {
      vec4 place = marblesPlace(nearest, age);
      float rival = 0.0;

      for (int index = 0; index < MARBLES_WORLDS; index += 1) {
        vec4 other = marblesPlace(index, age);
        float apart = smoothstep(0.02, 0.3, distance(other.xyz, place.xyz));
        rival = max(rival, apart * exp(clamp((other.w - distance(point, other.xyz)) / blend + share, -40.0, 20.0)) / most);
      }

      float seam = smoothstep(0.42, 1.0, rival);
      vec3 normal = normalize(slope);
      nearest = MARBLES_ORDER[nearest];
      float moment = age - 1.0;
      float open = marblesOpen(normal, ray.direction, 0.6, reach, nearest, moment, upright);
      float facing = saturate(-dot(normal, ray.direction));
      float glint = pow(saturate(dot(reflect(ray.direction, normal), normalize(vec3(0.5, 0.7, 0.4)))), 180.0);
      sceneReach = reach;

      vec3 rim = MARBLE_COLORS[nearest] * (0.55 * pow(1.0 - facing, 2.5) + 0.03);

      return vec4(glow + rim + 5.0 * glint + BALL_LIGHT * 5.0 * seam * seam, open * (1.0 - seam));
    }

    glow += MARBLE_COLORS[MARBLES_ORDER[nearest]] * 0.05 * exp(-gap / 0.12) * min(gap, 0.12);
    reach += max(gap, 0.004);
  }

  return vec4(glow, -1.0);
}

vec4 marblesGalaxy(Ray ray, float limit, float age, vec3 upright) {
  mat2 turn = rotation2(0.12 * age + 0.55 * max(age - 4.0, 0.0) + 1.4 * square(max(age - 12.5, 0.0)));
  vec3 origin = vec3(turn * ray.origin.xz, ray.origin.y).xzy;
  vec3 direction = vec3(turn * ray.direction.xz, ray.direction.y).xzy;
  direction += vec3(lessThan(abs(direction), vec3(1e-5))) * 1e-5;
  float front = 15.0 * (age - MARBLES_WAVE);
  float thickness = 2.5 * MARBLES_CELL;
  vec3 total = marblesSparks(origin, direction, limit, front);
  vec2 slab = (vec2(-thickness, thickness) - origin.y) / direction.y;
  float start = max(min(slab.x, slab.y), 0.0);
  float end = min(max(slab.x, slab.y), limit);
  vec2 ring = sphereSpan(Ray(origin, direction), vec3(0.0), min(front + 1.0, MARBLES_GALAXY));
  start = max(start, ring.x);
  end = min(end, ring.y);
  float clear = 1.0;

  if (start < end) {
    total += marblesDust(origin, direction, start, end, front);
    vec3 point = origin + direction * (start + 0.001);
    vec3 cell = floor(point / MARBLES_CELL);
    vec3 heading = sign(direction);
    vec3 stride = MARBLES_CELL / abs(direction);
    vec3 border = ((cell + 0.5 + 0.5 * heading) * MARBLES_CELL - origin) / direction;
    float reach = start;

    for (int visit = 0; visit < 90 && reach < end; visit += 1) {
      vec3 seed = hash3(cell + 71.0);
      vec3 center = (cell + 0.5 + (seed - 0.5) * 0.44) * MARBLES_CELL;
      float grown = front - length(center.xz);

      if (grown > 0.0 && marblesDensity(center) > 0.06 + 0.5 * seed.y) {
        float radius = mix(0.1, 0.35, square(hash1(seed.z * 91.0))) * (1.0 - exp(-0.7 * grown) * cos(0.9 * grown));
        vec3 offset = center - origin;
        float middle = dot(offset, direction);
        float side = length(offset - middle * direction);
        float blur = max(footprint(middle), 0.001);
        float cover = smoothstep(radius + blur, radius - blur, side) * min(square(1.4 * radius / blur), 1.0);
        int world = marblesArm(center);
        vec3 flare = MARBLE_COLORS[world] * (1.0 + 6.0 * exp(-0.35 * grown));

        if (middle > 0.0 && middle < limit) {
          total +=
            clear * flare * 0.02 * smoothstep(5.0, 14.0, middle) * exp(-side / (1.2 * radius + blur)) * min(square(radius / blur), 1.0);

          if (cover > 0.004) {
            vec3 normal = normalize(direction * (middle - sqrt(max(radius * radius - side * side, 0.0))) - offset);

            if (cover * clear > 0.6 && radius / blur > 26.0) {
              vec3 facing = vec3(normal.xz * turn, normal.y).xzy;
              float open = marblesOpen(facing, ray.direction, radius, middle, world, age + 6.0 * seed.x, upright);
              sceneReach = middle;

              return vec4(total + 0.5 * flare * pow(1.0 - saturate(-dot(normal, direction)), 3.0), clear * open);
            }

            total += clear * cover * marblesShade(normal, direction, world) * (0.6 + 0.4 * flare);
            clear *= 1.0 - cover;
          }
        }
      }

      if (clear < 0.02) {
        break;
      }

      reach = min(border.x, min(border.y, border.z));
      vec3 next = step(border, vec3(reach));
      cell += next * heading;
      border += next * stride;
    }
  }

  return vec4(total, clear);
}

vec3 marblesNova(Ray ray, float limit, float since, float side) {
  vec3 fade = exp(-since * vec3(4.5, 6.0, 8.5));
  vec3 total = 6.0 * fade * exp(-side / (0.16 + 0.5 * (1.0 - fade.r)));
  vec3 normal = normalize(vec3(0.25, 0.9, 0.32));
  float level = -dot(ray.origin, normal) / dot(ray.direction, normal);

  if (level < 0.0 || level > limit) {
    return total;
  }

  vec3 spot = ray.origin + ray.direction * level;
  float reach = length(spot);
  float front = 7.5 * (1.0 - exp(-1.5 * since));
  float around = atan(dot(spot, cross(normal, vec3(1.0, 0.0, 0.0))), spot.x) / TAU + 0.5;
  float slot = around * float(MARBLES_WORLDS);
  vec3 color = mix(MARBLE_COLORS[int(slot) % MARBLES_WORLDS], MARBLE_COLORS[int(slot + 1.0) % MARBLES_WORLDS], fract(slot));
  float streak = 0.35 + 1.3 * noise(vec2(around * 90.0, 3.0 * log(reach + 0.1) - 4.0 * since));
  float ring = exp(-square((reach - front) / (0.03 + 0.03 * front)));
  float trail = 0.35 * smoothstep(front, front - 0.05, reach) * exp(min(reach - front, 0.0) / (0.1 + 0.25 * front));

  return total + color * color * streak * (3.5 * ring + trail) * exp(-2.1 * since) * smoothstep(0.0, 0.1, since);
}

vec4 marblesTrace(Ray ray, float limit, float age) {
  float middle = -dot(ray.origin, ray.direction);
  float side = length(ray.origin + ray.direction * middle);
  float space = smoothstep(3.0, 7.0, age) * (1.0 - smoothstep(15.0, 17.0, age));
  vec3 total = vec3(0.0);
  float clear = 1.0;
  Camera camera = marblesCamera(age);
  vec3 upright = camera.turn * vec3(0.0, 1.0, 0.0);

  if (age > MARBLES_COLLAPSE) {
    total += marblesNova(ray, limit, age - MARBLES_COLLAPSE, side);
  } else {
    float heart = exp(-9.0 * fract(age)) * step(age, MARBLES_BIRTH);
    float burst = exp(-6.0 * max(age - MARBLES_BIRTH, 0.0)) * step(MARBLES_BIRTH, age);
    float distance = length(ray.origin);
    total += BALL_LIGHT * (0.35 * heart * exp(-side / (0.05 * distance)) + 4.0 * burst * exp(-side / (0.09 * distance)));
    float core = smoothstep(3.6, 5.0, age);
    float shrink = smoothstep(12.5, 15.0, age);

    if (middle > 0.0) {
      total +=
        vec3(1.0, 0.85, 0.65) * core * (0.035 / (side * side + 0.02) + shrink * 4.0 * exp(-side / 5.0) + 0.12 * shrink * exp(-side / 38.0));
    }
  }

  if (age > MARBLES_BIRTH && age < 13.0) {
    vec4 group = marblesGroup(ray, age, upright);
    total += group.rgb;

    if (group.a >= 0.0) {
      return vec4(total, group.a);
    }
  }

  if (age > MARBLES_WAVE && age < MARBLES_COLLAPSE) {
    vec4 galaxy = marblesGalaxy(ray, limit, age, upright);
    total += galaxy.rgb * (1.0 + 3.0 * smoothstep(12.5, 15.0, age));
    clear = galaxy.a;

    if (sceneWorld >= 0) {
      return vec4(total, clear);
    }
  }

  if (limit >= FAR && clear * space > 0.01) {
    total += 0.3 * clear * space * holeSky(ray.direction, pixelAngle);
  }

  return vec4(total, limit < FAR ? clear : 0.0);
}
