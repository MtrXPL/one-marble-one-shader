// towards the sun, scaled so that one unit of travel crosses one metre of the nave
const vec3 CATHEDRAL_SUN = vec3(1.0, 1.45, -0.31);
const float CATHEDRAL_BAY = 7.0;
const float CATHEDRAL_WEST = 10.5;
// where the nave opens into the crossing
const float CATHEDRAL_CROSSING = -73.5;
const float CATHEDRAL_END = -95.5;
const vec2 CATHEDRAL_ROSE = vec2(0.0, 17.0);
// place of the four small rosettes between the great one and the corners
const float CATHEDRAL_KNOB = 7.65;
// how steep the light of the rose window falls into the nave
const float CATHEDRAL_ROSE_FALL = 0.5;
const vec3 CATHEDRAL_FLAME = vec3(1.0, 0.5, 0.16);
const vec3 CATHEDRAL_BLUE = vec3(0.04, 0.14, 1.0);
const vec3 CATHEDRAL_RUBY = vec3(1.0, 0.03, 0.06);
const vec3 CATHEDRAL_GOLD = vec3(1.0, 0.52, 0.07);
const int CATHEDRAL_HUE_COUNT = 6;
const vec3 CATHEDRAL_HUES[CATHEDRAL_HUE_COUNT] = vec3[](
  vec3(0.03, 0.62, 0.95), CATHEDRAL_RUBY, vec3(0.45, 0.08, 1.0), CATHEDRAL_BLUE, vec3(0.06, 0.8, 0.28), CATHEDRAL_GOLD
);
const int CATHEDRAL_ROSE_STEPS = 6;
const int CATHEDRAL_MARCH_STEPS = 90;
// rays that come from a mirror or from the glass of the marble
const int CATHEDRAL_ECHO_STEPS = 44;

struct CathedralGlass {
  int type;
  vec2 spot;
  float slot;
  float blur;
  // strength of the light behind the window
  vec3 light;
};

const int CATHEDRAL_PLAIN = 0;
const int CATHEDRAL_LANCET = 1;
const int CATHEDRAL_ROSETTE = 2;
const int CATHEDRAL_SILL = 3;

// sunlight that the marble catches at its place
#define cathedralFlare stateA.xyz
// how far the shards stand open
#define cathedralOpen stateA.w
#define cathedralCenter stateB.xyz
// light inside the core
#define cathedralGlow stateC.xyz
#define cathedralTurn mat2(stateD.xy, stateD.zw)
// orientation of the gem
#define cathedralSpin mat3(stateE.xyz, stateF.xyz, stateG.xyz)

Door cathedralDoor() {
  return Door(vec3(0.0, 17.0, -84.0), mat3(1.0));
}

vec3 cathedralHue(float slot) {
  return CATHEDRAL_HUES[int(mod(slot + 60.0, float(CATHEDRAL_HUE_COUNT)))];
}

float cathedralSunny(float cell) {
  return mod(cell, 2.0) > 0.5
    ? 1.5
    : 0.22;
}

vec3 cathedralSpectrum(float hue) {
  vec3 bands = exp(-square(3.6) * (hue - vec3(0.2, 0.46, 0.76)) * (hue - vec3(0.2, 0.46, 0.76)));

  return bands + vec3(0.35, 0.0, 0.2) * exp(-square((hue - 0.95) / 0.12));
}

float cathedralBloom(float age) {
  float opening = ramp(3.6, 4.25, age);
  float closing = smoothstep(6.45, 7.12, age);
  float back = opening - 1.0;

  return (1.0 + back * back * (2.3 * back + 1.3)) * (1.0 - closing);
}

float cathedralPrism(float age) {
  return smoothstep(1.94, 2.06, age) * (1.0 - smoothstep(3.1, 3.7, age));
}

float cathedralSwell(float age) {
  return 1.0 + 0.9 * window(age, 4.0, 5.4, 0.8);
}

vec3 cathedralWindow(vec3 point) {
  if (point.z < CATHEDRAL_CROSSING) {
    return vec3(19.0, 8.0, 1.4);
  }

  return point.x > 7.6
    ? vec3(14.9, 3.2, 0.6)
    : vec3(7.5, 16.5, 1.0);
}

vec3 cathedralRay(float level, float cell, float side, float fine) {
  float story = level / 1.55 + 0.5 * side;
  float medal = 1.0 - smoothstep(0.26, 0.4, abs(fract(story) - 0.5));
  float accent = hash1(vec2(floor(story), cell + 0.3 * side));
  float open = smoothstep(0.0, 0.35, level) * (1.0 - smoothstep(9.6, 11.8, level));
  vec3 color = mix(cathedralHue(cell), cathedralHue(cell + 2.0 * floor(accent * 3.0)), 0.55 * medal * fine);
  float streak = (0.4 + 0.9 * accent) * (0.6 + 0.75 * medal) * (0.85 + 0.25 * cos(23.0 * level + 9.0 * accent));

  return (color + 0.02) * open * cathedralSunny(cell) * mix(0.8, streak, fine);
}

vec3 cathedralBeam(vec3 point) {
  vec3 source = cathedralWindow(point);
  float travel = source.x - point.x;
  float level = (point.y + CATHEDRAL_SUN.y * travel - source.y) / source.z;
  float along = point.z + CATHEDRAL_SUN.z * travel;

  if (travel < 0.0 || level < 0.0 || level > 12.0 || point.z > CATHEDRAL_CROSSING && along < CATHEDRAL_CROSSING) {
    return vec3(0.0);
  }

  float cell = round(along / CATHEDRAL_BAY);
  float across = (along - cell * CATHEDRAL_BAY) / source.z;
  float open = smoothstep(0.85, 0.7, abs(abs(across) - 0.98));

  if (point.x < -7.5) {
    float inner = -7.5 - point.x;
    float turn = point.z + CATHEDRAL_SUN.z * inner;
    turn = abs(turn - CATHEDRAL_BAY * round(turn / CATHEDRAL_BAY));
    open *= smoothstep(11.0, 9.5, point.y + CATHEDRAL_SUN.y * inner) * smoothstep(2.6, 2.2, turn);
  }

  return cathedralRay(level, cell, step(0.0, across), 1.0) * open;
}

float cathedralArch(vec2 spot, float halfWidth, float spring, float radius) {
  return length(vec2(spot.x + radius - halfWidth, max(spot.y - spring, 0.0))) - radius;
}

float cathedralTracery(vec2 spot) {
  float lancet = cathedralArch(vec2(abs(abs(spot.x) - 0.98), spot.y), 0.78, 8.6, 1.5);
  vec2 leaf = abs(spot - vec2(0.0, 11.0));
  float foil = length(vec2(max(leaf.x, leaf.y) - 0.42, min(leaf.x, leaf.y))) - 0.44;

  return min(max(lancet, 0.2 - spot.y), foil);
}

vec4 cathedralRoseShape(vec2 spot) {
  float reach = length(spot);
  float turn = atan(spot.y, spot.x) / TAU;
  float inner = (fract(turn * 12.0 + 0.5) - 0.5) * TAU / 12.0;
  float outer = (fract(turn * 24.0 + 0.5) - 0.5) * TAU / 24.0;
  float bead = (fract(turn * 24.0) - 0.5) * TAU / 24.0;
  vec2 petal = reach * vec2(cos(inner), abs(sin(inner)));
  vec2 blade = reach * vec2(cos(outer), abs(sin(outer)));
  vec2 knob = reach * vec2(cos(bead), sin(bead));
  float first = max(dot(petal, vec2(-0.2588, 0.9659)) + 0.12, petal.x - 3.8);
  first = max(min(first, length(petal - vec2(3.95, 0.0)) - 0.9), 1.75 - petal.x);
  float second = max(dot(blade, vec2(-0.1305, 0.9914)) + 0.1, blade.x - 6.9);
  second = max(min(second, length(blade - vec2(7.0, 0.0)) - 0.81), 5.12 - blade.x);
  float third = min(length(knob - vec2(8.02, 0.0)) - 0.3, reach - 1.45);
  float gap = min(first, min(second, third));
  float ring = gap == first ? 1.0 : gap == second ? 2.0 : reach > 5.0 ? 3.0 : 0.0;

  return vec4(gap, ring, ring == 1.0 ? petal : ring == 2.0 ? blade : knob);
}

vec3 cathedralMosaic(vec2 spot, vec2 center, float gap, vec3 field, vec3 accent, float seed, float blur) {
  vec2 local = spot - center;
  float medal = length(local) - 0.52;
  vec2 lattice = vec2(spot.x + spot.y, spot.x - spot.y) * 4.3;
  vec2 cell = floor(lattice);
  vec2 border = 0.5 - abs(fract(lattice) - 0.5);
  float lead = min(border.x, border.y) * 0.23;
  float shade = hash1(cell + 7.0 * seed);
  vec3 color = mix(field, accent, step(0.88, shade)) * (0.25 + 1.1 * shade);

  if (gap > -0.15) {
    float bead = (spot.y + 0.31 * spot.x) / 0.21;
    float slot = floor(bead);
    color = mix(CATHEDRAL_GOLD, accent, mod(slot, 2.0)) * (0.4 + 0.9 * hash1(slot + seed));
    lead = min((0.5 - abs(fract(bead) - 0.5)) * 0.21, min(gap + 0.15, abs(gap + 0.07) + 0.004));
  } else if (medal < 0.0) {
    float turn = atan(local.y, local.x) / TAU;
    float sector = turn * (medal > -0.1 ? 16.0 : 7.0) + hash1(seed);
    float pane = hash1(floor(sector) + 3.0 * seed);
    color = medal > -0.1 ? mix(CATHEDRAL_GOLD, vec3(0.9, 0.85, 0.65), pane) : accent * (0.3 + 0.8 * pane);
    lead = min((0.5 - abs(fract(sector) - 0.5)) * (medal > -0.1 ? 0.18 : 0.3), min(-medal, abs(medal + 0.1)));
    vec2 body = vec2(local.x + 0.05 * sin(5.0 * local.y + 9.0 * seed), local.y);
    float robe = max(abs(body.x) - 0.1 + 0.32 * (body.y - 0.08), abs(body.y + 0.14) - 0.24);
    float halo = length(body - vec2(0.0, 0.17)) - 0.1;

    if (robe < 0.02) {
      float part = floor(2.0 * body.x / (0.12 - 0.3 * body.y) + 4.0 * body.y + 1.7 * hash1(seed) + 0.5);
      color = mix(vec3(0.85, 0.8, 0.7), cathedralHue(1.0 + 2.0 * part + seed), 0.75) * (0.5 + 0.7 * hash1(part + seed));
      lead = min(abs(robe - 0.02), abs(fract(4.0 * body.y + 8.0 * body.x + seed) - 0.5) * 0.12);
    }

    if (halo < 0.0) {
      color = halo < -0.05 ? vec3(0.95, 0.66, 0.45) : CATHEDRAL_GOLD * 1.4;
      lead = min(-halo, abs(halo + 0.05) + 0.005);
    }
  }

  float glaze = 0.45 + 1.1 * noise(spot * 5.0 + seed);
  float bar = abs(fract(spot.y / 0.775 + 0.5) - 0.5) * 0.775 + 0.002;
  float line = smoothstep(0.2 * blur, 0.009 + blur, min(lead, bar));

  return color * glaze * mix(0.8, line, smoothstep(0.1, 0.02, blur)) * smoothstep(0.0, 0.01 + blur, -gap);
}

vec3 cathedralStain(CathedralGlass glass) {
  vec2 spot = glass.spot;
  float slot = glass.slot;
  float gap = 0.0;
  vec2 center = vec2(0.0);
  vec3 field = CATHEDRAL_BLUE;
  vec3 accent = CATHEDRAL_RUBY;

  if (glass.type == CATHEDRAL_ROSETTE) {
    vec4 shape = cathedralRoseShape(spot);
    float turn = atan(spot.y, spot.x) / TAU;
    slot = floor(turn * (shape.y == 1.0 ? 12.0 : 24.0) + (shape.y == 3.0 ? 0.0 : 0.5));
    gap = shape.x;
    spot = shape.y == 0.0 ? spot : shape.wz;
    center.y = spot.y < 3.2 ? 2.75 : 4.0;

    if (shape.y == 2.0) {
      field = mod(slot, 2.0) < 0.5 ? CATHEDRAL_RUBY : vec3(0.35, 0.06, 0.95);
      accent = CATHEDRAL_GOLD;
      center.y = spot.y < 6.15 ? 5.75 : 7.05;
    } else if (shape.y != 1.0) {
      field = CATHEDRAL_GOLD;
      center.y = shape.y == 3.0 ? 8.02 : 0.0;
    }

    slot += 5.0 * shape.y;
  } else if (glass.type == CATHEDRAL_SILL) {
    gap = max(cathedralArch(vec2(abs(spot.x), spot.y), 0.8, 4.9, 1.5), 1.4 - spot.y);
    center.y = 1.9 + 1.3 * floor((spot.y - 1.25) / 1.3);
    field = cathedralHue(slot);
    accent = CATHEDRAL_GOLD;
  } else {
    gap = cathedralTracery(spot);
    field = mix(cathedralHue(slot), CATHEDRAL_BLUE, 0.25);

    if (spot.y > 10.05) {
      center.y = 11.0;
      slot += 5.0;
    } else {
      float side = step(0.0, spot.x);
      float story = floor(spot.y / 1.55 + 0.5 * side);
      spot.x = abs(spot.x) - 0.98;
      center.y = (story + 0.5 - 0.5 * side) * 1.55;
      slot = story + 11.0 * side + 3.0 * slot;
    }

    accent = cathedralHue(glass.slot + 1.0 + floor(5.0 * hash1(slot)));
  }

  return gap > 0.0
    ? vec3(0.0)
    : cathedralMosaic(spot, center, gap, field, accent, slot, glass.blur) * glass.light;
}

float cathedralColumn(vec2 offset, float beside, float height, bool aisle) {
  float gap = FAR;

  if (height < 9.4) {
    vec2 pier = abs(offset);
    pier = vec2(max(pier.x, pier.y), min(pier.x, pier.y));
    float flare = 0.3 * smoothstep(7.0, 7.65, height) + 0.24 * smoothstep(0.75, 0.45, height);
    gap = min(length(pier) - 0.6, min(length(pier - vec2(0.66, 0.0)) - 0.17, length(pier - vec2(0.5, 0.5)) - 0.13)) - flare;
    gap = min(max(0.86 * gap, height - 7.95), max(pier.x + 0.4 * pier.y - 1.2, height - 0.4));
  }

  if (aisle || height < 6.6) {
    return gap;
  }

  vec3 figure = vec3(offset.x + 0.88, height - 9.0, beside);
  float axis = length(figure.xz);
  float robe = length(vec2(axis, figure.y - clamp(figure.y, 0.0, 1.35))) - 0.3 + 0.09 * figure.y;
  float head = length(figure - vec3(0.0, 1.72, 0.0)) - 0.17;
  float canopy = max(axis - 0.42 + 0.4 * saturate(figure.y - 2.3), abs(figure.y - 2.75) - 0.45);
  float corbel = max(axis - 0.42 - 0.35 * min(figure.y + 0.3, 0.0), abs(figure.y + 0.65) - 0.4);

  return min(gap, 0.85 * min(min(smoothMin(robe, head, 0.12), canopy), corbel));
}

float cathedralNave(vec3 point) {
  float side = abs(point.x);
  float height = point.y;
  bool aisle = side > 7.5;
  float across = aisle ? abs(side - 11.45) : side;
  vec3 profile = aisle ? vec3(3.45, 7.7, 5.2) : vec3(7.0, 20.5, 15.0);
  float main = cathedralArch(vec2(across, height), profile.x, profile.y, profile.z);
  float west = CATHEDRAL_WEST - point.z;
  float hollow = min(-main - (height > 14.0 && height < 28.0 ? 0.4 : 1.0), west);

  if (!aisle && hollow > 0.4) {
    return hollow;
  }

  float along = point.z - CATHEDRAL_BAY * round(point.z / CATHEDRAL_BAY);
  float fold = abs(along);
  float beside = 3.5 - fold;
  float gap = min(west, length(vec2(beside, main)) - (aisle ? 0.17 : 0.25));

  if (height > profile.y - 2.0) {
    float cross = cathedralArch(vec2(fold, height), 3.5, aisle ? 7.7 : 27.6, aisle ? 5.2 : 6.2);
    float web = max(-main, -cross);
    gap = min(gap, max(web, profile.y - height));
    gap = min(gap, length(vec2((main - cross) * 0.7, web)) - (aisle ? 0.11 : 0.15));
    gap = min(gap, min(length(vec2(across, main)), length(vec2(fold, cross))) - 0.1);
    gap = min(gap, length(vec3(across, height - (aisle ? 12.35 : 33.05), fold)) - 0.42);
  } else {
    gap = min(gap, profile.y - height);
  }

  float into = side - (aisle ? 14.9 : 7.0);
  float wall = -into;

  if (height < 13.0) {
    float depth = abs(side - 7.5);
    float arcade = cathedralArch(vec2(fold, height), 2.5, 7.8, 4.3);
    float arch = min(max(depth - 0.5, 0.36 - arcade), min(max(depth - 0.34, 0.18 - arcade), max(depth - 0.17, -arcade)));
    arch = max(min(arch, length(vec2(arcade - 0.5, depth - 0.5)) - 0.1), 7.7 - height);
    wall = aisle ? min(wall, arch) : arch;
    gap = min(gap, cathedralColumn(vec2(side - 7.5, beside), beside, height, aisle));
  }

  if (into > -0.9) {
    vec2 source = aisle ? vec2(3.2, 0.6) : vec2(16.5, 1.0);
    vec2 spot = vec2(along, height - source.x) / source.y;

    if (spot.y > -0.8) {
      float frame = max(cathedralArch(vec2(abs(spot.x), spot.y), 2.0, 8.9, 3.9), -spot.y) * source.y;
      float carve = min(max(frame - 0.32, into - 0.16), max(frame, into - 0.5));
      wall = max(wall, -carve);
      wall = min(wall, max(-cathedralTracery(spot) * source.y, abs(into - 0.4) - 0.09));
      wall = min(wall, length(vec2(frame - 0.4, into)) - 0.07);
    } else if (!aisle && height > 12.0) {
      float niche = abs(fract(along / 1.2 + 0.5) - 0.5) * 1.2;
      float carve = max(cathedralArch(vec2(niche, height), 0.44, 14.3, 0.66), max(fold - 2.42, 12.75 - height));
      wall = max(wall, -max(carve, into - 0.85));
      wall = min(wall, length(vec2(carve - 0.09, into)) - 0.05);
    }

    wall = min(wall, length(vec2(into, abs(height - (aisle ? 2.0 : 14.25)) - (aisle ? 0.9 : 1.85))) - 0.13);
  }

  return min(gap, wall);
}

float cathedralRoom(vec3 point) {
  float side = abs(point.x);
  float height = point.y;
  float fold = abs(point.z + 84.5);
  float main = cathedralArch(vec2(side, height), 11.0, 20.0, 16.0);
  float cross = cathedralArch(vec2(fold, height), 11.0, 20.0, 16.0);
  float web = max(-main, -cross);
  float gap = max(web, 20.0 - height);
  gap = min(gap, length(vec2(11.0 - fold, main)) - 0.6);
  gap = min(gap, length(vec2(11.0 - side, cross)) - 0.6);

  if (height > 18.0) {
    gap = min(gap, length(vec2((main - cross) * 0.7, web)) - 0.3);
    gap = min(gap, min(length(vec2(side, main)), length(vec2(fold, cross))) - 0.16);
    gap = min(gap, length(vec3(side, height - 35.0, fold)) - 1.3);
  }

  float far = point.z - CATHEDRAL_END;
  float wall = far;

  if (far < 1.2) {
    vec2 spot = point.xy - CATHEDRAL_ROSE;
    float reach = length(spot);
    float lower = max(cathedralArch(vec2(abs(fract(point.x / 2.4) - 0.5) * 2.4, height), 0.8, 4.9, 1.5), 1.4 - height);
    lower = max(lower, side - 8.4);
    float knob = length(abs(spot) - CATHEDRAL_KNOB) - 1.35;
    float carve = min(max(min(reach - 8.95, knob - 0.25), -far - 0.2), max(min(min(reach - 8.5, knob), lower), -far - 0.6));
    wall = max(wall, -carve);
    wall = min(wall, max(-cathedralRoseShape(spot).x, max(abs(far + 0.42) - 0.16, reach - 8.6)));
    wall = min(wall, length(vec2(abs(reach - 9.35) - 0.28, far)) - 0.13);
    wall = min(wall, length(vec2(min(lower - 0.12, abs(knob - 0.4)), far)) - 0.07);
  }

  return min(min(gap, wall), min(19.0 - side, CATHEDRAL_CROSSING - point.z));
}

float cathedralMap(vec3 point) {
  float room = -FAR;

  if (point.z < CATHEDRAL_CROSSING + 6.0) {
    room = cathedralRoom(point);
  }

  if (room > 0.6 || point.z < CATHEDRAL_CROSSING - 1.5) {
    return room;
  }

  return max(cathedralNave(point), room);
}

vec4 cathedralStone(vec3 point, vec3 normal, float blur) {
  vec3 weight = abs(normal);
  vec2 spot = weight.x > max(weight.y, weight.z) ? point.zy : weight.z > weight.y ? point.xy : point.zx;
  vec2 block = spot / vec2(1.45, 0.72);
  float row = floor(block.y);
  block.x += 0.5 * mod(row, 2.0) + 0.23 * hash1(row);
  vec2 cell = floor(block);
  vec2 border = (0.5 - abs(fract(block) - 0.5)) * vec2(1.45, 0.72);
  float joint = smoothstep(0.006, 0.022 + blur, min(border.x, border.y));
  float shade = hash1(cell);
  float wear = fbm(point * 1.7, 2);
  float grain = blur < 0.04 ? mix(noise(point * 19.0), 0.5, smoothstep(0.015, 0.04, blur)) : 0.5;
  vec3 color = mix(vec3(0.3, 0.27, 0.235), vec3(0.42, 0.37, 0.3), shade) * (0.55 + 0.6 * wear) * (0.85 + 0.3 * grain);
  color = mix(color, color * vec3(0.55, 0.6, 0.62), smoothstep(0.55, 0.8, wear));

  return vec4(color * mix(1.0, mix(0.5, 1.0, joint), exp(-blur * 14.0)), wear + 0.35 * grain + 0.5 * joint);
}

vec4 cathedralFloor(vec2 spot, float blur) {
  float lane = abs(spot.x);
  vec2 tile = spot / 1.4;
  bool middle = lane < 2.8;

  if (!middle) {
    tile = vec2(spot.x + spot.y, spot.x - spot.y) / 1.7;
  }

  vec2 hub = spot - vec2(0.0, -84.5);
  float reach = length(hub);

  if (reach < 9.8) {
    float turn = atan(hub.y, hub.x) / TAU;
    float ring = floor(reach / 1.4);
    tile = vec2(turn * 6.0 * (ring + 1.0) + 0.5 * ring, reach / 1.4);
    middle = true;
  }

  vec2 cell = floor(tile);
  vec2 local = fract(tile) - 0.5;
  float edge = 0.5 - max(abs(local.x), abs(local.y));
  float diamond = abs(local.x) + abs(local.y) - (middle ? 0.4 : 0.2);
  float shade = hash1(cell + 3.7);
  float check = mod(cell.x + cell.y, 2.0);
  vec3 dark = vec3(0.035, 0.04, 0.055);
  vec3 light = vec3(0.42, 0.38, 0.32);
  vec3 rust = vec3(0.24, 0.07, 0.045);
  vec3 color = mix(dark, light, check);
  float inlay = smoothstep(blur, -blur, diamond);
  color = mix(color, middle ? mix(rust, dark, check) : mix(light, rust, step(0.6, shade)), inlay);
  float band = smoothstep(0.2 + blur, 0.2, abs(lane - 3.0)) * step(9.8, reach);
  color = mix(color, mix(dark, vec3(0.36, 0.25, 0.1), step(0.5, fract(spot.y * 1.3 + lane))), band);
  float vein = abs(noise(vec3(spot * 1.8, shade * 9.0) + 2.0 * noise(spot * 3.0)) - 0.5);
  color *= 0.65 + 0.5 * shade + 0.25 * smoothstep(0.06, 0.0, vein);
  float line = smoothstep(0.004, 0.012 + blur, min(edge, abs(diamond) + 0.006));

  return vec4(color * mix(0.4, 1.0, line), line * (0.75 + 0.25 * noise(spot * 2.3)));
}

vec3 cathedralFanAxis(int fan, float age) {
  return age > 3.8
    ? vec3(0.0, 0.0, 1.0)
    : normalize(fan == 0 ? vec3(0.62, 0.3, 0.72) : vec3(0.4, -0.5, 0.76));
}

vec3 cathedralFan(vec3 offset, int fan, float age) {
  vec3 normal = cathedralFanAxis(fan, age);
  vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), normal));
  float reach = length(offset);
  float turn = atan(dot(offset, cross(normal, right)), dot(offset, right));

  if (age > 6.95) {
    float front = 15.0 * (age - 6.95);
    float wave = exp(-square((reach - front) / (0.05 + 0.022 * front))) * exp(-0.24 * front) * (1.0 - smoothstep(7.4, 7.8, age));
    float slot = turn / TAU * 12.0;

    return mix(cathedralHue(round(slot)), CATHEDRAL_GOLD, 0.25) * wave * (0.6 + 0.9 * square(cos(PI * slot)));
  }

  if (age > 3.8) {
    float front = 24.0 * (age - 3.95);
    float bloom = smoothstep(3.95, 4.1, age) * (1.0 - smoothstep(6.0, 6.9, age)) * (0.16 + 1.5 * exp(-2.6 * (age - 3.95)));
    float slot = (turn - 0.45 * (age - 4.0)) / TAU * 12.0;
    float cell = round(slot);
    float ray = exp(-square((slot - cell) * (1.0 + reach) / (0.4 + 0.02 * reach)));

    return cathedralHue(cell) *
    ray *
    bloom *
    smoothstep(0.9, 1.6, reach) *
    smoothstep(front + 1.0, front, reach) *
    0.8 /
    (1.0 + 0.2 * reach);
  }

  float base = fan == 0 ? 2.65 - 0.75 * (age - 2.0) : -0.25 + 0.6 * (age - 2.0);
  float hue = (mod(turn - base + PI, TAU) - PI) / 0.95 + 0.5;

  if (hue < 0.0 || hue > 1.15) {
    return vec3(0.0);
  }

  float streak = 0.06 + 1.3 * square(noise(hue * 26.0 + 5.0 * float(fan))) * (0.4 + 0.6 * noise(hue * 90.0));
  float front = 40.0 * (age - 1.95);
  float shape = smoothstep(front + 1.0, front, reach) * smoothstep(0.25, 0.6, reach);

  return cathedralSpectrum(hue) * streak * shape * cathedralPrism(age) * 1.35 / (0.6 + 0.35 * reach);
}

vec3 cathedralCandles(Ray ray, float reach, float age) {
  vec3 total = vec3(0.0);

  float side = ray.direction.x < 0.0 ? -1.0 : 1.0;

  for (int row = 0; row < 2; row += 1) {
    bool upper = row > 0;
    vec2 anchor = upper ? vec2(6.86 * side, 12.6) : vec2(5.75 * side, 0.1);
    float spacing = upper ? 0.45 : 0.17;
    float steep = max(dot(ray.direction.xy, ray.direction.xy), 1e-5);
    float travel = dot(anchor + vec2(0.0, 0.4) - ray.origin.xy, ray.direction.xy) / steep;
    float slot = round((ray.origin.z + travel * ray.direction.z) / spacing);
    vec3 seed = hash3(vec2(slot, float(row) + side));
    float depth = (slot + 0.5 * (seed.z - 0.5)) * spacing;
    float pier = abs(fract(depth / CATHEDRAL_BAY) - 0.5) * CATHEDRAL_BAY;
    vec3 flame = vec3(anchor + vec2((seed.x - 0.5) * (upper ? 0.1 : 0.9), 0.16 + 0.7 * seed.y * seed.y), depth);
    vec3 offset = flame - ray.origin;
    float along = dot(offset, ray.direction);

    if (
      along < 0.2 ||
      along > reach ||
      depth > 8.0 ||
      depth < (upper ? CATHEDRAL_CROSSING : CATHEDRAL_END) + 1.0 ||
      pier > (upper ? 0.8 : 1.5) * (0.5 + seed.x)
    ) {
      continue;
    }

    vec3 miss = offset - along * ray.direction;
    float size = max(0.017, 0.8 * footprint(along));
    float flicker = 0.75 + 0.5 * noise(age * 7.0 + 31.0 * seed.x);
    float shape = exp(-square(length(miss * vec3(1.0, 0.4, 1.0)) / size)) * square(0.017 / size) * (1.0 + 0.06 * along);
    float halo = 0.0022 / (dot(miss, miss) + 0.004 + 0.00003 * along * along);
    total += flicker * (vec3(30.0, 19.0, 9.0) * shape + CATHEDRAL_FLAME * halo * smoothstep(1.2, 0.2, length(miss)));
  }

  return total;
}

vec3 cathedralShafts(Ray ray, float reach, float age) {
  vec3 total = vec3(0.0);
  float slope = ray.direction.y - CATHEDRAL_SUN.y * ray.direction.x;
  float drift = ray.direction.z - CATHEDRAL_SUN.z * ray.direction.x;
  slope = abs(slope) < 1e-4 ? 1e-4 : slope;
  drift = abs(drift) < 1e-3 ? 1e-3 : drift;

  for (int zone = 0; zone < 3; zone += 1) {
    vec3 source = zone == 0 ? vec3(7.5, 16.5, 1.0) : zone == 1 ? vec3(14.9, 3.2, 0.6) : vec3(19.0, 8.0, 1.4);
    vec3 low =
      zone == 0
        ? vec3(-7.6, 0.0, CATHEDRAL_CROSSING)
        : zone == 1
          ? vec3(7.7, 0.0, CATHEDRAL_CROSSING)
          : vec3(-19.0, 0.0, CATHEDRAL_END);
    vec3 high = vec3(source.x - 0.1, 36.0, zone == 2 ? CATHEDRAL_CROSSING : CATHEDRAL_WEST);
    float start = (ray.origin.y + CATHEDRAL_SUN.y * (source.x - ray.origin.x) - source.y) / source.z;
    float along = ray.origin.z + CATHEDRAL_SUN.z * (source.x - ray.origin.x);
    vec2 cuts = (vec2(0.0, 11.9) - start) * source.z / slope;
    vec2 span = boxSpan(ray, low, high);
    span = vec2(max(max(span.x, 0.0), min(cuts.x, cuts.y)), min(min(span.y, reach), max(cuts.x, cuts.y)));

    if (span.x >= span.y) {
      continue;
    }

    float heading = drift < 0.0 ? -1.0 : 1.0;
    float first = round((along + drift * span.x) / CATHEDRAL_BAY);
    float width = 0.76 * source.z / abs(drift);
    first += mod(first, 2.0) < 0.5 ? heading : 0.0;

    for (int bay = 0; bay < 7; bay += 1) {
      float cell = first + 2.0 * heading * float(bay);
      vec2 middle = (cell * CATHEDRAL_BAY + vec2(-0.98, 0.98) * source.z - along) / drift;
      vec2 enter = max(middle - width, span.x);
      vec2 leave = min(middle + width, span.y);

      if (min(middle.x, middle.y) - width > span.y) {
        break;
      }

      vec2 chord = max(leave - enter, 0.0);
      chord /= 1.0 + 0.16 * chord;
      bool outside = zone < 2 && cell * CATHEDRAL_BAY < CATHEDRAL_CROSSING;

      if (chord.x + chord.y < 0.002 || outside) {
        continue;
      }

      middle = 0.5 * (enter + leave);
      vec2 level = start + slope * middle / source.z;
      vec2 fine = smoothstep(2.6, 0.6, abs(slope) * chord / source.z);
      vec3 point = ray.origin + ray.direction * max(middle.x, middle.y);
      float smoke = noise(vec2(dot(point, vec3(0.5, 0.12, 0.35)) + 0.15 * age, 0.3 * point.y + 0.2 * point.x - 0.25 * age));
      vec3 light = cathedralRay(level.x, cell, 0.0, fine.x) * chord.x + cathedralRay(level.y, cell, 1.0, fine.y) * chord.y;
      total += light * (0.45 + 1.2 * smoke * smoke) * exp(-0.007 * middle.x) * 1.2 * middle.x / (middle.x + 5.0);
    }
  }

  return total * (1.0 + 2.2 * phase(dot(ray.direction, normalize(CATHEDRAL_SUN)), 0.45));
}

vec4 cathedralAir(Ray ray, float reach, float age) {
  float clear = exp(-0.006 * reach);
  vec3 total = vec3(0.012, 0.017, 0.036) * (1.0 - clear) * 1.6;
  total += cathedralShafts(ray, reach, age) * 0.1 * cathedralSwell(age);
  vec3 offset = cathedralCenter - ray.origin;
  float middle = dot(offset, ray.direction);
  float away = sqrt(max(dot(offset, offset) - middle * middle, 0.0)) + 0.35;
  total += BALL_LIGHT * 0.0035 * (atan((reach - middle) / away) + atan(middle / away)) / away;
  float heading = abs(ray.direction.z) < 1e-4 ? 1e-4 : ray.direction.z;
  vec2 span = (vec2(CATHEDRAL_END, CATHEDRAL_END + 48.0) - ray.origin.z) / heading;
  span = clamp(vec2(min(span.x, span.y), max(span.x, span.y)), 0.0, reach);
  int steps = pixelWidth > 0.0 ? 3 : CATHEDRAL_ROSE_STEPS;
  float stride = (span.y - span.x) / float(steps);

  for (int index = 0; index < steps && stride > 0.0; index += 1) {
    float travel = span.x + stride * (float(index) + dither);
    vec3 point = ray.origin + ray.direction * travel;
    float past = point.z - CATHEDRAL_END;
    vec2 spot = vec2(point.x, point.y + CATHEDRAL_ROSE_FALL * past) - CATHEDRAL_ROSE;
    float circle = dot(spot, spot);

    if (circle < 72.0) {
      float turn = atan(spot.y, spot.x);
      float spoke = 0.15 + 0.85 * smoothstep(-0.4, 0.8, cos((circle > 24.0 ? 24.0 : 12.0) * turn));
      vec3 color = mix(vec3(0.2, 0.22, 1.0), vec3(0.95, 0.16, 0.2), smoothstep(12.0, 40.0, circle));
      total += color * spoke * exp(-past / 15.0 - 0.006 * travel) * smoothstep(72.0, 30.0, circle) * stride * 0.032;
    }
  }

  return vec4(total, clear);
}

vec3 cathedralSparks(Ray ray, float reach, float age) {
  vec3 total = vec3(0.0);
  vec3 offset = ray.origin - cathedralCenter;
  bool shining = age > 1.9 && age < 7.8 && pixelWidth < 0.02;

  for (int fan = 0; fan < 2 && shining; fan += 1) {
    vec3 normal = cathedralFanAxis(fan, age);
    float slope = dot(ray.direction, normal);
    float travel = -dot(offset, normal) / (abs(slope) < 1e-4 ? 1e-4 : slope);

    if (travel > 0.0 && travel < reach) {
      vec3 point = offset + ray.direction * travel;
      float dust = 0.6 + 0.7 * noise(point.xy * 0.9 + 0.5 * age);
      total += cathedralFan(point, fan, age) * dust * min(1.0 / abs(slope), 4.0) * 0.55;
    }

    shining = age < 3.8;
  }

  float beam = cathedralPrism(age + 0.12);

  if (beam > 0.0) {
    vec3 sun = normalize(CATHEDRAL_SUN);
    float slant = dot(ray.direction, sun);
    float across = 1.0 - slant * slant;
    float up = (dot(offset, sun) - slant * dot(offset, ray.direction)) / across;
    float travel = (slant * dot(offset, sun) - dot(offset, ray.direction)) / across;

    if (up > 0.0 && travel > 0.0 && travel < reach) {
      float miss = length(offset + travel * ray.direction - up * sun);
      float dust = 0.5 + square(noise(vec3(6.0 * miss, 1.6 * up - 2.0 * age, 3.0)));
      float shaft = 0.6 * exp(-square(miss / 0.13)) + 0.2 * exp(-miss / 0.22);
      total += vec3(1.0, 0.94, 0.84) * beam * shaft * dust / sqrt(across) * smoothstep(0.0, 0.5, up) * exp(-0.05 * up);
    }
  }

  float heading = ray.direction.z < 0.0 ? -1.0 : 1.0;
  int layers = pixelWidth > 0.0 ? 0 : 4;

  for (int index = 0; index < layers; index += 1) {
    float plane = (round(ray.origin.z / 1.1) + heading * (float(index) + 0.8)) * 1.1;
    float travel = (plane - ray.origin.z) / (abs(ray.direction.z) < 1e-4 ? heading * 1e-4 : ray.direction.z);
    vec3 point = ray.origin + ray.direction * travel;
    vec2 drift = vec2(0.12 * age + 0.2 * sin(plane), -0.09 * age + 0.1 * sin(0.7 * age + plane));
    vec2 tile = (point.xy - drift) * 2.6;
    vec2 cell = floor(tile);
    vec3 seed = hash3(vec3(cell, plane * 7.3));
    float away = length(tile - cell - 0.1 - 0.8 * seed.xy) / 2.6;
    float size = max(0.002 + 0.005 * seed.z * seed.z, 0.8 * footprint(travel));

    if (seed.z > 0.45 && travel < reach && travel > 0.3 && away < 3.0 * size) {
      total += cathedralBeam(point) * exp(-square(away / size)) * 3.0 * square(seed.z) * smoothstep(0.3, 1.2, travel) * exp(-0.3 * travel);
    }
  }

  return total;
}

vec3 cathedralShade(vec3 point, vec3 normal, float shadow, float age) {
  float side = abs(point.x);
  vec3 folded = vec3(point.x < 0.0 ? -normal.x : normal.x, normal.yz);
  float nave = smoothstep(CATHEDRAL_CROSSING - 3.0, CATHEDRAL_CROSSING, point.z);
  float high = window(point.y, 17.0, 27.0, 13.0) * (side < 7.8 || nave < 0.5 ? 1.0 : 0.15);
  vec3 light = vec3(0.075, 0.095, 0.17) * (0.08 + high) * (0.65 - 0.35 * folded.x);
  light += vec3(0.11, 0.075, 0.05) * saturate(-normal.y) * high;
  vec2 across = vec2(-side - 7.0, 22.0 - point.y);
  float opposite = saturate(dot(folded.xy, across) / length(across)) * (side < 8.2 || nave < 0.5 ? 1.0 : 0.15);
  light += (point.x < 0.0 ? vec3(0.3, 0.21, 0.17) : vec3(0.1, 0.14, 0.26)) * opposite;
  light += vec3(0.05, 0.034, 0.022) * (0.55 - 0.45 * normal.y);
  float cell = round(point.z / CATHEDRAL_BAY);
  float frame = exp(-1.3 * max(abs(point.z - cell * CATHEDRAL_BAY) - 1.8, 0.0)) * window(point.y, 17.0, 28.0, 2.5) * step(side, 7.8);
  vec3 spill = mix(cathedralHue(cell), vec3(0.5, 0.55, 0.7), 0.35);
  light += spill * frame * nave * (0.14 + 0.2 * cathedralSunny(cell)) * (0.4 + 0.6 * saturate(side - 6.0));
  float shift = (point.z - 3.9) / CATHEDRAL_BAY;
  float patches = square(cos(PI * (shift - round(shift)))) * cathedralSunny(round(shift));
  float floorward = saturate(0.4 - 0.4 * normal.y - 0.3 * normal.x);
  light += cathedralHue(round(shift)) * patches * floorward * 0.32 * exp(-square((point.x + 5.0) / 6.0) - point.y / 7.0);
  vec2 low = vec2(5.75, 0.6) - vec2(side, point.y);
  vec2 ledge = vec2(6.6, 13.1) - vec2(side, point.y);
  float pier = 0.5 + 0.5 * cos(TAU * (point.z / CATHEDRAL_BAY + 0.5));
  float warm = saturate(0.25 + dot(folded.xy, low) / length(low)) / (0.35 + dot(low, low));
  warm += 0.5 * saturate(0.2 + dot(folded.xy, ledge) / length(ledge)) / (0.3 + dot(ledge, ledge));
  light += CATHEDRAL_FLAME * warm * nave * pier * pier * (0.6 + 0.5 * noise(vec2(point.z * 0.9, age * 2.0))) * 0.7;
  vec3 toRose = vec3(CATHEDRAL_ROSE, CATHEDRAL_END) - point;
  float past = -toRose.z;
  light += vec3(0.5, 0.3, 0.75) * saturate(dot(normal, normalize(toRose)) * 0.8 + 0.2) * 22.0 / (dot(toRose, toRose) + 90.0);
  float ring = length(point.xy - CATHEDRAL_ROSE) - 8.5;
  light += vec3(0.75, 0.32, 0.42) * (0.55 * exp(-max(ring, 0.0) / 1.6) + 0.12 * exp(-max(ring, 0.0) / 6.0)) * smoothstep(1.5, 0.0, past);
  float shrine = length(vec2(past - 1.0, point.y - 1.2));
  light += CATHEDRAL_FLAME * 0.9 * (1.0 - nave) * exp(-0.3 * shrine) / (0.6 + 0.4 * shrine);
  light *= shadow;
  light += ballShine(point, normal, cathedralCenter) * (1.0 + 2.0 * cathedralPrism(age));
  light += doorShine(point, normal, cathedralDoor(), MARBLE_COLORS[5]) * 0.8;

  if (age > 1.9 && age < 7.8) {
    vec3 offset = point - cathedralCenter;

    for (int fan = 0; fan < (age < 3.8 ? 2 : 1); fan += 1) {
      float width = 0.07 + 0.035 * length(offset);
      float sheet = exp(-square(dot(offset, cathedralFanAxis(fan, age)) / width));

      if (sheet > 0.01) {
        light += cathedralFan(offset, fan, age) * sheet * 9.0 * saturate(0.25 - dot(normal, normalize(offset)));
      }
    }
  }

  return light;
}

CathedralGlass cathedralPatch(vec3 point, vec3 normal, float shadow, float age, float blur) {
  float facing = dot(normal, normalize(CATHEDRAL_SUN));
  vec3 lifted = point + normal * 0.05;

  if (facing > 0.0 && maxComponent(cathedralBeam(lifted)) > 0.0001) {
    vec3 source = cathedralWindow(lifted);
    float travel = source.x - point.x;
    vec2 spot = vec2(point.z + CATHEDRAL_SUN.z * travel, point.y + CATHEDRAL_SUN.y * travel - source.y);
    float cell = round(spot.x / CATHEDRAL_BAY);
    spot.x -= cell * CATHEDRAL_BAY;
    vec3 light = vec3(8.0) * facing * cathedralSunny(cell) * cathedralSwell(age) * smoothstep(0.0, 0.3, shadow);

    return CathedralGlass(CATHEDRAL_LANCET, spot / source.z, cell, 0.035 + blur, light);
  }

  float past = point.z - CATHEDRAL_END;
  vec2 spot = vec2(point.x, point.y + CATHEDRAL_ROSE_FALL * past) - CATHEDRAL_ROSE;
  float open = dot(normal, normalize(vec3(0.0, CATHEDRAL_ROSE_FALL, -1.0)));

  if (dot(spot, spot) < 72.0 && past > 0.5 && past < 44.0 && open > 0.05) {
    vec3 light = vec3(3.6) * open * exp(-past / 26.0) * smoothstep(44.0, 34.0, past) * shadow;

    return CathedralGlass(CATHEDRAL_ROSETTE, spot, 0.0, 0.06 + blur, light);
  }

  return CathedralGlass(CATHEDRAL_PLAIN, spot, 0.0, blur, vec3(0.0));
}

CathedralGlass cathedralPane(vec3 point, float blur) {
  float side = abs(point.x);

  if (point.z < CATHEDRAL_END - 0.5) {
    vec2 spot = point.xy - CATHEDRAL_ROSE;

    if (length(spot) < 8.6) {
      return CathedralGlass(CATHEDRAL_ROSETTE, spot, 0.0, blur, vec3(5.5));
    }

    if (point.y > 7.0) {
      return CathedralGlass(CATHEDRAL_ROSETTE, (abs(spot) - CATHEDRAL_KNOB) * 6.4, 0.0, blur * 6.4, vec3(4.0));
    }

    float slot = point.x / 2.4;

    return CathedralGlass(CATHEDRAL_SILL, vec2((fract(slot) - 0.5) * 2.4, point.y), floor(slot), blur, vec3(2.0));
  }

  vec3 source = cathedralWindow(vec3(side, point.yz));
  float into = side - (source.x > 14.0 ? 14.9 : 7.0);
  float cell = round(point.z / CATHEDRAL_BAY);
  vec2 spot = vec2(point.z - cell * CATHEDRAL_BAY, point.y - source.y) / source.z;
  vec3 light = point.x > 0.0 ? vec3(1.0 + 2.2 * cathedralSunny(cell)) : vec3(0.8, 1.0, 1.4);
  bool open = source.x > 18.0 ? side > 18.7 && cathedralTracery(spot) < 0.0 : into > 0.47 && into < 0.6;

  return CathedralGlass(open ? CATHEDRAL_LANCET : CATHEDRAL_PLAIN, spot, cell, blur, light);
}

Camera cathedralCamera(float age) {
  vec4 places[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, 0.0, 0.0), vec4(-0.6, 0.85, -11.9, 1.0), vec4(-0.8, 0.95, -25.0, 2.0), vec4(2.4, 7.2, -36.2, 3.0),
  vec4(-1.2, 19.8, -43.6, 4.0), vec4(-0.9, 19.2, -50.2, 5.0), vec4(-0.1, 18.2, -65.2, 6.4), vec4(0.0, 17.0, -84.0, 8.0)
  );
  vec4 targets[PATH_KEYS] = vec4[](
  vec4(0.0, 1.8, -12.0, 0.0), vec4(-2.3, 2.6, -17.5, 1.0), vec4(-3.4, 2.5, -30.0, 2.0), vec4(-1.0, 11.0, -44.0, 3.0),
  vec4(-0.97, 19.26, -53.6, 4.0), vec4(-0.6, 18.47, -65.2, 5.0), vec4(-0.05, 17.6, -80.1, 6.4), vec4(0.0, 17.0, -96.0, 8.0)
  );
  vec3 speed = vec3(0.0, 0.0, -DOOR_SPEED);
  float roll = 0.22 * window(age, 2.7, 3.4, 0.9) - 0.1 * window(age, 0.9, 1.6, 0.7);

  return lookAt(pathAt(places, speed, speed, age), pathAt(targets, speed, speed, age), normalize(vec3(roll, 1.0, 0.0)), FOCAL);
}

Marble cathedralBall(float age) {
  vec4 places[PATH_KEYS] = vec4[](
  vec4(BALL_START, 0.0), vec4(-3.2, 1.55, -14.9, 1.0), vec4(-4.0, 1.7, -28.0, 2.0), vec4(-1.2, 9.4, -40.4, 3.0),
  vec4(-1.1, 19.58, -47.9, 4.0), vec4(-0.815, 18.99, -54.5, 5.0), vec4(-0.086, 18.03, -69.5, 6.4), vec4(0.0, 16.65, -87.2, 8.0)
  );
  vec3 speed = vec3(0.0, 0.0, -DOOR_SPEED);
  vec3 center = pathAt(places, speed, speed, age);
  float crystal = smoothstep(0.73, 1.35, age) * (1.0 - smoothstep(3.55, 3.85, age));
  float bloom = cathedralBloom(age);
  float reach = mix(BALL_RADIUS, 0.6, crystal);
  reach = max(reach, bloom > 0.01 ? 0.4 + 1.0 * bloom : 0.0);
  mat3 gem = rotation3(normalize(vec3(0.25, 0.9, 0.35)), 2.1 * age) * rotation3(vec3(0.0, 0.0, 1.0), 0.45);
  stateE.xyz = gem[0];
  stateF.xyz = gem[1];
  stateG.xyz = gem[2];
  cathedralFlare = cathedralBeam(center) * window(age, 0.9, 3.3, 0.3);
  cathedralCenter = center;

  float spin = 0.45 * (age - 4.0) + 1.6 * (1.0 - smoothstep(3.7, 4.7, age)) - 2.2 * smoothstep(6.3, 7.1, age);
  float flash = exp(-square((age - 2.03) / 0.1)) + exp(-square((age - 7.05) / 0.12)) + exp(-square((age - 3.75) / 0.15));
  stateD = vec4(cos(spin), -sin(spin), sin(spin), cos(spin));
  cathedralOpen = saturate(bloom);
  cathedralGlow = BALL_LIGHT * (1.0 + 1.6 * flash + 0.9 * cathedralPrism(age)) + 0.7 * cathedralFlare;

  return Marble(center, reach, mix(1.45, 2.2, crystal));
}

float cathedralGem(vec3 point, float size) {
  point = point * cathedralSpin / size;
  point.y -= 0.2;
  float reach = length(point.xz);
  float turn = atan(point.z, point.x) * 8.0 / TAU;
  float fold = abs(fract(turn + 0.5) - 0.5) * TAU / 8.0;
  vec2 main = vec2(reach * cos(fold), point.y);
  vec2 between = vec2(reach * cos(PI / 8.0 - fold), point.y);
  float crown = max(point.y - 0.36, max(dot(main, vec2(0.574, 0.819)) - 0.62, dot(between, vec2(0.669, 0.743)) - 0.7));
  float star = dot(between, vec2(0.375, 0.927)) - 0.555;
  float pavilion = max(dot(main, vec2(0.656, -0.755)) - 0.66, dot(between, vec2(0.69, -0.724)) - 0.685);

  return max(max(crown, star), max(pavilion, reach - 1.0)) * size;
}

Part cathedralShape(vec3 point, float age) {
  if (age < 0.6 || age > 7.35) {
    return wholeMarble(point);
  }

  float radius = mix(BALL_RADIUS, 0.23, cathedralOpen);
  Part core = glassPart(length(point) - radius, radius, cathedralGlow);

  if (age < 3.85) {
    float front = mix(-0.75, 0.75, smoothstep(0.73, 1.4, age));
    float crystal = smoothstep(0.0, 0.24, front + dot(point, vec3(0.5, 0.8, -0.3))) * (1.0 - smoothstep(3.55, 3.85, age));
    core.gap = mix(core.gap, cathedralGem(point, 0.54), crystal) * (1.0 - 0.38 * min(8.0 * crystal * (1.0 - crystal), 1.0));
    core.depth = mix(radius, 0.26, crystal);
    core.light = core.light * (1.0 - 0.55 * crystal) + vec3(0.25, 0.4, 0.6) * 4.0 * crystal * (1.0 - crystal);
  }

  if (cathedralOpen < 0.01) {
    return core;
  }

  bool steady = age > 4.6 && age < 6.4;

  if (steady && abs(point.z) > 0.75) {
    return glassPart(abs(point.z) - 0.35, 0.35, vec3(0.0));
  }

  point.xy = point.xy * cathedralTurn;
  float turn = atan(point.y, point.x) / TAU * 12.0;
  float slot = round(turn);
  float angle = (turn - slot) * TAU / 12.0;
  vec3 local = vec3(length(point.xy) * vec2(cos(angle), sin(angle)), point.z);
  float own = steady ? 1.0 : max(cathedralBloom(age - 0.03 * abs(slot) * step(age, 5.5)), 0.02);
  float size = mix(0.2, 1.0, saturate(own));
  local.x -= 0.16;
  local.xz = local.xz * rotation2(-1.4 * (1.0 - own) - 0.1 * sin(1.9 * age + slot));
  local.x -= 0.77 * size * own;
  local.yz = local.yz * rotation2(0.28 * sin(1.3 * age + 2.1 * slot) + 2.0 * (1.0 - saturate(own)));
  vec2 kite = vec2(local.x, abs(local.y));
  float outline = max(dot(kite, vec2(0.426, 0.905)) - 0.185 * size, dot(kite, vec2(-0.328, 0.944)) - 0.13 * size);
  float shard = 0.85 * max(outline, (abs(local.z) + 0.3 * outline) * 0.95 - 0.012 * size);
  vec3 hue = cathedralHue(slot + 6.0);
  vec3 light = hue * 1.6;

  if (shard < 0.004) {
    float facet = hash1(slot + 3.0 * step(0.0, local.y) + 7.0 * step(0.08 * size, local.x) + 13.0 * step(0.0, local.z));
    float edge = smoothstep(-0.045, 0.0, outline) + 0.8 * smoothstep(0.012, 0.0, abs(local.y));
    light = hue * (0.5 + 2.6 * facet * facet) + mix(hue, vec3(1.0), 0.35) * 3.0 * edge;
  }

  return joinParts(core, Part(shard, 0.06 * size, 0.0, mix(vec3(1.0), hue, 0.75), light), 0.05);
}

vec4 cathedralTrace(Ray ray, float limit, float age) {
  float ground = groundReach(ray, 0.0);
  float stop = min(limit, min(ground, 140.0));
  float reach = 0.0;
  float gap = FAR;
  int budget = pixelWidth > 0.0 ? CATHEDRAL_ECHO_STEPS : CATHEDRAL_MARCH_STEPS;

  for (int index = 0; index < budget && reach < stop; index += 1) {
    gap = cathedralMap(ray.origin + ray.direction * reach);

    if (gap < 0.002 + 0.7 * footprint(reach)) {
      break;
    }

    reach += gap;
  }

  bool solid = reach < stop;
  reach = min(reach, stop);
  vec4 air = cathedralAir(ray, reach, age);
  air.rgb += cathedralCandles(ray, reach, age) + cathedralSparks(ray, reach, age);

  if (!solid && stop == limit) {
    return air;
  }

  sceneReach = reach;
  vec3 point = ray.origin + ray.direction * reach;
  float blur = footprint(reach);
  vec3 normal = vec3(0.0, 1.0, 0.0);

  CathedralGlass glass = CathedralGlass(CATHEDRAL_PLAIN, vec2(0.0), 0.0, 0.0, vec3(0.0));

  if (solid) {
    glass = cathedralPane(point, blur);
    normal = vec3(0.0);
  }

  bool pane = glass.type != CATHEDRAL_PLAIN;
  float nudge = 0.004 + 0.5 * blur;
  float shadow = 1.0;

  for (int index = solid ? 0 : 3; index < 4 && !pane; index += 1) {
    vec3 offset = normal * 0.6;

    if (index < 3) {
      offset = vec3(index == 0, index == 1, index == 2) * nudge;
    }

    float free = cathedralMap(point + offset);

    if (index < 3) {
      normal += offset * (free - gap);
      normal = index == 2 ? normalize(normal) : normal;
    } else {
      shadow = 0.12 + 0.88 * saturate(free / 0.6);
    }
  }

  if (!pane) {
    glass = cathedralPatch(point, normal, shadow, age, blur);
  }

  vec3 light = glass.type == CATHEDRAL_PLAIN ? vec3(0.0) : cathedralStain(glass);

  if (pane) {
    return vec4(air.rgb + air.a * light, 0.0);
  }

  float slant = max(abs(ray.direction.y), 0.08);
  vec4 surface = solid ? cathedralStone(point, normal, blur) : cathedralFloor(point.xz, blur / slant);
  light += cathedralShade(point, normal, shadow, age);
  air.rgb += air.a * surface.rgb * light;

  if (solid) {
    return vec4(air.rgb, 0.0);
  }

  vec2 tile = hash2(floor(point.xz / 1.4)) - 0.5;
  vec2 rough = (hash2(point.xz * 91.0 + dither) - 0.5) * 0.004 * (2.0 - surface.a);
  normal = normalize(vec3(tile * 0.012 + rough + 0.008 * noise(point.xz * 5.0), 1.0).xzy);
  sceneMirror = reflect(ray.direction, normal);
  sceneMirror.y = abs(sceneMirror.y);

  return vec4(air.rgb, air.a * fresnel(-dot(ray.direction, normal), 0.1) * (0.35 + 0.65 * surface.a) * 0.9);
}
