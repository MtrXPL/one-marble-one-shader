const int MARBLE_VANES = 10;
// width of the glow around the marble
const float MARBLE_HALO = 0.8;
// one coloured vane for every world the marble has passed, also the light that falls through the door into that world
const vec3 MARBLE_COLORS[MARBLE_VANES] = vec3[](
  vec3(0.3, 0.75, 1.0), vec3(1.0, 0.62, 0.25), vec3(0.2, 0.75, 0.85), vec3(0.35, 0.5, 1.0), vec3(1.0, 0.45, 0.4), vec3(1.0, 0.72, 0.3),
  vec3(1.0, 0.25, 0.7), vec3(0.1, 0.55, 1.0), vec3(0.25, 1.0, 0.6), vec3(1.0, 0.5, 0.2)
);

const vec3 MARBLE_CORNERS[4] = vec3[](vec3(1.0, -1.0, -1.0), vec3(-1.0, -1.0, 1.0), vec3(-1.0, 1.0, -1.0), vec3(1.0, 1.0, 1.0));

struct MarbleHit {
  float reach;
  float metal;
  float clear;
  float haloReach;
  // sum of both curvatures of the surface
  float curve;
  vec3 normal;
  vec3 tint;
  vec3 light;
  vec3 halo;
  vec3 glow;
};

vec4 marbleVanes(vec3 point, float time) {
  float reach = length(point.xz);
  float turn = (atan(point.z, point.x) + 2.4 * point.y + 0.5 * sin(3.0 * point.y + time)) / TAU * float(MARBLE_VANES);
  float slot = mod(floor(turn + 0.5), float(MARBLE_VANES));
  float sheet = reach * abs(fract(turn + 0.5) - 0.5) * TAU / float(MARBLE_VANES);
  float border = 0.66 * sqrt(saturate(1.0 - point.y * point.y * 1.4));
  float density = 1.6 * exp(-square(square(sheet / 0.036))) * smoothstep(border, border - 0.12, reach) * smoothstep(0.05, 0.14, reach);
  density *= smoothstep(slot + 0.02, slot + 0.16, time / WORLD_LENGTH) * (1.0 - smoothstep(0.0, 0.5, time - 96.2 - 0.1 * slot));

  return vec4(MARBLE_COLORS[int(slot)] * MARBLE_COLORS[int(slot)] * (1.2 + 1.6 / (dot(point, point) + 0.12)), density);
}
