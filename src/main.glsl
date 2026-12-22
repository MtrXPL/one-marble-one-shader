const int WORLD_HALL = 0;
const int WORLD_MEADOW = 1;
const int WORLD_OCEAN = 2;
const int WORLD_STARRY = 3;
const int WORLD_CATHEDRAL = 4;
const int WORLD_CLOCKWORK = 5;
const int WORLD_CITY = 6;
const int WORLD_ABYSS = 7;
const int WORLD_AURORA = 8;
const int WORLD_HOLE = 9;
const int WORLD_MARBLES = 10;
const float DURATION = 59.0;
// widest gap between the moments of the samples of one frame, every pixel fills it with its own noise
const float SHUTTER_GAP = 0.0007;
// radius of the lens in each world, smallest where stars have to stay sharp
const float WORLD_LENS[11] = float[](0.008, 0.01, 0.006, 0.003, 0.004, 0.008, 0.004, 0.006, 0.002, 0.0015, 0.003);
// weight of a light path below which the marble is no longer refracted
const float FAINT = 0.12;
// weight of a light path below which the marble is left out
const float DIM = 0.05;
// a world seen from the camera through a door nearer than this is drawn in full detail
const float DOOR_CLEAR = 12.0;

Camera worldCamera(int world, float age) {
  switch (world) {
    case WORLD_HALL:
      return hallCamera(age);
    case WORLD_MEADOW:
      return meadowCamera(age);
    case WORLD_OCEAN:
      return oceanCamera(age);
    case WORLD_STARRY:
      return starryCamera(age);
    case WORLD_CATHEDRAL:
      return cathedralCamera(age);
    case WORLD_CLOCKWORK:
      return clockworkCamera(age);
    case WORLD_CITY:
      return cityCamera(age);
    case WORLD_ABYSS:
      return abyssCamera(age);
    case WORLD_AURORA:
      return auroraCamera(age);
    case WORLD_HOLE:
      return holeCamera(age);
    default:
      return marblesCamera(age);
  }
}

Marble worldBall(int world, float age) {
  switch (world) {
    case WORLD_HALL:
      return hallBall(age);
    case WORLD_MEADOW:
      return meadowBall(age);
    case WORLD_OCEAN:
      return oceanBall(age);
    case WORLD_STARRY:
      return starryBall(age);
    case WORLD_CATHEDRAL:
      return cathedralBall(age);
    case WORLD_CLOCKWORK:
      return clockworkBall(age);
    case WORLD_CITY:
      return cityBall(age);
    case WORLD_ABYSS:
      return abyssBall(age);
    case WORLD_AURORA:
      return auroraBall(age);
    case WORLD_HOLE:
      return holeBall(age);
    default:
      return marblesBall(age);
  }
}

Part worldShape(int world, vec3 point, float age) {
  switch (world) {
    case WORLD_HALL:
      return hallShape(point, age);
    case WORLD_MEADOW:
      return meadowShape(point, age);
    case WORLD_OCEAN:
      return oceanShape(point, age);
    case WORLD_STARRY:
      return starryShape(point, age);
    case WORLD_CATHEDRAL:
      return cathedralShape(point, age);
    case WORLD_CLOCKWORK:
      return clockworkShape(point, age);
    case WORLD_CITY:
      return cityShape(point, age);
    case WORLD_ABYSS:
      return abyssShape(point, age);
    case WORLD_AURORA:
      return auroraShape(point, age);
    case WORLD_HOLE:
      return holeShape(point, age);
    default:
      return marblesShape(point);
  }
}

Door worldDoor(int world) {
  switch (world) {
    case WORLD_HALL:
      return hallDoor();
    case WORLD_MEADOW:
      return meadowDoor();
    case WORLD_OCEAN:
      return oceanDoor();
    case WORLD_STARRY:
      return starryDoor();
    case WORLD_CATHEDRAL:
      return cathedralDoor();
    case WORLD_CLOCKWORK:
      return clockworkDoor();
    case WORLD_CITY:
      return cityDoor();
    case WORLD_ABYSS:
      return abyssDoor();
    default:
      return auroraDoor();
  }
}

vec4 worldTrace(int world, Ray ray, float limit, float age) {
  switch (world) {
    case WORLD_HALL:
      return hallTrace(ray, limit, age);
    case WORLD_MEADOW:
      return meadowTrace(ray, limit, age);
    case WORLD_OCEAN:
      return oceanTrace(ray, limit, age);
    case WORLD_STARRY:
      return starryTrace(ray, limit, age);
    case WORLD_CATHEDRAL:
      return cathedralTrace(ray, limit, age);
    case WORLD_CLOCKWORK:
      return clockworkTrace(ray, limit, age);
    case WORLD_CITY:
      return cityTrace(ray, limit, age);
    case WORLD_ABYSS:
      return abyssTrace(ray, limit, age);
    case WORLD_AURORA:
      return auroraTrace(ray, limit, age);
    case WORLD_HOLE:
      return holeTrace(ray, limit, age);
    default:
      return marblesTrace(ray, limit, age);
  }
}

MarbleHit marbleTrace(Ray ray, Marble ball, int world, float age, float time, bool inside) {
  MarbleHit hit = MarbleHit(FAR, 0.0, 1.0, FAR, 0.0, vec3(0.0), vec3(1.0), vec3(0.0), vec3(0.0), vec3(0.0));
  vec2 span = sphereSpan(ray, ball.center, ball.reach + MARBLE_HALO);
  float reach = max(span.x, 0.0) + 0.0005;
  float nearest = MARBLE_HALO;
  float previous = 0.0;
  float side = inside ? -1.0 : 1.0;
  mat3 spin = rotation3(normalize(vec3(0.35, 0.9, 0.25)), 1.7 * time);
  int corner = -1;

  for (int index = 0; index < 60 && reach < span.y && corner < 4; index += 1) {
    vec3 point = ray.origin + ray.direction * reach - ball.center;
    vec3 nudge = corner < 0 ? vec3(0.0) : MARBLE_CORNERS[corner];
    Part part = worldShape(world, point + nudge * 0.0015, age);
    float gap = part.gap * side;

    if (corner >= 0) {
      hit.normal += nudge * part.gap;
      hit.curve += part.gap;
      corner += 1;
      continue;
    }

    if (gap < -0.0007 && index > 0) {
      reach += gap;
      continue;
    }

    if (gap < 0.0007 || !inside && gap < min(previous, 0.3 * footprint(reach))) {
      hit.reach = reach + gap;
      hit.metal = part.metal;
      hit.tint = part.tint;
      hit.glow = part.light;
      hit.curve = -4.0 * part.gap;
      corner = 0;
      continue;
    }

    if (inside) {
      float border = 1.0 - saturate(gap / part.depth);
      float center = border * border;
      float whole = smoothstep(0.1, 0.25, part.depth);
      gap = clamp(gap, 0.03 * part.depth, mix(0.25, mix(0.06, 0.16, smoothstep(0.0, 0.4, border)), whole) * part.depth);
      vec4 vane = marbleVanes(point * spin / BALL_RADIUS, time) * whole;
      float stride = gap / part.depth;
      vec3 haze = exp(-center * vec3(9.0, 13.0, 20.0));
      hit.light += hit.clear * stride * (part.light * (11.0 * exp(-center / 0.014) + 0.3 * haze) + vane.rgb * vane.a);
      hit.clear *= exp(-stride * (9.0 * vane.a + 14.0 * exp(-center / 0.01) + 0.2 * haze.r));
    } else if (gap < min(nearest, previous)) {
      nearest = gap;
      hit.halo = part.light * part.depth / BALL_RADIUS;
      hit.haloReach = reach;
    }

    previous = gap;
    reach += gap;
  }

  hit.halo *= (0.1 * exp(-nearest / 0.03) + 0.09 * exp(-nearest / 0.15)) * smoothstep(MARBLE_HALO, 0.3, nearest);
  hit.halo *= exp(-nearest * vec3(0.0, 2.0, 4.0));

  if (corner < 4) {
    hit.reach = FAR;

    return hit;
  }

  hit.halo *= 0.15;
  hit.normal = normalize(hit.normal);
  hit.curve = min(abs(hit.curve) / (2.0 * 0.0015 * 0.0015), 400.0);

  return hit;
}

vec3 travel(vec2 screen, float clock) {
  float time = filmTime(clock);
  float moment = clock > 0.5 * DURATION ? clock - DURATION : clock;
  vec3 total = vec3(0.0);
  vec3 weight = vec3(1.0);
  int world = 0;
  float age = 0.0;
  Ray ray = Ray(vec3(0.0), vec3(0.0));
  Ray mirrorRay = ray;
  vec3 mirrorWeight = vec3(0.0);
  int mirrorWorld = 0;
  vec2 mirrorPixel = vec2(0.0);
  float mirrorAge = 0.0;
  bool inside = false;
  int echoes = 0;
  sceneWorld = min(int(time / WORLD_LENGTH), WORLD_MARBLES);
  sceneAge = time - float(sceneWorld) * WORLD_LENGTH;
  bool direct = true;

  if (abs(moment) < GLASS_SPAN) {
    int behind = sceneWorld;
    sceneWorld = -1;
    vec4 glass = glassTrace(screen, moment);
    total = glass.rgb;
    weight = vec3(glass.a);
    direct = sceneWorld < 0;
    sceneWorld = direct ? behind : sceneWorld;
  }

  for (int segment = 0; segment < 12; segment += 1) {
    Camera camera = Camera(vec3(0.0), mat3(1.0), FOCAL);

    if (sceneWorld >= 0) {
      world = sceneWorld;
      age = sceneAge;
      sceneWorld = -1;
      camera = worldCamera(world, age);
      ray = Ray(camera.origin, camera.turn * (direct ? normalize(vec3(screen, -camera.focal)) : sceneView));
      pixelWidth = 0.0;
      pixelAngle = direct ? 2.0 / (uResolution.y * camera.focal) : scenePixel;
      direct = false;
    }

    Marble ball = worldBall(world, age);

    if (segment == 0 && uSample > 0) {
      vec2 lens = fract(0.5 + float(uSample) * vec2(0.8191725, 0.6710436)) * vec2(TAU, 1.0);
      vec3 offset = camera.turn * vec3(cos(lens.x), sin(lens.x), 0.0) * sqrt(lens.y) * WORLD_LENS[world];
      vec3 forward = camera.turn * vec3(0.0, 0.0, -1.0);
      float focus = max(dot(ball.center - camera.origin, forward), 1.5);
      ray = Ray(camera.origin + offset, normalize(ray.direction * focus / dot(ray.direction, forward) - offset));
    }

    if (!inside && maxComponent(weight) < DIM) {
      ball.reach = -MARBLE_HALO;
    }

    MarbleHit hit = marbleTrace(ray, ball, world, age, time, inside);

    if (inside) {
      total += weight * hit.light;
      weight *= hit.clear * hit.tint;
      vec3 outer = refract(ray.direction, -hit.normal, ball.index);
      bool free = dot(outer, outer) > 0.5;
      inside = hit.reach < FAR && !free && echoes < 3;
      echoes += 1;
      float chord = min(hit.reach, 2.0 * ball.reach);
      vec3 surface = ray.origin + ray.direction * chord;
      pixelWidth = footprint(chord);
      pixelAngle = min(pixelAngle + 0.5 * pixelWidth * hit.curve, 0.3);

      if (inside) {
        ray = Ray(surface - hit.normal * 0.003, reflect(ray.direction, hit.normal));
      } else {
        ray = Ray(surface + hit.normal * 0.003, free ? outer : ray.direction);
      }

      continue;
    }

    float doorReach = FAR;
    vec2 spot = vec2(0.0);
    Door door = worldDoor(world);

    if (world < WORLD_HOLE) {
      vec3 local = (ray.origin - door.center) * door.turn;
      vec3 heading = ray.direction * door.turn;

      if (local.z > 0.001 && heading.z < -0.0001) {
        spot = local.xy - heading.xy * local.z / heading.z;
        doorReach = boxDistance(spot, DOOR_HALF) < DOOR_MARGIN ? -local.z / heading.z : FAR;
      }
    }

    float limit = min(hit.reach, doorReach);
    sceneReach = limit;
    sceneMirror = vec3(0.0);
    vec4 scene = worldTrace(world, ray, limit, age);
    total += weight * (scene.rgb + hit.halo * step(hit.haloReach, sceneReach + BALL_RADIUS));
    weight *= scene.a;

    if (sceneWorld >= 0) {
      continue;
    }

    if (dot(sceneMirror, sceneMirror) > 0.5 && maxComponent(weight) > 0.015) {
      ray = Ray(ray.origin + ray.direction * (sceneReach - 0.003), sceneMirror);
      pixelWidth = footprint(sceneReach);
      continue;
    }

    if (limit < FAR && maxComponent(weight) > 0.003) {
      bool sharp = pixelWidth == 0.0 && doorReach < DOOR_CLEAR;
      pixelWidth = footprint(limit);

      if (doorReach < hit.reach) {
        total += weight * doorGlow(spot, MARBLE_COLORS[world + 1], age) * smoothstep(0.0, 1.6, doorReach);

        if (boxDistance(spot, DOOR_HALF) < 0.0) {
          pixelWidth = sharp ? 0.0 : pixelWidth;
          ray = doorPass(ray, door, doorReach, spot, age);
          world += 1;
          age -= WORLD_LENGTH;
        } else {
          ray.origin += ray.direction * (doorReach + 0.003);
        }

        continue;
      }

      vec3 surface = ray.origin + ray.direction * hit.reach;
      float mirror = mix(fresnel(-dot(hit.normal, ray.direction), 0.045), 1.0, hit.metal);
      Ray bounced = Ray(surface + hit.normal * 0.003, reflect(ray.direction, hit.normal));
      vec3 gloss = mix(vec3(1.0), hit.tint, hit.metal);

      if (world == WORLD_MARBLES && abs(moment) < GLASS_SPAN) {
        total += weight * mirror * glassMirror(bounced.direction, moment);
      }

      if (maxComponent(mirrorWeight) < 0.003) {
        mirrorRay = bounced;
        mirrorPixel = vec2(pixelWidth, min(pixelAngle + pixelWidth * hit.curve, 0.3));
        mirrorWeight = weight * mirror * gloss;
        mirrorWorld = world;
        mirrorAge = age;
      } else if (hit.metal > 0.5) {
        ray = bounced;
        pixelAngle = min(pixelAngle + pixelWidth * hit.curve, 0.3);
        weight *= gloss;
        continue;
      }

      weight *= 1.0 - mirror;

      if (maxComponent(weight) < FAINT) {
        total += 0.4 * weight * hit.glow;
      } else {
        ray = Ray(surface - hit.normal * (0.003 + 0.2 * pixelWidth), refract(ray.direction, hit.normal, 1.0 / ball.index));
        pixelAngle = min(pixelAngle + 0.3 * pixelWidth * hit.curve, 0.3);
        inside = true;
        echoes = 0;
        continue;
      }
    }

    if (maxComponent(mirrorWeight) < 0.003) {
      break;
    }

    ray = mirrorRay;
    pixelWidth = mirrorPixel.x;
    pixelAngle = mirrorPixel.y;
    weight = mirrorWeight;
    world = mirrorWorld;
    age = mirrorAge;
    mirrorWeight = vec3(0.0);
  }

  return total;
}

vec3 toneMap(vec3 color) {
  color =
    mat3(
      0.59719, 0.076  , 0.0284 ,
      0.35458, 0.90834, 0.13383,
      0.04823, 0.01566, 0.83777
    ) *
    color;
  color = (color * (color + 0.0245786) - 0.000090537) / (color * (0.983729 * color + 0.432951) + 0.238081);

  return saturate(
    mat3(
       1.60475, -0.10208, -0.00327,
      -0.53108,  1.10813, -0.07276,
      -0.07367, -0.00605,  1.07602
    ) *
      color
  );
}

void main() {
  vec2 jitter = uSample == 0 ? vec2(0.0) : fract(0.5 + float(uSample) * vec2(0.7548777, 0.5698403)) - 0.5;
  vec2 screen = (2.0 * (gl_FragCoord.xy + jitter) - uResolution) / uResolution.y;
  float frame = floor(uTime * 60.0 + 0.5);
  float grain = fract(52.982919 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
  dither = fract(grain + 0.618034 * (uSample == 0 ? frame : float(uSample)));
  float clock = mod(uTime + (uSample == 0 ? 0.0 : SHUTTER_GAP * (dither - 0.5)), DURATION);
  vec3 color = travel(screen, clock);
  color *= 1.25 * (1.0 - 0.16 * dot(screen, screen) * vec3(0.55, 0.6, 0.65));
  color = pow(toneMap(max(color, 0.0)), vec3(1.0 / 2.2));
  outColor = vec4(color + (hash1(gl_FragCoord.xy + 61.0 * fract(0.618034 * frame)) - 0.5) / 160.0, 1.0);
}
