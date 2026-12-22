const int GLASS_SECTORS = 9;
// the innermost ring breaks into splinters that fly ahead
const int GLASS_RINGS = 5;
// second at which the marble breaks the glass
const float GLASS_HIT = 0.07;
// seconds before and after the first picture during which shards are in sight
const float GLASS_SPAN = 1.35;
// half height of the view that a shard shows of its world
const float GLASS_VIEW = 0.8;
// moment of each world that its shards show
const float GLASS_AGES[10] = float[](6.0, 1.4, 3.6, 0.5, 4.6, 4.4, 3.0, 2.9, 3.0, 3.4);

struct Shard {
  float reach;
  float size;
  float inward;
  int world;
  vec2 spot;
  vec2 edge;
  vec3 normal;
};

float glassBurst(float moment) {
  float since = moment < 0.0 ? max(-moment - 0.1, 0.0) : max(moment - GLASS_HIT, 0.0);

  return 0.02 + 0.17 * (1.0 - exp(-14.0 * since)) + 0.12 * since + 5.0 * square(max(since - 0.65, 0.0));
}

vec2 glassCorner(int ring, int sector) {
  vec2 seed = hash2(vec2(float(ring) * 7.0 + 3.0, float(sector % GLASS_SECTORS) + 0.5));
  float outward = float(ring - 1);
  float size = ring == 0 ? 0.08 : (0.4 + 0.26 * outward + 0.07 * outward * outward) * (0.85 + 0.3 * seed.y);
  float angle = (float(sector) + 0.6 * (seed.x - 0.5) + 0.2 * float(ring)) * TAU / float(GLASS_SECTORS);

  return size * vec2(cos(angle), sin(angle));
}

Shard glassShard(vec2 screen, float burst) {
  Shard shard = Shard(FAR, 1.0, 0.0, -1, vec2(0.0), vec2(0.0), vec3(0.0, 0.0, 1.0));
  vec3 direction = vec3(screen, -FOCAL);
  vec3 heading = normalize(direction);

  for (int index = 0; index < GLASS_RINGS * GLASS_SECTORS; index += 1) {
    int ring = index / GLASS_SECTORS;
    int sector = index % GLASS_SECTORS;
    vec2 first = glassCorner(ring, sector);
    vec2 second = glassCorner(ring + 1, sector);
    vec2 third = glassCorner(ring + 1, sector + 1);
    vec2 fourth = glassCorner(ring, sector + 1);
    vec2 middle = 0.25 * (first + second + third + fourth);
    vec3 seed = hash3(vec2(float(index), 5.5));
    vec3 drift = vec3(middle * (0.5 + 0.7 * seed.x) + 0.3 * (seed.yz - 0.5), 1.0 + 1.2 * seed.z);
    float part = burst;

    if (ring == 0) {
      part = burst + 0.12 + 0.1 * seed.x;
      drift = vec3(normalize(middle) * (1.1 + 1.1 * seed.y), 0.9 + 1.4 * seed.z);
      first = mix(middle, first, 0.35);
      second = mix(middle, second, 0.35);
      third = mix(middle, third, 0.35);
      fourth = mix(middle, fourth, 0.35);
    }

    vec3 center = vec3(middle, -FOCAL) + part * drift;
    float size = max(max(distance(first, middle), distance(second, middle)), max(distance(third, middle), distance(fourth, middle)));

    if (length(cross(heading, center)) > size || center.z > 0.6) {
      continue;
    }

    mat3 turn = rotation3(normalize(vec3(seed.yx - 0.5, 0.4 * (seed.z - 0.5))), part * (1.6 + 2.6 * seed.y));
    float reach = dot(center, turn[2]) / dot(direction, turn[2]);

    if (reach < 0.03 || reach > shard.reach) {
      continue;
    }

    vec2 spot = ((direction * reach - center) * turn).xy + middle;
    vec2 corners[5] = vec2[](first, second, third, fourth, first);
    float gap = -1.0;
    vec2 edge = vec2(0.0);

    for (int side = 0; side < 4; side += 1) {
      vec2 along = normalize(corners[side + 1] - corners[side]);
      float beyond = dot(spot - corners[side], vec2(along.y, -along.x));

      if (beyond > gap) {
        gap = beyond;
        edge = vec2(along.y, -along.x);
      }
    }

    if (gap < 0.0) {
      shard = Shard(reach, size, -gap, (3 * sector + 4 * ring) % 10, spot - middle, edge, turn[2]);
    }
  }

  return shard;
}

vec3 glassDust(vec2 screen, float moment, float burst) {
  vec3 total = vec3(0.0);

  for (int layer = 0; layer < 4; layer += 1) {
    float depth = 1.0 + 0.7 * float(layer);
    vec2 place = screen * depth / (0.35 + 2.2 * burst) * 2.6 + 17.0 * float(layer);
    vec2 cell = floor(place);
    vec3 seed = hash3(cell + 3.0 * float(layer));
    vec2 offset = place - cell - 0.25 - 0.5 * seed.xy;
    float size = 0.018 + 0.03 * seed.z * seed.z;
    float turn = pow(0.5 + 0.5 * sin(40.0 * seed.x + moment * (12.0 + 26.0 * seed.y)), 6.0);
    total += mix(vec3(0.7, 0.9, 1.0), MARBLE_COLORS[int(seed.y * 9.99)], 0.45) * turn * exp(-dot(offset, offset) / (size * size));
  }

  float away = length(screen);
  float after = moment - GLASS_HIT;
  float seen = smoothstep(0.0, 0.07, after) * (1.0 - smoothstep(0.7, 1.1, after)) + 0.7 * window(moment, -1.0, -0.12, 0.3);
  vec3 flash = vec3(1.0, 0.8, 0.55) * 2.6 * smoothstep(-0.02, 0.02, after) * exp(-9.0 * max(after - 0.02, 0.0));

  return total * 2.4 * seen * smoothstep(0.05, 0.3, away) + flash * (exp(-5.0 * away) + 0.18 * exp(-1.1 * away));
}

vec4 glassTrace(vec2 screen, float moment) {
  float burst = glassBurst(moment);
  vec3 total = glassDust(screen, moment, burst);
  Shard shard = glassShard(screen, burst);

  if (shard.world < 0) {
    return vec4(total, 1.0);
  }

  vec3 heading = normalize(vec3(screen, -FOCAL));
  vec3 normal = shard.normal * -sign(dot(heading, shard.normal));
  float bevel = smoothstep(0.045, 0.0, shard.inward);
  float line = exp(-square(shard.inward / (0.0035 + 1.5 * shard.reach / uResolution.y)));
  float sheen = pow(saturate(dot(reflect(heading, normal), normalize(vec3(-0.35, 0.75, 0.55)))), 14.0);
  float light = 0.25 + 0.75 * saturate(dot(shard.edge, normalize(vec2(-0.5, 0.85))));
  total += vec3(0.75, 0.93, 1.0) * (1.6 * line * light + 0.1 * bevel * light + 0.55 * sheen);
  sceneWorld = shard.world;
  sceneAge = GLASS_AGES[shard.world] + moment;
  sceneView = normalize(vec3(shard.spot / shard.size * GLASS_VIEW + 0.3 * bevel * shard.edge, -FOCAL));
  scenePixel = 2.0 / (uResolution.y * FOCAL) * shard.reach * GLASS_VIEW / shard.size;

  return vec4(total, 1.12 * (1.0 - 0.75 * line) * (1.0 - 0.2 * bevel) * (1.0 - 0.6 * pow(1.0 - abs(dot(heading, normal)), 4.0)));
}

vec3 glassMirror(vec3 direction, float moment) {
  float burst = glassBurst(moment) - 0.02;
  float ring = (acos(clamp(direction.z, -1.0, 1.0)) / (1.0 + 2.2 * burst) - 0.62) / 0.5;
  float turn = atan(direction.y, direction.x) / TAU * float(GLASS_SECTORS) + 0.35 * floor(ring);

  if (ring < 0.0 || ring > 4.0) {
    return vec3(0.0);
  }

  vec2 place = vec2(fract(turn), fract(ring));
  vec2 inward = min(place, 1.0 - place) - vec2(0.09, 0.1);
  float gap = min(inward.x, inward.y);
  float pane = smoothstep(0.0, 0.03, gap) * (0.35 + 0.65 * place.y);
  float line = exp(-square(gap / 0.03)) * step(0.0, gap);
  int world = (3 * int(mod(floor(turn), float(GLASS_SECTORS))) + 4 * int(ring)) % 10;
  float above = pow(saturate(dot(normalize(direction.xy + 0.0001), normalize(vec2(-0.62, 0.78)))), 7.0);
  float below = pow(saturate(dot(normalize(direction.xy + 0.0001), normalize(vec2(0.7, -0.7)))), 9.0);
  float lamp = mix(13.0 * above * step(0.9, ring) + 2.5 * below * step(1.9, ring), 1.8 + 3.0 * above, step(2.9, ring));

  return mix(MARBLE_COLORS[world], vec3(1.0), 0.35 + 0.4 * above) * lamp * (pane + line) * exp(-1.5 * burst);
}
