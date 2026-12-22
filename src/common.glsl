#version 300 es
precision highp float;
precision highp int;

uniform vec2 uResolution;
uniform float uTime;
// zero while playing live, counts up when one frame is averaged from many samples
uniform int uSample;

out vec4 outColor;

const float PI = 3.14159265;
const float TAU = 6.28318531;
const float FAR = 1000.0;
const float FOCAL = 1.5;
const float BALL_RADIUS = 0.35;
// radiance that a white surface receives one unit away from the marble
const vec3 BALL_LIGHT = vec3(1.0, 0.82, 0.6);
const vec3 BALL_START = vec3(0.0, 1.45, -3.2);
const vec3 DOOR_CENTER = vec3(0.0, 1.8, 0.0);
const vec2 DOOR_HALF = vec2(1.25, 1.7);
// speed of camera and marble while they pass a door
const float DOOR_SPEED = 8.0;
const float WORLD_LENGTH = 8.0;
const int PATH_KEYS = 8;

struct Ray {
  vec3 origin;
  vec3 direction;
};

struct Camera {
  vec3 origin;
  mat3 turn;
  float focal;
};

struct Door {
  vec3 center;
  mat3 turn;
};

struct Marble {
  vec3 center;
  // radius around the centre that holds every part
  float reach;
  // refraction, 1.31 for ice, 1.45 for glass, 2.0 and more for gems
  float index;
};

struct Part {
  // signed distance to the surface
  float gap;
  // how deep below the surface the light sits, the radius for a ball
  float depth;
  // 0 for glass, 1 for polished metal
  float metal;
  // colour of the glass or of the metal
  vec3 tint;
  vec3 light;
};

// state of the current world, set by its ball function and shared because variables of every world would fill the registers of all pixels
vec4 stateA = vec4(0.0);
vec4 stateB = vec4(0.0);
vec4 stateC = vec4(0.0);
vec4 stateD = vec4(0.0);
vec4 stateE = vec4(0.0);
vec4 stateF = vec4(0.0);
vec4 stateG = vec4(0.0);
vec4 stateH = vec4(0.0);
vec4 stateI = vec4(0.0);
vec4 stateJ = vec4(0.0);

// growth of a pixel per metre, wider after a reflection on something curved
float pixelAngle = 0.001;
// size of a pixel where the current ray starts
float pixelWidth = 0.0;
// random number of this pixel and sample, for jittering the start of a march
float dither = 0.5;
// distance of the opaque surface that the last world trace hit
float sceneReach = FAR;
// a world trace may set a direction here, the film then goes on with this mirror ray and the alpha of the trace is its strength
vec3 sceneMirror = vec3(0.0);
// a world trace may set these to let the film go on inside another world
int sceneWorld = -1;
float sceneAge = 0.0;
float scenePixel = 0.001;
// view direction in the camera space of that world
vec3 sceneView = vec3(0.0, 0.0, -1.0);

float footprint(float reach) {
  return pixelWidth + pixelAngle * reach;
}

float saturate(float value) {
  return clamp(value, 0.0, 1.0);
}

vec3 saturate(vec3 value) {
  return clamp(value, 0.0, 1.0);
}

float ramp(float start, float end, float value) {
  return clamp((value - start) / (end - start), 0.0, 1.0);
}

float window(float value, float start, float end, float fade) {
  return smoothstep(start - fade, start, value) * (1.0 - smoothstep(end, end + fade, value));
}

float square(float value) {
  return value * value;
}

float maxComponent(vec3 value) {
  return max(value.x, max(value.y, value.z));
}

float luminance(vec3 color) {
  return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float hash1(float seed) {
  float value = fract(seed * 0.1031);
  value *= value + 33.33;
  value *= value + value;

  return fract(value);
}

float hash1(vec2 seed) {
  vec3 value = fract(vec3(seed.xyx) * 0.1031);
  value += dot(value, value.yzx + 33.33);

  return fract((value.x + value.y) * value.z);
}

float hash1(vec3 seed) {
  vec3 value = fract(seed * 0.1031);
  value += dot(value, value.zyx + 31.32);

  return fract((value.x + value.y) * value.z);
}

vec2 hash2(float seed) {
  vec3 value = fract(vec3(seed) * vec3(0.1031, 0.103, 0.0973));
  value += dot(value, value.yzx + 33.33);

  return fract((value.xx + value.yz) * value.zy);
}

vec2 hash2(vec2 seed) {
  vec3 value = fract(vec3(seed.xyx) * vec3(0.1031, 0.103, 0.0973));
  value += dot(value, value.yzx + 33.33);

  return fract((value.xx + value.yz) * value.zy);
}

vec3 hash3(float seed) {
  vec3 value = fract(vec3(seed) * vec3(0.1031, 0.103, 0.0973));
  value += dot(value, value.yzx + 33.33);

  return fract((value.xxy + value.yzz) * value.zyx);
}

vec3 hash3(vec2 seed) {
  vec3 value = fract(vec3(seed.xyx) * vec3(0.1031, 0.103, 0.0973));
  value += dot(value, value.yxz + 33.33);

  return fract((value.xxy + value.yzz) * value.zyx);
}

vec3 hash3(vec3 seed) {
  vec3 value = fract(seed * vec3(0.1031, 0.103, 0.0973));
  value += dot(value, value.yxz + 33.33);

  return fract((value.xxy + value.yxx) * value.zyx);
}

vec4 hash4(vec4 seeds) {
  vec4 value = fract(seeds * 0.1031);
  value *= value + 33.33;
  value *= value + value;

  return fract(value);
}

float noise(float position) {
  float cell = floor(position);
  float blend = smoothstep(0.0, 1.0, position - cell);

  return mix(hash1(cell), hash1(cell + 1.0), blend);
}

float noise(vec2 position) {
  vec2 cell = floor(position);
  vec2 blend = position - cell;
  blend *= blend * (3.0 - 2.0 * blend);
  vec4 corners = hash4(cell.x + cell.y * 157.0 + vec4(0.0, 1.0, 157.0, 158.0));
  vec2 sides = mix(corners.xz, corners.yw, blend.x);

  return mix(sides.x, sides.y, blend.y);
}

float noise(vec3 position) {
  vec3 cell = floor(position);
  vec3 blend = position - cell;
  blend *= blend * (3.0 - 2.0 * blend);
  float seed = dot(cell, vec3(1.0, 157.0, 113.0));
  vec4 near = hash4(seed + vec4(0.0, 1.0, 157.0, 158.0));
  vec4 far = hash4(seed + vec4(113.0, 114.0, 270.0, 271.0));
  vec4 layer = mix(near, far, blend.z);
  vec2 sides = mix(layer.xz, layer.yw, blend.x);

  return mix(sides.x, sides.y, blend.y);
}

float fbm(vec2 position, int octaves) {
  float total = 0.0;
  float weight = 0.5;

  for (int octave = 0; octave < octaves; octave += 1) {
    total += weight * noise(position);
    position =
      mat2(
         1.6,  1.2,
        -1.2,  1.6
      ) *
        position +
      17.3;
    weight *= 0.5;
  }

  return total / (1.0 - exp2(-float(octaves)));
}

float fbm(vec3 position, int octaves) {
  float total = 0.0;
  float weight = 0.5;

  for (int octave = 0; octave < octaves; octave += 1) {
    total += weight * noise(position);
    position =
      mat3(
         0.0 ,  1.6 ,  1.2 ,
        -1.6 ,  0.72, -0.96,
        -1.2 , -0.96,  1.28
      ) *
        position +
      11.7;
    weight *= 0.5;
  }

  return total / (1.0 - exp2(-float(octaves)));
}

mat2 rotation2(float angle) {
  float cosine = cos(angle);
  float sine = sin(angle);

  return mat2(cosine, sine, -sine, cosine);
}

mat3 rotation3(vec3 axis, float angle) {
  float cosine = cos(angle);
  vec3 sine = axis * sin(angle);
  vec3 blend = axis * (1.0 - cosine);

  return mat3(
    blend.x * axis.x + cosine,
    blend.x * axis.y + sine.z,
    blend.x * axis.z - sine.y,
    blend.y * axis.x - sine.z,
    blend.y * axis.y + cosine,
    blend.y * axis.z + sine.x,
    blend.z * axis.x + sine.y,
    blend.z * axis.y - sine.x,
    blend.z * axis.z + cosine
  );
}

float smoothMin(float first, float second, float radius) {
  float blend = max(radius - abs(first - second), 0.0) / radius;

  return min(first, second) - blend * blend * radius * 0.25;
}

float smoothMax(float first, float second, float radius) {
  return -smoothMin(-first, -second, radius);
}

float segmentDistance(vec2 point, vec2 start, vec2 end) {
  vec2 offset = point - start;
  vec2 along = end - start;

  return length(offset - along * saturate(dot(offset, along) / dot(along, along)));
}

float segmentDistance(vec3 point, vec3 start, vec3 end) {
  vec3 offset = point - start;
  vec3 along = end - start;

  return length(offset - along * saturate(dot(offset, along) / dot(along, along)));
}

float boxDistance(vec2 point, vec2 halfSize) {
  vec2 outside = abs(point) - halfSize;

  return length(max(outside, 0.0)) + min(max(outside.x, outside.y), 0.0);
}

float boxDistance(vec3 point, vec3 halfSize) {
  vec3 outside = abs(point) - halfSize;

  return length(max(outside, 0.0)) + min(maxComponent(outside), 0.0);
}

vec2 sphereSpan(Ray ray, vec3 center, float radius) {
  vec3 offset = ray.origin - center;
  float middle = -dot(offset, ray.direction);
  vec3 side = offset + middle * ray.direction;
  float inside = radius * radius - dot(side, side);

  if (inside < 0.0) {
    return vec2(FAR, -FAR);
  }

  float halfChord = sqrt(inside);

  return vec2(middle - halfChord, middle + halfChord);
}

vec2 boxSpan(Ray ray, vec3 low, vec3 high) {
  vec3 inverse = 1.0 / ray.direction;
  vec3 first = (low - ray.origin) * inverse;
  vec3 second = (high - ray.origin) * inverse;
  vec3 leave = max(first, second);

  return vec2(maxComponent(min(first, second)), min(leave.x, min(leave.y, leave.z)));
}

float groundReach(Ray ray, float height) {
  float reach = (height - ray.origin.y) / (abs(ray.direction.y) < 1e-5 ? 1e-5 : ray.direction.y);

  return reach > 0.0
    ? reach
    : FAR;
}

float fresnel(float cosine, float base) {
  return base + (1.0 - base) * pow(1.0 - saturate(cosine), 5.0);
}

float specular(vec3 normal, vec3 view, vec3 light, float roughness) {
  float alpha = roughness * roughness;
  vec3 middle = normalize(view + light);
  float facing = saturate(dot(normal, middle));
  float bend = facing * facing * (alpha * alpha - 1.0) + 1.0;
  float slope = square(saturate(dot(light, middle)));
  float narrow = square(0.5 * alpha);

  return 0.25 * saturate(dot(normal, light)) * alpha * alpha / (PI * bend * bend * (slope * (1.0 - narrow) + narrow));
}

float phase(float cosine, float bias) {
  float width = 1.0 + bias * bias - 2.0 * bias * cosine;

  return (1.0 - bias * bias) / (4.0 * PI * width * sqrt(width));
}

Camera lookAt(vec3 origin, vec3 target, vec3 up, float focal) {
  vec3 forward = normalize(target - origin);
  vec3 right = normalize(cross(forward, up));

  return Camera(origin, mat3(right, cross(right, forward), -forward), focal);
}

vec3 pathAt(vec4 keys[PATH_KEYS], vec3 startVelocity, vec3 endVelocity, float age) {
  if (age <= keys[0].w) {
    return keys[0].xyz + startVelocity * (age - keys[0].w);
  }

  if (age >= keys[7].w) {
    return keys[7].xyz + endVelocity * (age - keys[7].w);
  }

  vec4 before = keys[0];
  vec4 first = keys[0];
  vec4 second = keys[1];
  vec4 after = keys[2];

  if (age >= keys[1].w) {
    first = keys[1];
    second = keys[2];
    after = keys[3];
  }

  if (age >= keys[2].w) {
    before = keys[1];
    first = keys[2];
    second = keys[3];
    after = keys[4];
  }

  if (age >= keys[3].w) {
    before = keys[2];
    first = keys[3];
    second = keys[4];
    after = keys[5];
  }

  if (age >= keys[4].w) {
    before = keys[3];
    first = keys[4];
    second = keys[5];
    after = keys[6];
  }

  if (age >= keys[5].w) {
    before = keys[4];
    first = keys[5];
    second = keys[6];
    after = keys[7];
  }

  if (age >= keys[6].w) {
    before = keys[5];
    first = keys[6];
    second = keys[7];
  }

  float span = second.w - first.w;
  vec3 slope = (second.xyz - first.xyz) / span;
  vec3 leaving = startVelocity;
  vec3 arriving = endVelocity;

  if (age >= keys[1].w) {
    float gap = first.w - before.w;
    leaving = ((first.xyz - before.xyz) / gap * span + slope * gap) / (gap + span);
  }

  if (age < keys[6].w) {
    float gap = after.w - second.w;
    arriving = ((after.xyz - second.xyz) / gap * span + slope * gap) / (gap + span);
  }

  float blend = (age - first.w) / span;
  float rest = 1.0 - blend;

  return (1.0 + 2.0 * blend) * rest * rest * first.xyz +
  blend * rest * rest * span * leaving +
  blend * blend * (3.0 - 2.0 * blend) * second.xyz -
  blend * blend * rest * span * arriving;
}

Marble glassMarble(vec3 center) {
  return Marble(center, BALL_RADIUS, 1.45);
}

Part glassPart(float gap, float depth, vec3 light) {
  return Part(gap, depth, 0.0, vec3(0.97, 0.985, 1.0), light);
}

Part metalPart(float gap, vec3 tint) {
  return Part(gap, 0.1, 1.0, tint, vec3(0.0));
}

Part wholeMarble(vec3 point) {
  return glassPart(length(point) - BALL_RADIUS, BALL_RADIUS, BALL_LIGHT);
}

Part joinParts(Part first, Part second, float radius) {
  float blend = smoothstep(-0.25, 0.25, first.gap - second.gap);

  return Part(
    smoothMin(first.gap, second.gap, radius),
    mix(first.depth, second.depth, blend),
    first.gap < second.gap
      ? first.metal
      : second.metal,
    mix(first.tint, second.tint, blend),
    mix(first.light, second.light, blend)
  );
}

vec3 ballShine(vec3 point, vec3 normal, vec3 ball) {
  vec3 offset = ball - point;
  float reach = dot(offset, offset);

  return BALL_LIGHT * saturate(dot(normal, offset) / sqrt(reach)) / (reach + 0.05);
}

vec3 doorShine(vec3 point, vec3 normal, Door door, vec3 color) {
  vec3 local = (point - door.center) * door.turn;
  vec3 offset = vec3(clamp(local.xy, -DOOR_HALF, DOOR_HALF), 0.0) - local;
  float reach = dot(offset, offset);
  float leaving = saturate(local.z / sqrt(reach));
  float facing = saturate(0.15 + 0.85 * dot(door.turn * offset, normal) / sqrt(reach));

  return color * leaving * facing * 4.0 / (reach + 1.4);
}
