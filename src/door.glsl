const float DOOR_MARGIN = 1.1;

float doorRipple(vec2 spot, float age) {
  float since = age - WORLD_LENGTH + 0.4;
  float reach = length(spot - vec2(0.0, -0.35));
  float ambient = 0.012 * sin(5.0 * spot.y + 2.0 * age + 1.5 * sin(3.0 * spot.x - age));

  if (since < 0.0) {
    return ambient;
  }

  return ambient + 0.16 * sin(17.0 * reach - 34.0 * since) * exp(-3.0 * since) * smoothstep(5.5 * since, 5.5 * since - 0.8, reach);
}

vec3 doorGlow(vec2 spot, vec3 color, float age) {
  float edge = boxDistance(spot, DOOR_HALF - 0.1) - 0.1;
  float around = atan(spot.y, spot.x);
  float flicker = 0.75 + 0.5 * noise(vec2(around * 5.0, age * 7.0));
  float core = exp(-square(edge / 0.03));
  float halo = edge > 0.0 ? 0.55 * exp(-edge / 0.12) + 0.13 * exp(-edge / 0.4) : 0.5 * exp(edge / 0.09) + 0.05 * exp(edge / 0.4);
  float echo = exp(-square((edge - 0.2) / 0.012)) + 0.6 * exp(-square((edge - 0.34) / 0.01));
  float fade = smoothstep(DOOR_MARGIN, 0.4, edge);

  return (mix(color, vec3(1.0), 0.65) * 9.0 * core + color * (2.2 * halo * flicker + 0.9 * echo * flicker)) * fade;
}

Ray doorPass(Ray ray, Door door, float reach, vec2 spot, float age) {
  float nudge = 0.02;
  float height = doorRipple(spot, age);
  vec2 slope = vec2(doorRipple(spot + vec2(nudge, 0.0), age), doorRipple(spot + vec2(0.0, nudge), age)) - height;
  vec3 heading = ray.direction * door.turn;
  heading.xy -= slope / nudge * 0.09 * smoothstep(0.0, 2.0, reach);

  return Ray(DOOR_CENTER + vec3(spot, 0.0), normalize(heading));
}
