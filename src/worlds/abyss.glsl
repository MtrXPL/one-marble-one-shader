// towards the pale spot of daylight on the surface
const vec3 ABYSS_SUN = vec3(0.2, 0.77, -0.606);
// loss of light per metre of water, the tint comes on top and is measured from the eye
const float ABYSS_MURK = 0.0135;
const vec3 ABYSS_TINT = vec3(0.021, 0.004, 0.0);
const float ABYSS_FLOOR = -24.0;
const float ABYSS_REEF_TOP = -11.8;
// height of the tallest thing that grows on the sea floor
const float ABYSS_GROWTH = 2.15;
// farther away corals are drawn on the ground only
const float ABYSS_BLEND = 38.0;
// the reef fades into the murk before this distance
const float ABYSS_SIGHT = 135.0;
// a ray whose pixels grow faster than this comes from the curved glass of the marble
const float ABYSS_ROUGH = 0.006;
const float ABYSS_CELL = 2.7;
const float ABYSS_SHOAL_CELL = 0.76;
// where the first ring of living light starts on the sea floor
const vec2 ABYSS_SPRING = vec2(-0.5, -29.0);
const float ABYSS_GIANT_RADIUS = 12.6;
const int ABYSS_PEARLS = 7;
const vec2 ABYSS_LEAN = vec2(0.03, 0.05);
const int ABYSS_JELLY_COUNT = 14;
// place and bell radius, the first one is the giant and gets its place from the state
const vec4 ABYSS_JELLIES[ABYSS_JELLY_COUNT] = vec4[](
  vec4(0.0, 0.0, 0.0, ABYSS_GIANT_RADIUS), vec4(0.9, 3.2, -17.0, 0.95), vec4(-9.5, -2.0, -27.0, 1.7), vec4(11.0, 0.0, -34.0, 2.3),
  vec4(-18.0, 7.0, -50.0, 3.2), vec4(24.0, 12.0, -66.0, 3.8), vec4(-6.5, -13.5, -41.0, 1.1), vec4(6.0, -12.0, -45.0, 1.5),
  vec4(-19.0, 13.0, -84.0, 2.8), vec4(13.0, 20.0, -84.0, 2.1), vec4(-6.5, 9.5, -80.0, 1.1), vec4(8.0, 7.0, -90.0, 1.5),
  vec4(-27.0, 24.0, -112.0, 4.2), vec4(24.0, 9.0, -122.0, 4.6)
);
const vec3 ABYSS_CORAL = vec3(1.0, 0.26, 0.3);
const vec3 ABYSS_VIOLET = vec3(0.42, 0.16, 1.0);
const vec3 ABYSS_TURQUOISE = vec3(0.05, 0.85, 0.9);
const vec3 ABYSS_AMBER = vec3(1.0, 0.55, 0.16);
const vec3 ABYSS_COBALT = vec3(0.06, 0.2, 1.0);

struct AbyssHit {
  float reach;
  vec3 color;
};

#define abyssCenter stateA.xyz
// radius of the glass, also while it is a bubble
#define abyssRadius stateA.w
#define abyssEye stateB.xyz
// how far the glass has become a jellyfish
#define abyssBell stateB.w
// orientation of the small jellyfish, y is its axis
#define abyssFrame mat3(stateC.xyz, stateD.xyz, stateE.xyz)
#define abyssThin stateC.w
#define abyssBeat stateD.w
// how far the pearls have left the core
#define abyssSwarm stateE.w
#define abyssGiant stateF.xyz
#define abyssShoal stateG.xyz
#define abyssOpening stateG.w
#define abyssWhale stateH.xyz

float abyssPulse(float phase) {
  phase = fract(phase);

  return smoothstep(0.0, 0.24, phase) * (1.0 - smoothstep(0.24, 0.95, phase));
}

vec3 abyssHue(float seed) {
  float slot = fract(seed) * 5.0;

  if (slot < 1.0) {
    return ABYSS_CORAL;
  }

  if (slot < 2.2) {
    return ABYSS_VIOLET;
  }

  if (slot < 3.8) {
    return ABYSS_TURQUOISE;
  }

  return slot < 4.3
    ? ABYSS_AMBER
    : ABYSS_COBALT;
}

vec3 abyssWater(vec3 direction) {
  float rise = 0.5 + 0.5 * direction.y;
  float sun = saturate(dot(direction, ABYSS_SUN));
  float level = exp(clamp(abyssEye.y - 10.0, -40.0, 20.0) / 38.0);
  vec3 color = mix(vec3(0.0006, 0.0035, 0.016), vec3(0.002, 0.034, 0.15), rise * rise * rise);

  return (color + vec3(0.012, 0.13, 0.3) * (0.35 * pow(sun, 5.0) + 0.6 * pow(sun, 28.0))) * level;
}

float abyssShafts(vec3 point, float age) {
  vec2 spot = point.xz - ABYSS_SUN.xz / ABYSS_SUN.y * point.y;
  float wide = noise(spot * 0.1 + vec2(0.11, 0.05) * age);
  float narrow = 0.5 + 0.5 * sin(0.83 * spot.x + 0.31 * spot.y + 5.0 * wide + 0.5 * age);
  float beams = smoothstep(0.38, 0.95, wide * 0.85 + narrow * 0.25);

  return beams * beams * exp(min(point.y - 26.0, 0.0) / 19.0);
}

float abyssGlow(vec3 offset, vec3 direction, float limit, float size) {
  float middle = -dot(offset, direction);
  float width = sqrt(max(dot(offset, offset) - middle * middle, 0.0) + size * size);
  float span = atan((limit - middle) / width) + atan(middle / width);

  return span * square(size / width) / PI;
}

float abyssWave(vec2 spot, float age) {
  float since = age - 1.75 - length(spot - ABYSS_SPRING) / 27.0;
  float beat = fract(since);

  return since < 0.0
    ? 0.0
    : 0.62 * smoothstep(0.0, 0.5, since) * smoothstep(1.2, 4.0, age) + 3.4 * exp(-5.0 * beat) * smoothstep(0.0, 0.04, beat);
}

float abyssGround(vec2 spot) {
  float broad = sin(0.16 * spot.x + 0.05 * spot.y + 0.7);
  float slant = sin(0.17 * spot.y - 0.08 * spot.x + 1.7 * broad);
  float small = sin(0.52 * spot.x - 0.37 * spot.y + 2.0 * slant);

  return ABYSS_FLOOR + 2.0 + 4.5 * smoothstep(14.0, 50.0, abs(spot.x)) + 2.7 * broad * slant + 0.45 * small;
}

vec4 abyssPlot(vec2 spot, out vec3 seed) {
  float row = floor(spot.y / ABYSS_CELL);
  spot.x += ABYSS_CELL * hash1(row + 0.5);
  vec2 cell = vec2(floor(spot.x / ABYSS_CELL), row);
  spot -= (cell + 0.5) * ABYSS_CELL;
  seed = hash3(cell + 71.0);

  return vec4(spot - (seed.xy - 0.5) * 0.6, seed.z, 0.35 + 0.65 * seed.y * seed.y);
}

vec3 abyssReef(vec3 point, vec3 heading, float age) {
  float ground = point.y - abyssGround(point.xz);
  float across = length(heading.xz) + 1e-5;
  float closing = max(-heading.y, 0.0) + 0.85 * across;

  if (ground > ABYSS_GROWTH + 0.3) {
    return vec3(ground, 0.0, (ground - ABYSS_GROWTH) / closing);
  }

  vec3 result = vec3(ground * 0.75, 0.0, ground / closing);
  float distant = length(point - abyssEye);

  if (distant > ABYSS_BLEND) {
    return result;
  }

  vec3 seed = vec3(0.0);
  vec4 plot = abyssPlot(point.xz, seed);
  float size = plot.w * smoothstep(ABYSS_BLEND, 0.7 * ABYSS_BLEND, distant);
  float middle = dot(plot.xy, heading.xz) / across;
  float aside = abs(plot.x * heading.z - plot.y * heading.x) / across;
  vec2 leave = 0.5 * ABYSS_CELL / (abs(heading.xz) + 1e-5) - (plot.xy + (seed.xy - 0.5) * 0.6) / (heading.xz + 1e-5);
  float exit = max(min(leave.x, leave.y), 0.0) + 0.04;

  if (aside > 1.3 * size || middle > 1.3 * size) {
    result.z = min(result.z, exit);

    return result;
  }

  vec3 local = vec3(plot.x, ground + 0.1, plot.y) / size;
  float kind = min(floor(seed.z * 6.0), 5.0);
  float gap = length(local - vec3(0.0, 0.85, 0.0)) - 1.35;

  if (gap > 0.2) {
    result.z = min(result.z, min(gap * size, exit));

    return result;
  }

  if (kind < 1.0) {
    float turn = atan(local.z, local.x) / TAU * 6.0;
    float slot = round(turn);
    float tall = 1.0 + 0.8 * hash1(slot + seed.x * 40.0);
    float angle = (turn - slot) * TAU / 6.0;
    float reach = length(local.xz);
    vec2 bore = vec2(reach * cos(angle) - 0.42 - 0.22 * local.y, reach * sin(angle));
    float tube = length(bore) - 0.17 - 0.05 * local.y;
    gap = max(max(tube, local.y - tall), -max(tube + 0.07, tall - 0.5 - local.y)) * 0.85;
  } else if (kind < 2.0) {
    gap = length(local * vec3(1.0, 1.35, 1.0)) - 0.95;
    gap += 0.03 * sin(9.0 * local.x + 3.0 * sin(5.0 * local.z)) * sin(8.0 * local.z + 3.0 * sin(6.0 * local.x));
    gap *= 0.7;
  } else if (kind < 4.0) {
    local.xz = local.xz * rotation2(seed.x * 9.0);
    local.z += 0.16 * local.y * sin(0.9 * age + 0.5 * point.x) + 0.07 * sin(3.0 * local.x + 2.0 * local.y - 1.4 * age);
    float disc = length(local.xy - vec2(0.0, 1.05)) - 0.95 - 0.07 * sin(9.0 * atan(local.x, local.y - 0.8));
    gap = min(max(disc, abs(local.z) - 0.02), length(local.xz) + max(local.y - 0.7, 0.0) - 0.06) * 0.8;
  } else if (kind < 5.0) {
    float turn = atan(local.z, local.x) / TAU * 5.0;
    float angle = (turn - round(turn)) * TAU / 5.0;
    vec3 branch = vec3(length(local.xz) * vec2(cos(angle), sin(angle)), local.y).xzy;
    float trunk = segmentDistance(branch, vec3(0.05, 0.0, 0.0), vec3(0.75, 1.15, 0.0)) - 0.09;
    branch.z = abs(branch.z);
    float twig = segmentDistance(branch, vec3(0.36, 0.55, 0.0), vec3(0.6, 1.45, 0.42)) - 0.065;
    gap = smoothMin(trunk, twig, 0.1) * 0.85;
  } else {
    local.x += 0.12 * sin(1.7 * local.y + 9.0 * seed.x);
    float tall = 1.4 + 0.8 * seed.x;
    float reach = length(local.xz);
    float knots = 0.05 * sin(7.0 * local.y + 3.0 * local.x) * sin(6.0 * local.z + 2.0 * local.y);
    float wall = reach - 0.12 - 0.6 * exp(-2.4 * local.y) - knots;
    float torn = tall + 0.22 * sin(9.0 * local.x + 20.0 * seed.x) * sin(8.0 * local.z);
    gap = max(max(wall, local.y - torn), -max(reach - 0.07, torn - 0.6 - local.y)) * 0.65;
  }

  gap *= size;

  if (gap < result.x) {
    result.xy = vec2(gap, kind + 1.0);
  }

  result.z = min(result.z, min(gap, exit));

  return result;
}

vec3 abyssReefColor(vec3 point, vec3 normal, float kind, float blur, float age) {
  vec3 seed = vec3(0.0);
  vec4 plot = abyssPlot(point.xz, seed);
  float ground = point.y - abyssGround(point.xz);
  vec3 local = vec3(plot.x, ground + 0.1, plot.y) / plot.w;
  float region = noise(point.xz * 0.06 + 21.0);
  vec3 hue = seed.x > 0.72 ? abyssHue(seed.x * 7.0) : abyssHue(region * 1.7 + 0.12 * seed.y);
  float fine = noise(point * 6.0);
  vec3 albedo = mix(vec3(0.07, 0.08, 0.1), vec3(0.16, 0.13, 0.12), fine);
  vec3 emission = vec3(0.0);
  float distant = smoothstep(0.7 * ABYSS_BLEND, ABYSS_BLEND, length(point - abyssEye));
  float detail = smoothstep(0.12, 0.02, blur);
  vec2 tile = floor(point.xz * 3.2);
  vec3 polyp = hash3(tile);
  float away = length(point.xz * 3.2 - tile - 0.2 - 0.6 * polyp.xy);
  float dots = exp(-square(away / 0.14)) * step(0.62, polyp.z);
  emission += abyssHue(polyp.x * 5.0 + polyp.y) * mix(0.05, dots * 2.2, detail);
  float moss = noise(point.xz * 0.23 + 3.0);
  float stream = noise(point.xz * 0.075) + 0.3 * noise(point.xz * 0.29 + 5.0) - 0.65;
  vec3 meadow = mix(ABYSS_TURQUOISE, ABYSS_VIOLET, smoothstep(0.3, 0.65, moss));
  emission += meadow * 0.3 * square(smoothstep(0.35, 0.8, moss)) * (0.3 + fine);
  float swell = noise(point.xz * 0.045 + 9.0);
  float flow = 0.75 + 0.5 * sin(0.9 * point.x + 0.7 * point.z - 4.0 * age);
  float crumb = mix(0.5, noise(point * 23.0), smoothstep(0.05, 0.012, blur));
  vec3 vein = mix(vec3(0.1, 0.8, 1.0), ABYSS_CORAL, smoothstep(0.55, 0.75, moss));
  emission += vein * (0.5 + 4.0 * swell * swell) * exp(-square(stream / (0.01 + 0.03 * swell))) * (0.4 + 0.9 * fine) * flow;
  emission *= 0.25 + 1.5 * crumb;
  albedo *= 0.5 + crumb;

  if (distant > 0.0) {
    float leaves = noise(point.xz * 2.9);
    float bush = length(plot.xy) + 0.9 * (leaves - 0.5);
    float grown = smoothstep(plot.w * 1.1, plot.w * 0.55, bush);
    emission = mix(emission, hue * (0.1 + 1.1 * leaves * leaves), 0.75 * grown * distant);
    vec2 tuft = point.xz * 1.15 + 0.35 * sin(point.zx * 0.9);
    vec2 small = floor(tuft);
    vec3 look = hash3(small + 5.0);
    float knob = length(tuft - small - 0.3 - 0.4 * look.xy);
    emission +=
      mix(meadow, hue, 0.5) * smoothstep(0.4, 0.05, knob) * look.z * look.z * smoothstep(0.35, 0.6, moss + 0.2 * look.x) * 0.8 * distant;
  }

  if (kind > 0.5) {
    albedo = mix(albedo, hue * 0.35, 0.6);
    emission *= 0.25;
  }

  if (kind > 4.5 && kind < 5.5) {
    float tip = smoothstep(0.55, 1.45, local.y);
    emission += hue * (0.06 + 1.6 * tip * tip);
  } else if (kind > 5.5) {
    float tall = 1.4 + 0.8 * seed.x;
    float throat = smoothstep(tall - 0.5, tall, local.y);
    albedo = vec3(0.08, 0.07, 0.07) * (0.4 + fine);
    emission += vec3(1.0, 0.3, 0.05) * throat * (0.5 * throat + 1.6 * smoothstep(0.55, 0.75, fine));
  } else if (kind > 2.5) {
    vec2 leaf = vec2(local.xz * rotation2(seed.x * 9.0)).x * vec2(1.0, 0.0) + vec2(0.0, local.y - 0.1);
    float turn = atan(leaf.x, leaf.y) * 4.0;
    float reach = length(leaf);
    float fork = abs(fract(turn + 0.08 * sin(9.0 * reach)) - 0.5) - 0.25 * smoothstep(0.35, 0.9, reach);
    fork = abs(fork) - 0.125 * smoothstep(1.0, 1.5, reach);
    float vein = exp(-square(fork * reach / 0.05));
    float mesh = 0.5 + 0.5 * sin(34.0 * reach) * sin(60.0 * turn / 4.0);
    emission += hue * (0.1 + 1.2 * vein + 0.25 * mesh * detail + 0.8 * smoothstep(1.6, 2.0, reach));
  } else if (kind > 1.5) {
    float maze = sin(9.0 * local.x + 3.0 * sin(5.0 * local.z)) * sin(8.0 * local.z + 3.0 * sin(6.0 * local.x));
    emission += hue * (0.08 + 1.1 * exp(-square(maze / 0.16)));
  } else if (kind > 0.5) {
    emission += hue * (0.06 + 1.5 * smoothstep(0.7, 1.7, local.y) * (0.4 + 0.6 * fine));
  }

  float near = exp(-dot(point - abyssCenter, point - abyssCenter) / 26.0) * smoothstep(1.0, 1.8, age);
  float power = abyssWave(point.xz, age) + 1.1 * near + 0.05;
  emission += meadow * 0.05 * (0.3 + fine) * smoothstep(0.9, 2.4, power);
  float open = saturate(0.35 + 0.5 * normal.y + 0.25 * ground);
  vec3 light = vec3(0.012, 0.05, 0.12) * (0.4 + 0.6 * normal.y) + 5.0 * ballShine(point, normal, abyssCenter);
  light += meadow * 0.12 * abyssWave(point.xz + normal.xz * 2.0, age);
  vec3 toGiant = abyssGiant - vec3(0.0, 6.0, 0.0) - point;
  light += vec3(0.5, 0.22, 0.6) * saturate(dot(normal, normalize(toGiant))) * 60.0 / (dot(toGiant, toGiant) + 80.0);

  return albedo * light * open + emission * power * open * 1.7;
}

float abyssWhaleShape(vec3 point, float age) {
  float along = point.x / 17.0;
  point.y += 1.5 * square(max(along + 0.2, 0.0)) * sin(1.1 * age - 1.4 * along);
  float nose = smoothstep(-1.0, -0.35, along);
  float tail = smoothstep(1.0, -0.25, along);
  float girth = 3.3 * sqrt(max(nose * (2.0 - nose), 0.0)) * tail + 0.32;
  float belly = point.y < 0.0 ? 1.08 : 0.94;
  float body = length(vec3(max(abs(point.x) - 16.6, 0.0), point.y / belly, point.z * 1.06)) - girth;
  body = max(body, -point.x - 16.8);
  vec3 folded = vec3(point.xy, abs(point.z));
  vec3 fin = folded - vec3(-6.0, -1.4, 2.4);
  fin.xy = fin.xy * rotation2(0.35);
  fin.yz = fin.yz * rotation2(-0.75 + 0.2 * sin(1.1 * age));
  fin.x -= 0.09 * fin.z * fin.z;
  float flipper = (length(fin * vec3(0.8, 3.4, 0.24) - vec3(0.0, 0.0, 0.7)) - 1.0) * 0.3;
  vec3 fluke = folded - vec3(16.4, 0.0, 0.0);
  fluke.x -= 0.32 * fluke.z - 0.06 * fluke.z * fluke.z;
  float flukes = (length(fluke * vec3(0.75, 3.2, 0.26)) - 1.0) * 0.3;
  vec3 crest = point - vec3(6.4, 1.9, 0.0);
  float dorsal = (length((crest - vec3(0.4 * crest.y, 0.0, 0.0)) * vec3(0.9, 1.0, 5.0)) - 1.0) * 0.2;

  return smoothMin(smoothMin(body * 0.8, flipper, 0.7), min(flukes, dorsal), 0.5);
}

AbyssHit abyssWhaleHit(Ray ray, float limit, float age) {
  AbyssHit hit = AbyssHit(limit, vec3(0.0));

  if (age < 4.6) {
    return hit;
  }

  vec3 tail = normalize(vec3(-0.92, -0.3, 0.25));
  vec3 flank = normalize(cross(tail, vec3(0.1, 1.0, 0.0)));
  mat3 frame = mat3(tail, cross(flank, tail), flank);
  vec2 span = sphereSpan(ray, abyssWhale, 19.0);
  vec3 start = (ray.origin - abyssWhale) * frame;
  vec3 heading = ray.direction * frame;
  float reach = max(span.x, 0.0);
  float stop = min(span.y, limit);
  float gap = FAR;

  for (int index = 0; index < 34 && reach < stop; index += 1) {
    gap = abyssWhaleShape(start + heading * reach, age);

    if (gap < 0.02 + footprint(reach)) {
      break;
    }

    reach += gap;
  }

  if (reach >= stop || gap > 0.3) {
    return hit;
  }

  vec3 point = start + heading * reach;
  vec3 normal = vec3(0.0);

  for (int corner = 0; corner < 4; corner += 1) {
    normal += MARBLE_CORNERS[corner] * abyssWhaleShape(point + MARBLE_CORNERS[corner] * 0.12, age);
  }

  normal = normalize(normal);
  float pleats = sin(9.0 * atan(point.z, -point.y) * 2.0);
  float front = smoothstep(2.0, -2.0, point.x) * smoothstep(0.4, -0.6, normal.y);
  float stains = noise(point * 0.8) * 0.6 + noise(point * 3.1) * 0.4;
  vec3 skin = mix(vec3(0.04, 0.05, 0.08), vec3(0.45, 0.5, 0.5), smoothstep(0.2, -0.7, normal.y + 0.5 * stains - 0.25));
  skin *= 1.0 - 0.55 * front * smoothstep(-0.2, 0.7, pleats);
  float under = saturate(0.25 - 0.75 * normal.y);
  vec3 light = vec3(0.1, 0.95, 1.1) * under * (0.4 + 0.6 * smoothstep(5.0, 6.5, age));
  light += vec3(0.02, 0.12, 0.25) * saturate(normal.y);
  float rim = pow(1.0 - saturate(-dot(normal, heading)), 4.0);
  hit.reach = reach;
  hit.color = skin * light + vec3(0.02, 0.16, 0.3) * rim * (0.35 + 0.65 * saturate(normal.y + 0.3));

  return hit;
}

AbyssHit abyssShoalHit(Ray ray, float limit, float age) {
  AbyssHit hit = AbyssHit(limit, vec3(0.0));
  vec3 squash = vec3(1.0, 2.0, 1.15);
  vec3 start = ray.origin - abyssShoal;
  vec3 wideStart = start * squash;
  vec3 wideHeading = ray.direction * squash;
  float square2 = dot(wideHeading, wideHeading);
  float middle = -dot(wideStart, wideHeading) / square2;
  float inside = middle * middle - (dot(wideStart, wideStart) - 100.0) / square2;

  if (inside < 0.0) {
    return hit;
  }

  float reach = max(middle - sqrt(inside), 0.0);
  float stop = min(middle + sqrt(inside), limit);

  if (reach >= stop) {
    return hit;
  }

  vec3 inverse = 1.0 / (abs(ray.direction) + 1e-5);
  vec3 way = sign(ray.direction);
  vec3 cell = floor((start + ray.direction * reach) / ABYSS_SHOAL_CELL);
  vec3 border = ((cell + 0.5 + 0.5 * way) * ABYSS_SHOAL_CELL - start) * way * inverse;

  for (int index = 0; index < 26 && reach < stop; index += 1) {
    vec3 seed = hash3(cell + 40.0);
    vec3 place = (cell + 0.5 + (seed - 0.5) * 0.4) * ABYSS_SHOAL_CELL;
    vec3 miss = cross(place - start, ray.direction);

    if (dot(miss, miss) > 0.09) {
      reach = min(border.x, min(border.y, border.z));
      vec3 skip = step(border, vec3(reach));
      cell += skip * way;
      border += skip * inverse * ABYSS_SHOAL_CELL;
      continue;
    }

    vec3 toMarble = place + abyssShoal - abyssCenter;
    float room = length(toMarble);
    float bulk = length(place * squash) + 1.3 * sin(place.x * 0.7) * sin(0.6 * place.z + place.y) + 1.3;
    float size = smoothstep(10.0, 8.6, bulk) * smoothstep(abyssOpening, abyssOpening + 0.8, room) * step(0.15, seed.z);
    size *= smoothstep(2.5, 6.0, dot(place - start, ray.direction));

    if (size > 0.05) {
      float sway = 0.32 * place.x + 0.5 * place.y - 0.24 * place.z;
      vec3 swirl = vec3(-place.z, 0.0, place.x) / (length(place.xz) + 1.0);
      vec3 head = normalize(
        swirl + vec3(0.25 * sin(sway + 1.3 * age), 0.32 * sin(sway - 1.1 * age), 0.2) + toMarble / (room * room + 1.0) * 1.6
      );
      float roll = 0.9 * sin(0.8 * sway - 2.6 * age + 0.6 * seed.x);
      vec3 flank = normalize(cross(head, vec3(0.0, 1.0, 0.0)));
      vec3 crest = cross(flank, head);
      flank = flank * cos(roll) + crest * sin(roll);
      crest = cross(flank, head);
      mat3 frame = mat3(head, crest, flank);
      vec3 offset = (start - place) * frame;
      vec3 heading = ray.direction * frame;

      for (int part = 0; part < 2; part += 1) {
        vec3 scale = part == 0 ? vec3(4.4, 14.0, 30.0) : vec3(18.0, 11.0, 110.0);
        vec3 shift = part == 0 ? vec3(0.0) : vec3(0.27, 0.0, 0.03 * sin(9.0 * age + 20.0 * seed.x));
        vec3 from = (offset + shift * size) * scale / size;
        vec3 along = heading * scale / size;
        float width = dot(along, along);
        float half2 = dot(from, along);
        float free = half2 * half2 - width * (dot(from, from) - 1.0);
        float travel = (-half2 - sqrt(max(free, 0.0))) / width;

        if (free > 0.0 && travel > 0.0 && travel < hit.reach) {
          vec3 spot = from + along * travel;
          vec3 normal = normalize(frame * (spot * scale));
          vec3 mirror = reflect(ray.direction, normal);
          float back = smoothstep(0.1, 0.7, spot.y);
          float flash = pow(saturate(0.15 + 0.85 * dot(mirror, ABYSS_SUN)), 4.0);
          vec3 silver = abyssWater(mirror) * 1.6 + vec3(0.12, 0.42, 0.75) * (0.07 + 1.9 * flash);
          silver += BALL_LIGHT * (0.2 + pow(saturate(dot(mirror, -toMarble / room)), 4.0) * 5.0) / (room * room + 1.0);
          silver *= vec3(0.6, 0.95, 1.15);
          float eye = smoothstep(0.1, 0.06, length(spot.xy - vec2(0.78, 0.12)));
          hit.color = silver * mix(1.0, 0.12, back) * (part == 0 ? 1.0 - 0.9 * eye : 0.45);
          hit.reach = travel;
        }
      }

      if (hit.reach < limit) {
        return hit;
      }
    }

    reach = min(border.x, min(border.y, border.z));
    vec3 next = step(border, vec3(reach));
    cell += next * way;
    border += next * inverse * ABYSS_SHOAL_CELL;
  }

  return hit;
}

vec4 abyssArms(Ray ray, float limit, float age) {
  vec3 start = ray.origin - abyssGiant;
  vec2 heading = ray.direction.xz;
  float width = max(dot(heading, heading), 1e-4);
  float middle = -dot(start.xz, heading) / width;
  float inside = middle * middle - (dot(start.xz, start.xz) - 8.4) / width;
  vec4 total = vec4(0.0, 0.0, 0.0, 1.0);

  if (inside < 0.0) {
    return total;
  }

  vec2 levels = (vec2(4.2, -28.0) - start.y) / (abs(ray.direction.y) < 1e-4 ? 1e-4 : ray.direction.y);
  float reach = max(max(middle - sqrt(inside), min(levels.x, levels.y)), 0.0);
  float stop = min(min(middle + sqrt(inside), max(levels.x, levels.y)), min(limit, 80.0));
  bool rough = pixelAngle > ABYSS_ROUGH;
  reach += dither * 0.25;

  for (int index = 0; index < (rough ? 6 : 20) && reach < stop && total.a > 0.1; index += 1) {
    vec3 point = start + ray.direction * reach;
    float fall = saturate((4.5 - point.y) / 33.0);
    float wave = 0.15 * point.y + 0.8 * age;
    vec2 turned = (point.xz - vec2(sin(wave), cos(wave)) * 1.2 * fall) * rotation2(0.07 * point.y + 0.3 * sin(0.11 * point.y + 0.5 * age));
    bool aside = abs(turned.x) < abs(turned.y);
    vec2 leaf = aside ? turned.yx : turned;
    float slot = (aside ? 1.0 : 0.0) + (leaf.x < 0.0 ? 2.0 : 0.0);
    leaf.x = abs(leaf.x);
    float edge = (2.3 + 0.4 * sin(0.7 * point.y + slot * 2.0)) * (1.0 - 0.75 * fall) * smoothstep(0.0, 0.1, fall);
    float frill = leaf.x / max(edge, 0.05);
    float ruffle = 0.42 * sin(2.3 * point.y - 1.6 * age + slot * 1.7 + 2.0 * leaf.x) + 0.17 * sin(6.1 * point.y + 3.0 * leaf.x + slot);
    float gap = length(vec2((leaf.y - ruffle * frill * frill) * 0.55, max(leaf.x - edge, 0.0)));
    float blur = 0.05 + 0.6 * footprint(reach);
    float stride = clamp(gap * 0.85, 0.1 + 0.015 * reach, 1.4);

    if (gap < 2.0 * blur) {
      float density = exp(-square(gap / blur)) * min(stride / blur, 2.0) * 0.55;
      float lace = 0.55 + 0.45 * sin(17.0 * point.y + 9.0 * sin(5.0 * leaf.x));
      float glint = square(saturate(1.0 - 5.0 * abs(fract(0.06 * point.y + 0.5 * age + 0.13 * slot) - 0.5)));
      vec3 color =
        mix(vec3(0.6, 0.06, 0.32), vec3(1.0, 0.33, 0.36), smoothstep(0.4, 1.0, frill)) *
        (0.07 + 0.7 * pow(saturate(frill), 4.0)) *
        (0.3 + lace);
      color += vec3(1.0, 0.5, 0.4) * glint * 0.7 * smoothstep(0.5, 1.0, frill);
      color *= 0.9 + 1.6 * square(1.0 - fall);
      vec3 eye = ray.origin + ray.direction * reach - abyssEye;
      total.rgb +=
        total.a *
        density *
        color *
        exp(-ABYSS_MURK * reach - ABYSS_TINT * length(eye)) *
        smoothstep(0.2, 1.5, reach) *
        smoothstep(1.0, 0.75, fall);
      total.a *= 1.0 - 0.3 * min(density, 1.0);
    }

    reach += stride;
  }

  return total;
}

vec2 abyssOrgan(vec3 point, float wide, float high, float age) {
  float ring = length(point.xz);
  float petal = atan(point.z, point.x) / TAU * 4.0;
  float slot = round(petal);
  petal = (petal - slot) * TAU / 4.0;
  vec2 gland = ring * vec2(cos(petal), sin(petal)) - vec2(4.1, 0.0);
  float spin = atan(gland.y, gland.x);
  float away = length(gland * vec2(1.0, 0.88));
  float drop = high * sqrt(max(1.0 - square(ring / wide), 0.0)) - point.y - 0.8 - 0.1 * sin(0.8 * age + 1.7 * slot);
  float loop = 1.62 + 0.13 * sin(5.0 * spin + 1.3 * slot) + 0.06 * sin(11.0 * spin - 0.7 * age);
  vec2 tube = vec2(away - loop, drop * 0.85);
  float crumple = noise(point * 1.6 + slot * 3.0);
  float folds = 1.0 - 2.0 * abs(sin(11.0 * spin + 1.6 * sin(4.0 * tube.y + 3.0 * tube.x) + 6.0 * crumple));
  float bulk =
    (0.43 + 0.075 * folds + 0.3 * (crumple - 0.5) + 0.1 * (noise(point * 5.0) - 0.5)) * (0.25 + 0.75 * smoothstep(0.2, 1.0, abs(spin)));
  float film = exp(-square((drop + 0.25) / 0.13)) * smoothstep(loop, 0.55 * loop, away) * (0.55 + 0.45 * sin(38.0 * spin + 3.0 * away));

  return vec2(length(tube) - bulk, film);
}

vec4 abyssHeart(Ray ray, float limit, float age) {
  vec4 total = vec4(0.0, 0.0, 0.0, 1.0);
  float contract = abyssPulse(age / 2.0 + 0.5);
  float wide = ABYSS_GIANT_RADIUS * 0.95 * (1.0 - 0.17 * contract);
  float high = ABYSS_GIANT_RADIUS * 0.72 * (0.94 + 0.1 * contract);
  vec3 start = ray.origin - abyssGiant;
  vec3 heading = ray.direction;
  start.xz -= ABYSS_LEAN * start.y;
  heading.xz -= ABYSS_LEAN * heading.y;
  vec3 middle = vec3(0.0, 0.8 * high, 0.0);
  float width = dot(heading, heading);
  float along = dot(middle - start, heading) / width;
  float inside = along * along - (dot(start - middle, start - middle) - 46.0) / width;

  if (inside < 0.0) {
    return total;
  }

  vec2 levels = (vec2(high, 0.55 * high) - start.y) / (abs(heading.y) < 1e-4 ? 1e-4 : heading.y);
  float reach = max(max(along - sqrt(inside), min(levels.x, levels.y)), 0.0);
  float stop = min(min(along + sqrt(inside), max(levels.x, levels.y)), limit);
  int budget = pixelAngle > ABYSS_ROUGH ? 16 : 64;
  float least = pixelAngle > ABYSS_ROUGH ? 0.3 : 0.08;
  reach += dither * least;

  for (int index = 0; index < budget && reach < stop && total.a > 0.03; index += 1) {
    vec3 point = start + heading * reach;
    vec2 organ = abyssOrgan(point, wide, high, age);
    float stride = clamp(organ.x * 0.6, least, 0.8);
    stride = organ.y > 0.02 ? min(stride, 2.0 * least) : stride;
    float density = smoothstep(0.1, -0.3, organ.x) * 1.25 + organ.y * 0.22;

    if (density > 0.004) {
      vec3 toMarble = abyssCenter - ray.origin - ray.direction * reach;
      float room = dot(toMarble, toMarble);
      float cover = abyssOrgan(point + toMarble / sqrt(room) * 0.4, wide, high, age).x;
      float lit = smoothstep(-0.45, 0.3, cover);
      float flare = 1.0 / (0.5 + 0.07 * room);
      float skin = smoothstep(-0.2, 0.02, organ.x);
      vec3 color = mix(vec3(0.6, 0.01, 0.34), vec3(1.0, 0.13, 0.24), lit) * (0.3 + 1.7 * lit * flare);
      color += vec3(1.0, 0.42, 0.2) * lit * lit * lit * flare * 0.45;
      color += vec3(1.0, 0.18, 0.55) * skin * (0.5 + 0.6 * contract + 0.5 * flare);
      color +=
        mix(vec3(0.9, 0.04, 0.3), vec3(1.0, 0.36, 0.5), lit * lit) *
        smoothstep(5.0, 18.0, reach) *
        (0.2 + 0.6 * lit + 0.5 * contract) *
        (0.25 + 1.8 * square(noise(point * 3.1)));
      vec3 eye = ray.origin + ray.direction * reach - abyssEye;
      float amount = 1.0 - exp(-density * stride * smoothstep(0.4, 2.2, reach));
      total.rgb += total.a * amount * color * exp(-ABYSS_MURK * reach - ABYSS_TINT * length(eye));
      total.a *= 1.0 - amount;
    }

    reach += stride;
  }

  return total;
}

vec4 abyssJelly(Ray ray, float limit, vec4 place, int number, float age) {
  bool giant = number == 0;
  float seed = hash1(float(number) + 3.7);
  float scale = place.w;
  float period = giant ? 2.0 : 1.0 + 0.5 * floor(3.0 * seed);
  float phase = giant ? age / period + 0.5 : age / period + seed;
  float contract = abyssPulse(phase);
  vec3 tissue = giant ? vec3(0.16, 0.2, 1.0) : mix(ABYSS_COBALT, abyssHue(seed * 3.0 + 0.2), 0.55);
  vec3 organ = giant ? vec3(1.0, 0.25, 0.42) : abyssHue(seed * 11.0 + 0.6);
  vec3 vessel = giant ? vec3(0.2, 0.85, 1.0) : mix(tissue, vec3(0.6, 0.9, 1.0), 0.5);
  vec2 lean = giant ? ABYSS_LEAN : (hash2(float(number) * 7.1) - 0.5) * 0.7;
  vec3 start = (ray.origin - place.xyz) / scale;
  vec3 heading = ray.direction / scale;
  start.xz -= lean * start.y;
  heading.xz -= lean * heading.y;
  vec4 total = vec4(0.0, 0.0, 0.0, 1.0);
  vec2 radii = vec2(1.0 - 0.17 * contract, 0.94 + 0.1 * contract);
  float cut = -0.14 - 0.26 * contract;
  float body = 0.0;
  float within = giant ? smoothstep(1.05, 0.75, length(start)) : 0.0;
  float near = smoothstep(0.014, 0.009, footprint(length(ray.origin - place.xyz)) / scale);
  int skins = pixelAngle > ABYSS_ROUGH || near < 0.01 ? 2 : 4;

  for (int layer = 0; layer < skins; layer += 1) {
    float side = layer == 1 || layer == 2 ? 1.0 : -1.0;
    bool lining = layer == 1 || layer == 3;
    vec3 squash = 1.0 / (lining ? radii.xyx * vec3(0.95, 0.72, 0.95) : radii.xyx);
    vec3 from = start * squash;
    vec3 along = heading * squash;
    float width = dot(along, along);
    float middle = -dot(from, along) / width;
    float free = middle * middle - (dot(from, from) - 1.0) / width;

    if (free < 0.0) {
      continue;
    }

    float travel = middle + side * sqrt(free);
    float level = (cut - start.y) / (abs(heading.y) < 1e-5 ? 1e-5 : heading.y);
    vec2 half2 = heading.y > 0.0 ? vec2(level, FAR) : vec2(-FAR, level);
    float crossing = clamp(travel, max(half2.x, 0.0), max(min(half2.y, limit), 0.0));
    body += (lining ? -side : side) * crossing;

    if (travel < 0.02 || travel > limit) {
      continue;
    }

    vec3 local = start + heading * travel;
    vec3 round3 = from + along * travel;
    float turn = atan(local.z, local.x);
    float arc = acos(clamp(round3.y, -1.0, 1.0)) / (0.5 * PI);
    float lobes = abs(cos(turn * 16.0));
    float margin = 1.0 - asin(clamp(cut / radii.y, -1.0, 1.0)) / (0.5 * PI) + 0.045 * sqrt(lobes) - 0.03;
    float blur = footprint(travel) / scale;
    float cover = smoothstep(margin + blur, margin - blur, arc) * saturate(free * width * 0.5 / (blur + 1e-4));
    cover *= layer > 1 ? near : 1.0;

    if (cover < 0.002) {
      continue;
    }

    vec3 normal = normalize(round3 * squash);
    float facing = abs(dot(normal, ray.direction));
    float rim = pow(1.0 - facing, giant ? 4.0 : 3.0);
    float ring = length(local.xz);
    float crook = turn + 0.05 * sin(7.0 * arc + 3.0 * turn) + 0.02 * sin(23.0 * arc + turn * 5.0);
    float slot = fract(crook / TAU * 16.0) - 0.5;
    float fork = abs(slot) - 0.25 * smoothstep(0.3, 0.52, arc);
    fork = abs(fork) - 0.125 * smoothstep(0.58, 0.8, arc);
    float line = (giant && lining ? 0.0026 : 0.007) * (1.0 - 0.45 * arc) + 0.7 * blur;
    float canal = exp(-square(fork * TAU / 16.0 * ring / line)) * smoothstep(0.16, 0.24, arc) * (giant && lining ? 0.004 : 0.007) / line;
    canal += exp(-square((arc - margin + 0.09) / (0.008 + blur))) * 0.008 / (0.008 + blur);
    float fiber = 0.5 + 0.5 * cos(turn * 288.0 + 2.0 * sin(arc * 30.0));
    fiber = mix(0.5, fiber, smoothstep(0.03, 0.01, blur / max(ring, 0.05))) * smoothstep(0.1, 0.5, arc);
    float hoop = mix(0.5, 0.5 + 0.5 * cos(arc * 190.0 + sin(turn * 16.0) * 1.5), smoothstep(0.012, 0.004, blur));
    float mottle = noise(local * 9.0 + float(number));
    float surge = exp(-square((arc - 1.35 * fract(phase - 0.05)) / 0.1));
    float lantern = 1.0 / (0.3 + 3.0 * dot(local - vec3(0.0, 0.3, 0.0), local - vec3(0.0, 0.3, 0.0)));
    vec3 color = mix(tissue, organ, 0.35 * smoothstep(0.9, 0.2, arc)) * (0.035 + 0.5 * rim) * (0.55 + 0.9 * mottle) * (0.5 + lantern);
    color += tissue * 0.12 * (lining ? fiber * hoop + 0.6 * fiber : 0.35 * hoop) * (0.4 + 0.6 * contract + 1.2 * surge);

    if (!lining) {
      float grain = mix(0.5, noise(local * 130.0), giant ? smoothstep(1.5, 5.0, travel) : 1.0);
      float wart = square(smoothstep(0.55, 1.0, grain)) * smoothstep(0.008, 0.003, blur) * smoothstep(0.5, 3.0, travel);
      float stripe = abs(fract(crook / TAU * 16.0 + 0.5) - 0.5);
      float chevron = smoothstep(0.05, 0.02, abs(stripe - 0.2 * smoothstep(0.32, 0.95, arc) * (1.0 - 0.3 * mottle)) - 0.02);
      chevron *= smoothstep(0.32, 0.45, arc) * smoothstep(margin - 0.05, margin - 0.25, arc) * (1.0 - 0.65 * within);
      color += mix(organ, vessel, 0.15) * chevron * 0.3 * (0.5 + 0.9 * mottle) * (0.6 + 0.8 * surge);
      color += mix(vessel, vec3(1.0), 0.4) * wart * (0.1 + 0.5 * surge + 0.4 * chevron);
      color *= 0.8 + 0.4 * grain;
      vec3 crease = vec3(mottle + 0.2 * sin(turn * 96.0), grain, fract(3.0 * mottle)) - 0.5;
      float sheen = saturate(dot(reflect(ray.direction, normalize(normal + 0.22 * crease)), ABYSS_SUN));
      color += vec3(0.25, 0.6, 1.0) * (0.5 * pow(sheen, 24.0) + 0.05 * pow(sheen, 3.0)) * (side < 0.0 ? 1.0 : 0.2);

      if (giant && age > 4.7 && age < 6.5) {
        vec3 touch = place.xyz + (local + vec3(lean * local.y, 0.0).xzy) * scale - vec3(0.4, 16.4, -58.6);
        float ripple = length(touch) - 14.0 * (age - 4.72);
        float rings = pow(0.5 + 0.5 * cos(4.5 * ripple), 5.0) * exp(min(ripple, 0.0) * 0.45) * smoothstep(0.6, -0.4, ripple);
        rings *= smoothstep(0.8, 5.0, travel);
        color += vec3(0.25, 0.8, 1.0) * rings * 1.1 * (0.5 + grain) * smoothstep(4.72, 4.85, age) * exp(-2.2 * (age - 4.72));
      }
    } else if (giant) {
      vec3 toMarble = place.xyz + (local + vec3(lean * local.y, 0.0).xzy) * scale - abyssCenter;
      float pool = 1.0 / (1.0 + 0.045 * dot(toMarble, toMarble));
      vec3 web = vec3(local.xz / max(ring, 0.02) * 7.0, arc * 6.0);
      web.xy += 0.6 * noise(web * 1.7);
      float strand = min(abs(noise(web) - 0.5), 0.8 * abs(noise(web * 2.1 + 5.0) - 0.5) + 0.01);
      float fine = 0.014 + 5.0 * blur;
      float veins = exp(-square(strand / fine)) * 0.014 / fine * smoothstep(0.12, 0.35, arc);
      float halo = exp(-abs(fork) * TAU / 16.0 * ring / 0.022) * smoothstep(0.16, 0.3, arc);
      color *= mix(1.0, 0.4 + 2.2 * pool, within);
      color += vessel * (halo * 0.16 + veins * 0.5) * (0.25 + 1.6 * pool + 1.2 * surge);
      color += mix(tissue, vec3(0.9, 0.5, 0.7), 0.4) * pool * pool * (0.1 + 0.25 * mottle);
    } else if (local.y > 0.0 && ring < 0.5) {
      float petal = turn / TAU * 4.0;
      petal = (petal - round(petal)) * TAU / 4.0;
      vec2 gland = ring * vec2(cos(petal), sin(petal)) - vec2(0.27, 0.0);
      float spin = atan(gland.y, gland.x);
      float bow = abs(length(gland * vec2(1.0, 0.8)) - 0.115 - 0.012 * sin(9.0 * spin)) - 0.014;
      bow = max(bow, 0.05 - length(gland - vec2(0.14, 0.0)) * 0.5);
      float folds = 0.45 + 0.55 * cos(260.0 * bow + 5.0 * mottle) * cos(40.0 * spin + 60.0 * bow);
      folds = mix(0.55, folds, smoothstep(0.006, 0.002, blur));
      float gonad = exp(-square(max(bow, 0.0) / (0.016 + blur)));
      color += organ * (1.15 * gonad * (0.15 + 0.5 * mottle + 0.9 * folds) + 0.2 * exp(-square(ring / 0.33)) * smoothstep(0.5, 0.4, ring));
    }

    color += vessel * canal * (lining ? 0.75 : 0.2) * (0.35 + 2.2 * surge);

    if (arc > margin - 0.25) {
      float pearls = fract(turn / TAU * 192.0) - 0.5;
      float spark = length(vec2(pearls * TAU / 192.0 * ring, (arc - margin + 0.02 * lobes + 0.01) * 1.2));
      float bead = exp(-square(spark / (0.006 + 0.8 * blur))) * square(0.006 / (0.006 + 0.8 * blur));
      color += mix(vec3(1.0, 0.75, 0.5), vessel, step(0.5, fract(turn / TAU * 48.0))) * bead * 5.0;
      color += vessel * exp(-(margin - arc) / 0.035) * 0.5 * (0.6 + 0.8 * surge);
    }

    vec3 eye = ray.origin + ray.direction * travel - abyssEye;
    float veil = giant ? smoothstep(0.05, 4.5, travel) : smoothstep(0.02, 0.6, travel);
    total.rgb += total.a * color * cover * exp(-ABYSS_MURK * travel - ABYSS_TINT * length(eye)) * (giant ? mix(0.3, 1.0, veil) : 1.0);
    total.a *= 1.0 - cover * (0.07 + 0.35 * rim) * veil;
  }

  float reach = clamp(-dot(start, heading) / dot(heading, heading), 0.0, limit);
  vec3 fade = exp(-ABYSS_MURK * reach - ABYSS_TINT * length(ray.origin + ray.direction * reach - abyssEye));
  total.rgb += tissue * 0.032 * near * max(body, 0.0) / scale * fade * (1.0 - 0.6 * within);
  vec3 offset = ray.origin - place.xyz;
  vec3 middle3 = offset + vec3(0.0, 0.7 * scale, 0.0);
  middle3 -= dot(middle3, ray.direction) * ray.direction;
  fade *= smoothstep(4.8, 1.6, dot(middle3, middle3) / (scale * scale));
  total.rgb +=
    organ *
    abyssGlow(offset - vec3(0.0, 0.32 * scale, 0.0), ray.direction, limit, 0.2 * scale) *
    (0.35 + 0.5 * contract) *
    fade *
    (1.0 - 0.75 * within);
  total.rgb += tissue * abyssGlow(offset, ray.direction, limit, 0.9 * scale) * 0.09 * fade * (1.0 - 0.7 * within);

  int threads = pixelAngle > ABYSS_ROUGH ? 0 : giant ? 6 : 4;

  for (int layer = 0; layer < threads; layer += 1) {
    float side = mod(float(layer), 2.0) * 2.0 - 1.0;
    float shell = floor(float(layer) * 0.5);
    float count = 36.0 - 10.0 * shell;
    float top = radii.x * (0.97 - 0.17 * shell);
    vec2 bend = vec2(0.0);
    vec3 local = start;
    float travel = -1.0;

    for (int pass = 0; pass < 2; pass += 1) {
      vec2 from = start.xz - bend;
      float taper = top + 0.1 * (start.y - cut);
      float width = dot(heading.xz, heading.xz) - 0.01 * heading.y * heading.y;
      width = abs(width) < 1e-7 ? 1e-7 : width;
      float middle = -(dot(from, heading.xz) - 0.1 * taper * heading.y) / width;
      float free = middle * middle - (dot(from, from) - taper * taper) / width;
      travel = -1.0;

      if (free < 0.0) {
        break;
      }

      travel = middle + side * sqrt(free);
      local = start + heading * travel;
      float drop = clamp(cut - local.y, 0.0, 2.6);
      bend = vec2(sin(1.9 * local.y + 1.2 * age / period + seed * 9.0), cos(1.5 * local.y + 1.5 * age / period + seed * 5.0)) * 0.1 * drop;
    }

    float drop = (cut - local.y) / (2.3 - 0.3 * shell);

    if (travel < 0.05 || travel > limit || drop < 0.0 || drop > 1.0) {
      continue;
    }

    local.xz -= bend;
    float turn = atan(local.z, local.x) / TAU * count;
    float sway = 0.32 * sin(6.0 * drop - 2.0 * age / period + 2.3 * shell) * smoothstep(0.0, 0.3, drop);
    float slot = round(turn + sway);
    float own = hash1(slot + 17.0 * shell + float(number));
    float wander = 0.3 * sin(11.0 * drop - 2.7 * age / period + 6.0 * own) * smoothstep(0.0, 0.2, drop);
    float away = abs(turn + sway - slot + wander) * TAU / count * length(local.xz);
    float blur = footprint(travel) / scale;
    float thin = (giant ? 0.0055 : 0.01) * (1.0 - 0.6 * drop);
    float width = thin + 0.8 * blur;
    float thread = exp(-square(away / width)) * thin / width * smoothstep(1.0, 0.75, drop + 0.35 * own);
    float shine = 0.35 + 1.6 * exp(-square((fract(1.3 * drop - phase + 0.25 * own) - 0.5) / 0.1));
    shine *= 0.6 + 0.5 * cos(giant ? 330.0 * drop : 90.0 * drop);
    vec3 color = mix(vessel, organ, saturate(own * 1.4 - 0.3)) * shine;
    vec3 eye = ray.origin + ray.direction * travel - abyssEye;
    total.rgb +=
      total.a * color * thread * exp(-ABYSS_MURK * travel - ABYSS_TINT * length(eye)) * smoothstep(0.1, 1.2, travel) * (giant ? 1.0 : 0.6);
  }

  if (!giant) {
    vec2 flat2 = heading.xz;
    float travel = -dot(start.xz, flat2) / max(dot(flat2, flat2), 1e-7);
    vec3 local = start + heading * travel;
    float drop = (0.3 - local.y) / 1.9;

    if (travel > 0.0 && travel < limit && drop > 0.0 && drop < 1.0) {
      float frill = 0.75 + 0.35 * sin(26.0 * drop - 3.0 * age + 5.0 * seed) * sin(9.0 * drop + seed * 20.0);
      float width = 0.2 * (1.0 - 0.75 * drop) * frill;
      float away = length(local.xz - 0.08 * drop * vec2(sin(5.0 * drop - 2.0 * age), cos(4.0 * drop - 1.7 * age)));
      float lace = 0.6 + 0.4 * sin(70.0 * drop + 12.0 * away / width);
      total.rgb += organ * smoothstep(1.0, 0.3, away / width) * lace * 0.55 * smoothstep(1.0, 0.5, drop) * fade;
    }
  }

  return total;
}

vec3 abyssDrift(Ray ray, float limit, float age) {
  vec3 total = vec3(0.0);
  vec3 lengths = abs(ray.direction);
  int axis = lengths.y > max(lengths.x, lengths.z) ? 1 : lengths.x > lengths.z ? 0 : 2;
  vec3 ranks = vec3(max(lengths.x, lengths.y), max(lengths.y, lengths.z), max(lengths.z, lengths.x));
  float most = max(ranks.x, ranks.z);
  float seam = smoothstep(0.0, 0.14, most - min(ranks.x, min(ranks.y, ranks.z)));
  vec3 origin = axis == 0 ? ray.origin.yzx : axis == 1 ? ray.origin.xzy : ray.origin;
  vec3 heading = axis == 0 ? ray.direction.yzx : axis == 1 ? ray.direction.xzy : ray.direction;
  float way = heading.z < 0.0 ? -1.0 : 1.0;
  float burst = smoothstep(-0.5, -0.1, age) * (1.0 - smoothstep(0.35, 1.25, age));
  bool rushing = burst > 0.01;
  int layers = pixelAngle > ABYSS_ROUGH ? 0 : rushing ? 10 : 6;

  for (int index = 0; index < layers; index += 1) {
    bool bubbles = index >= 4;
    float space = bubbles ? rushing ? 0.55 : 2.1 : 1.8;
    float grid = bubbles ? rushing ? 0.42 : 1.3 : 0.55;
    float order = float(bubbles ? index - 4 : index) + 0.8;
    float plane = (round(origin.z / space) + way * order) * space;
    float travel = (plane - origin.z) / heading.z;

    if (travel > limit || travel < 0.15) {
      continue;
    }

    vec3 place = ray.origin + ray.direction * travel;
    vec3 point = place;
    point.y -= (bubbles ? 1.7 + 0.5 * fract(plane * 0.37) : -0.12) * age;
    point.x += 0.14 * sin(0.8 * age + plane + 0.7 * point.y);
    vec2 spot = (axis == 0 ? point.yz : axis == 1 ? point.xz : point.xy) / grid;
    vec2 cell = floor(spot);
    vec3 seed = hash3(vec3(cell, plane * 7.3 + (bubbles ? 31.0 : 0.0)));
    float blur = footprint(travel);
    float size = bubbles ? 0.012 + (rushing ? 0.08 : 0.05) * seed.z * seed.z * seed.z : 0.004 + 0.008 * seed.z * seed.z;
    float width = bubbles ? size + blur : max(size, 0.8 * blur);
    vec2 offset = (spot - cell - 0.28 - 0.44 * seed.xy) * grid;
    float away = length(offset);
    bool present = bubbles ? seed.y > (rushing ? 1.0 - 0.95 * burst : 0.6) : seed.z > 0.3;

    if (!present || away > (bubbles ? width : 2.5 * width)) {
      continue;
    }

    if (bubbles) {
      vec2 shine = offset / size - vec2(-0.3, 0.45);
      away = length(offset * vec2(1.0, 1.06 + 0.06 * sin(7.0 * age + 9.0 * seed.x))) / size;
      float glass = 0.05 + 0.95 * pow(min(away, 1.0), 5.0) + 1.6 * exp(-dot(shine, shine) * 40.0);
      glass *= smoothstep(1.0 + blur / size, 1.0 - blur / size, away) * (rushing ? 0.9 : 0.6);
      total += vec3(0.5, 0.8, 1.0) * glass * seam * smoothstep(0.5, 1.7, travel) * exp(-0.07 * travel);
    } else {
      vec3 toMarble = place - abyssCenter;
      vec3 light = vec3(0.05, 0.16, 0.3) + BALL_LIGHT * 1.6 / (dot(toMarble, toMarble) + 0.6);
      total += light * exp(-square(away / width)) * square(size / width) * smoothstep(0.3, 1.4, travel) * 1.6;
    }
  }

  float foam = burst * (1.0 - smoothstep(0.1, 0.8, age));

  if (foam > 0.0) {
    float cloud = 0.4 + noise(vec3(ray.direction.xy * 9.0, 3.0 * age));
    total += vec3(0.35, 0.65, 0.9) * foam * 0.22 * (1.0 - exp(-0.35 * min(limit, 12.0))) * cloud;
  }

  return total;
}

Door abyssDoor() {
  return Door(vec3(0.0, 9.0, -88.0), mat3(1.0));
}

Camera abyssCamera(float age) {
  vec4 places[PATH_KEYS] = vec4[](
  vec4(DOOR_CENTER, 0.0), vec4(-0.6, -3.4, -9.8, 1.0), vec4(-1.8, -15.4, -23.5, 2.0), vec4(0.4, -16.4, -38.5, 2.9),
  vec4(1.2, 4.2, -53.8, 4.0), vec4(0.3, 17.4, -57.4, 5.0), vec4(0.1, 26.3, -58.6, 5.8), vec4(0.0, 9.0, -88.0, 8.0)
  );
  vec4 targets[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, -12.0, 0.0), vec4(0.0, -8.0, -20.0, 1.0), vec4(-0.8, -17.0, -35.0, 2.0), vec4(0.8, -10.7, -50.0, 2.9),
  vec4(1.2, 14.6, -60.6, 4.0), vec4(0.0, 21.8, -65.4, 5.0), vec4(0.3, 16.6, -71.6, 5.8), vec4(0.0, 9.0, -100.0, 8.0)
  );
  vec3 speed = vec3(0.0, 0.0, -DOOR_SPEED);
  float roll = 0.16 * window(age, 1.3, 2.0, 0.8) - 0.2 * window(age, 3.0, 3.6, 0.8);

  return lookAt(pathAt(places, speed, speed, age), pathAt(targets, speed, speed, age), normalize(vec3(roll, 1.0, 0.0)), FOCAL);
}

Marble abyssBall(float age) {
  vec4 places[PATH_KEYS] = vec4[](
  vec4(BALL_START, 0.0), vec4(0.2, -5.0, -13.4, 1.0), vec4(-0.9, -15.9, -27.1, 2.0), vec4(0.6, -14.8, -42.0, 2.9),
  vec4(1.5, 7.9, -56.0, 4.0), vec4(0.0, 19.9, -60.7, 5.0), vec4(0.2, 23.6, -61.6, 5.8), vec4(0.0, 8.65, -91.2, 8.0)
  );
  vec3 speed = vec3(0.0, 0.0, -DOOR_SPEED);
  vec3 center = pathAt(places, speed, speed, age);
  float swell = smoothstep(0.5, 0.95, age);
  float bloom = smoothstep(1.7, 2.3, age) * (1.0 - smoothstep(3.85, 4.3, age));
  float swarm = age < 3.0 ? window(age, 0.7, 1.4, 0.2) : smoothstep(3.85, 4.6, age) * (1.0 - smoothstep(6.3, 7.1, age));
  float bounce = 0.12 * sin(14.0 * (age - 0.95)) * exp(-3.0 * max(age - 0.95, 0.0)) * step(0.95, age);
  float whole = smoothstep(6.3, 7.1, age);
  float radius = mix(BALL_RADIUS, 0.68 + 0.68 * bounce, swell);
  radius = mix(radius, 0.21, smoothstep(3.85, 4.4, age));
  radius = mix(radius, BALL_RADIUS * (1.0 + 0.1 * sin(12.0 * (age - 6.9)) * window(age, 6.9, 7.0, 0.3)), whole);
  vec3 heading = normalize(pathAt(places, speed, speed, age + 0.1) - center);
  vec3 axis = normalize(vec3(0.12 * sin(2.0 * age), 1.0, 0.0) + 0.75 * heading);
  vec3 eye = abyssCamera(age).origin;
  axis = normalize(mix(axis, normalize(center - eye), 0.8 * smoothstep(4.5, 5.3, age)));
  vec3 right = normalize(vec3(1.0, 0.0, 0.0) - axis * axis.x);
  stateA = vec4(center, radius);
  stateC = vec4(right, swell * (1.0 - smoothstep(1.7, 2.1, age)));
  stateD = vec4(axis, abyssPulse(age + 0.02));
  stateE = vec4(cross(right, axis), swarm);
  stateB = vec4(eye, bloom);

  abyssEye.z = min(abyssEye.z, 0.0);
  float glide = abyssPulse(age / 2.0 + 0.45);
  stateF = vec4(1.0, 4.95 + 0.35 * age - 0.9 * glide, -62.0, 0.0);
  stateG =
    age < 4.4
      ? vec4(-1.0 + 0.6 * age, -11.5 - 1.1 * age, -25.5 + 0.4 * age, 0.6 + 2.6 * smoothstep(0.8, 1.6, age))
      : vec4(18.0 - 2.0 * (age - 5.0), 13.0, -94.0, 0.0);
  stateH = vec4(-25.0 + 6.5 * (age - 5.0), 1.0 + 2.5 * (age - 5.0) + 1.6 * square(age - 5.0), -134.0 - 1.4 * (age - 5.0), 0.0);

  float reach = max(BALL_RADIUS, radius * 1.12);
  reach = mix(reach, 0.78 + 0.47 * smoothstep(0.3, 1.0, bloom), smoothstep(0.0, 0.25, bloom));
  reach = max(reach, step(0.001, swarm) * (0.45 + (age < 3.0 ? 0.85 : 0.75) * swarm));

  return Marble(center, age < 0.5 || age > 7.35 ? BALL_RADIUS : reach, mix(1.45, 1.16, max(stateC.w, bloom)));
}

Part abyssJoin(Part first, Part second, float radius) {
  float spread = 0.02 + 0.6 * max(min(first.gap, second.gap), 0.0);
  float blend = smoothstep(-spread, spread, first.gap - second.gap);

  return Part(
    smoothMin(first.gap, second.gap, radius),
    mix(first.depth, second.depth, blend),
    0.0,
    mix(first.tint, second.tint, blend),
    mix(first.light, second.light, blend)
  );
}

Part abyssShape(vec3 point, float age) {
  if (age < 0.5 || age > 7.35) {
    return wholeMarble(point);
  }

  vec3 local = point * abyssFrame;
  float radius = abyssRadius;

  float whole = length(local);
  Part result = glassPart(whole - radius, radius, BALL_LIGHT * (1.1 + 0.9 * abyssSwarm));

  if (abyssThin > 0.001) {
    float wobble = sin(4.2 * age) * (3.0 * square(local.y / max(whole, 0.01)) - 1.0) + 0.6 * sin(5.1 * age + 4.0 * local.x);
    result.gap = (whole - radius * (1.0 + 0.05 * abyssThin * wobble)) * 0.88;
  }

  if (abyssBell > 0.001) {
    float open = abyssBell;
    float wide = mix(radius, 0.6 * (1.0 - 0.2 * abyssBeat), open);
    float tall = 1.0 - 0.1 * open + 0.24 * open * abyssBeat;
    vec3 dome = local + vec3(0.0, 0.16 * open, 0.0);
    float turn = atan(local.z, local.x) / TAU * 8.0;
    float slot = round(turn);
    float angle = (turn - slot) * TAU / 8.0;
    float reach = length(local.xz);
    float outer = (length(dome / vec3(1.0, tall, 1.0)) - wide) * 0.82;
    float rise = mix(-1.5, -0.66 + 0.06 * abyssBeat, open);
    float hollow = length(dome - vec3(0.0, rise, 0.0)) - wide * 0.98 - 0.03 * cos(turn * TAU) * smoothstep(0.2, 0.5, reach);
    float bell = smoothMax(outer, -hollow, 0.05);
    float arc = saturate(reach / wide);
    vec3 skin = mix(vec3(0.5, 0.55, 1.0), vec3(1.0, 0.3, 0.6), arc * arc) * 1.3;

    if (bell < 0.01) {
      float rib = exp(-square(angle * reach / 0.018)) * smoothstep(0.15, 0.3, reach);
      float surge = exp(-square((arc - 1.2 * fract(age)) / 0.16));
      skin *= 0.8 + 1.5 * surge + 4.0 * rib + 6.0 * smoothstep(0.8, 1.0, arc);
    }

    result = Part(bell, mix(radius, 0.3, open), 0.0, mix(vec3(1.0), vec3(0.8, 0.84, 1.0), open), mix(BALL_LIGHT, skin, open));
    float extent = 0.9 * smoothstep(0.25, 1.0, open) + 0.01;
    float start = -0.3;
    float drop = saturate((start - local.y) / extent);
    vec3 thread = vec3(reach * cos(angle), local.y - clamp(local.y, start - extent, start), reach * sin(angle));
    thread.x -= wide * (0.8 - 0.4 * drop + 0.16 * sin(5.0 * drop - 6.28 * age) * drop);
    thread.z -= 0.085 * sin(7.0 * drop - 5.0 * age + 2.4 * slot) * drop;
    float travelling =
      square(saturate(1.0 - 6.0 * abs(drop - fract(age - 0.1)))) + square(saturate(1.0 - 6.0 * abs(drop - fract(age + 0.4))));
    float girth = 0.024 - 0.012 * drop + 0.022 * travelling * (1.0 - 0.5 * drop);
    vec3 hue = mix(vec3(0.12, 0.75, 1.0), vec3(1.0, 0.25, 0.5), 0.5 + 0.5 * sin(slot * 2.4));
    Part tentacle = Part(
      (length(thread) - girth) * mix(0.75, 0.92, smoothstep(0.05, 0.25, length(thread))),
      0.6 * girth,
      0.0,
      mix(vec3(1.0), hue, 0.6),
      hue * (0.35 + 1.3 * travelling)
    );
    result = abyssJoin(result, tentacle, 0.04);
  }

  if (abyssSwarm > 0.001) {
    float section = TAU / float(ABYSS_PEARLS);
    bool foaming = age < 3.0;
    float turn = (atan(local.z, local.x) - 3.4 * (age - 4.0)) / section;
    float slot = round(turn);
    float beside = turn < slot ? -1.0 : 1.0;
    float nearest = FAR;
    vec4 light = vec4(0.0);

    for (int index = 0; index < 2; index += 1) {
      float place = slot + beside * float(index);
      float order = mod(place, float(ABYSS_PEARLS));
      vec4 times = (foaming ? vec4(0.5, 0.78, 1.0, 1.5) : vec4(3.9, 4.6, 6.1, 6.75)) + 0.04 * order;
      float late = smoothstep(times.x, times.y, age) * (1.0 - smoothstep(times.z, times.w, age));
      float angle = place * section + 3.4 * (age - 4.0) + 0.25 * sin(1.7 * age + 2.0 * order);
      float away = late * ((foaming ? 0.84 : 0.72) + 0.16 * sin(2.6 * age + 1.9 * order));
      float lift = foaming ? 0.42 * sin(2.0 * angle + 0.6) : 0.15 * sin(2.0 * angle) + 0.1 * sin(2.1 * age + order);
      vec3 pearl = vec3(away * cos(angle), late * lift, away * sin(angle));
      float own = (foaming ? 0.09 + 0.16 * fract(order * 0.618) : 0.11 + 0.06 * fract(order * 0.618)) * smoothstep(0.0, 0.35, late);
      float gap = length(local - pearl) - own;
      light += vec4(abyssHue(order * 0.23 + 0.05) + 0.12, 1.0) / (max(gap, 0.0) * gap + 0.0001);
      nearest = min(nearest, gap);
    }

    light.rgb /= light.w;
    Part pearls = Part(nearest * 0.9, 0.12, 0.0, light.rgb, light.rgb * mix(7.0, 2.4, smoothstep(0.0, 0.06, nearest)));

    if (foaming) {
      pearls = Part(nearest * 0.8, 0.3, 0.0, vec3(0.97), BALL_LIGHT * radius / 0.3);
    }

    result = abyssJoin(result, pearls, 0.12);
  }

  return result;
}

vec4 abyssTrace(Ray ray, float limit, float age) {
  bool rough = pixelAngle > ABYSS_ROUGH;
  float stop = min(limit, 170.0);
  AbyssHit hit = AbyssHit(stop, vec3(0.0));

  if (!rough) {
    hit = abyssShoalHit(ray, stop, age);
    AbyssHit whale = abyssWhaleHit(ray, hit.reach, age);

    if (whale.reach < hit.reach) {
      hit = whale;
    }
  }

  float top = (ABYSS_REEF_TOP - ray.origin.y) / (abs(ray.direction.y) < 1e-4 ? 1e-4 : ray.direction.y);
  float reach = ray.origin.y > ABYSS_REEF_TOP ? top : 0.0;
  float end = min(hit.reach, ABYSS_SIGHT);
  end = ray.origin.y > ABYSS_REEF_TOP || top < 0.0 ? end : min(end, top);
  reach = reach < 0.0 ? FAR : reach;
  vec3 reef = vec3(FAR, 0.0, 0.0);
  int budget = rough ? 12 : 34;
  float dim = 1.0;
  float blur = 0.0;

  for (int index = 0; index < budget && reach < end; index += 1) {
    reef = abyssReef(ray.origin + ray.direction * reach, ray.direction, age);
    blur = footprint(reach);

    if (reef.x < 0.004 + blur) {
      break;
    }

    reach += reef.z;
  }

  if (reach < end && reef.x < 0.25 + blur) {
    vec3 point = ray.origin + ray.direction * reach;
    vec3 normal = vec3(0.0);

    for (int corner = 0; corner < 4; corner += 1) {
      normal += MARBLE_CORNERS[corner] * abyssReef(point + MARBLE_CORNERS[corner] * (0.012 + 0.6 * blur), vec3(0.0), age).x;
    }

    hit.reach = reach;
    dim = smoothstep(ABYSS_SIGHT, 0.7 * ABYSS_SIGHT, reach);
    hit.color = abyssReefColor(point, normalize(normal), reef.y, blur, age);
  }

  bool solid = hit.reach < stop;
  reach = min(hit.reach, limit);
  float clear = limit >= FAR && !solid ? 0.0 : exp(-ABYSS_MURK * reach) * dim;
  vec3 water = abyssWater(ray.direction);
  vec3 total = water * (1.0 - clear);

  if (solid) {
    total += hit.color * clear * exp(-ABYSS_TINT * length(ray.origin + ray.direction * reach - abyssEye));
    sceneReach = hit.reach;
  }

  float span = min(reach, 110.0);
  int steps = rough || span < 12.0 ? 4 : 11;
  float shafts = 0.0;

  for (int index = 0; index < steps; index += 1) {
    float share = (float(index) + dither) / float(steps);
    float travel = span * share * share;
    vec3 point = ray.origin + ray.direction * travel;
    shafts += abyssShafts(point, age) * exp(-ABYSS_MURK * travel) * 2.0 * share * span / float(steps);
  }

  total += vec3(0.02, 0.24, 0.6) * shafts * 0.032 * (0.35 + 1.6 * pow(saturate(0.5 + 0.5 * dot(ray.direction, ABYSS_SUN)), 3.0));

  vec3 chamber = (ray.origin - abyssGiant) / ABYSS_GIANT_RADIUS;
  total *= 1.0 - 0.62 * smoothstep(1.0, 0.7, length(chamber)) * smoothstep(-0.35, 0.25, chamber.y);
  float awake = smoothstep(2.0, 6.0, age);
  float slope = abs(ray.direction.y) < 1e-3 ? 1e-3 : ray.direction.y;
  float haze = exp(-(max(ray.origin.y, ABYSS_FLOOR) - ABYSS_FLOOR) / 7.0) * (1.0 - exp(-slope * min(reach, 90.0) / 7.0)) / slope * 7.0;
  total += vec3(0.01, 0.2, 0.26) * awake * min(haze, 40.0) * 0.009;

  float veil = 1.0;

  for (int index = 0; index < ABYSS_JELLY_COUNT; index += 1) {
    vec4 place = ABYSS_JELLIES[index];
    place.xyz += index == 0 ? abyssGiant : vec3(0.3 * sin(0.4 * age + float(index)), 0.12 * age, 0.0);
    vec3 offset = place.xyz - vec3(0.0, 0.7 * place.w, 0.0) - ray.origin;
    float along = dot(offset, ray.direction);
    float away = dot(offset, offset) - along * along;

    if (along < -2.4 * place.w || away > square(2.3 * place.w) || rough && index > 0 && place.w < 1.6) {
      continue;
    }

    vec4 jelly = abyssJelly(ray, reach, place, index, age);
    total = total * jelly.a + jelly.rgb;
    veil *= jelly.a;
  }

  vec4 heart = abyssHeart(ray, reach, age);
  total = total * heart.a + heart.rgb;
  veil *= heart.a;
  vec4 arms = abyssArms(ray, reach, age);
  total = total * arms.a + arms.rgb;
  veil *= arms.a;
  total += abyssDrift(ray, reach, age);
  total +=
    BALL_LIGHT *
    vec3(0.5, 0.8, 1.0) *
    abyssGlow(ray.origin - abyssCenter, ray.direction, reach, 0.8) *
    (0.14 + 0.16 * window(age, 3.9, 6.6, 0.4));
  Door door = abyssDoor();
  total += MARBLE_COLORS[8] * abyssGlow(ray.origin - door.center, ray.direction, reach, 4.0) * 0.2 * smoothstep(3.0, 6.0, age);

  if (abyssThin > 0.01 && limit < FAR && !solid) {
    vec3 skin = ray.origin + ray.direction * limit - abyssCenter;
    float size = length(skin);
    float facing = size < abyssRadius * 1.1 ? saturate(-dot(skin / size, ray.direction)) : 0.35;

    if (size < 1.3) {
      vec3 flow = skin / size;
      float coat = 0.9 - 0.45 * flow.y + 0.7 * noise(flow * 2.2 + vec3(0.0, 0.5 * age, 0.2 * age)) + 0.25 * noise(flow * 6.0 - 0.4 * age);
      vec3 film = 0.5 + 0.5 * cos(TAU * (2.1 * coat * (0.4 + 0.6 * facing) + vec3(0.0, 0.33, 0.67)));
      total += film * film * abyssThin * (0.07 + 0.75 * pow(1.0 - facing, 2.2)) * 0.8;
    }
  }

  return vec4(total, solid || limit >= FAR ? 0.0 : clear * veil);
}
