const int CUT_KNOTS = 54;
// moment at which the flight through the first eight doors begins
const float CUT_FLIGHT = 1.0;
// seconds from door to door in that flight, three sixteenth notes
const float CUT_STEP = 0.375;

vec3 cutKnot(int index) {
  switch (index) {
    case 0:
      return vec3(0.0, 96.0, 0.3);
    case 1:
      return vec3(0.07, 96.021, 0.3);
    case 2:
      return vec3(0.07, 7.3, 4.0);
    case 3:
      return vec3(0.3, 8.0, 2.0);
    case 4:
      return vec3(1.0, 9.1, 1.4);
    case 5:
      return vec3(4.0, 76.0, 5.0);
    case 6:
      return vec3(4.55, 79.2, 6.0);
    case 7:
      return vec3(4.55, 0.55, 1.0);
    case 8:
      return vec3(5.0, 1.0, 1.0);
    case 9:
      return vec3(6.1, 2.1, 1.0);
    case 10:
      return vec3(7.0, 4.0, 2.0);
    case 11:
      return vec3(9.0, 8.0, 2.4);
    case 12:
      return vec3(9.5, 8.9, 1.3);
    case 13:
      return vec3(10.5, 10.0, 1.1);
    case 14:
      return vec3(11.6, 11.5, 1.6);
    case 15:
      return vec3(13.0, 16.0, 4.2);
    case 16:
      return vec3(13.5, 17.2, 1.3);
    case 17:
      return vec3(17.0, 20.95, 1.1);
    case 18:
      return vec3(19.0, 24.0, 2.6);
    case 19:
      return vec3(19.7, 25.4, 1.9);
    case 20:
      return vec3(20.3, 26.6, 1.9);
    case 21:
      return vec3(21.0, 28.0, 1.6);
    case 22:
      return vec3(22.1, 29.6, 1.6);
    case 23:
      return vec3(23.0, 32.0, 3.4);
    case 24:
      return vec3(23.5, 33.0, 1.0);
    case 25:
      return vec3(24.5, 34.0, 1.0);
    case 26:
      return vec3(26.5, 36.0, 1.0);
    case 27:
      return vec3(27.7, 37.4, 1.3);
    case 28:
      return vec3(29.0, 40.0, 2.6);
    case 29:
      return vec3(29.5, 41.3, 1.7);
    case 30:
      return vec3(30.5, 43.0, 1.5);
    case 31:
      return vec3(31.2, 43.95, 1.3);
    case 32:
      return vec3(32.3, 45.5, 2.0);
    case 33:
      return vec3(33.0, 48.0, 4.2);
    case 34:
      return vec3(33.4, 49.1, 1.8);
    case 35:
      return vec3(34.0, 50.0, 1.5);
    case 36:
      return vec3(35.6, 52.6, 1.7);
    case 37:
      return vec3(37.0, 56.0, 3.0);
    case 38:
      return vec3(37.5, 57.1, 1.5);
    case 39:
      return vec3(40.0, 60.75, 1.6);
    case 40:
      return vec3(41.0, 64.0, 3.6);
    case 41:
      return vec3(41.5, 65.4, 1.9);
    case 42:
      return vec3(43.0, 68.0, 1.6);
    case 43:
      return vec3(43.9, 69.4, 1.6);
    case 44:
      return vec3(45.0, 72.0, 3.0);
    case 45:
      return vec3(45.7, 74.0, 2.2);
    case 46:
      return vec3(47.9, 77.4, 1.4);
    case 47:
      return vec3(48.9, 79.4, 2.6);
    case 48:
      return vec3(48.9, 80.9, 1.2);
    case 49:
      return vec3(51.0, 84.0, 1.6);
    case 50:
      return vec3(53.0, 87.0, 1.6);
    case 51:
      return vec3(57.0, 95.0, 1.4);
    case 52:
      return vec3(58.0, 95.68, 0.4);
    default:
      return vec3(59.0, 96.0, 0.3);
  }
}

float filmTime(float clock) {
  float flight = (clock - CUT_FLIGHT) / CUT_STEP;

  if (flight > 0.0 && flight < 8.0) {
    return WORLD_LENGTH * (floor(flight) + 1.0) + 6.72 + 1.28 * fract(flight);
  }

  vec3 before = cutKnot(0);
  vec3 after = cutKnot(1);

  for (int index = 2; index < CUT_KNOTS && clock >= after.x; index += 1) {
    before = after;
    after = cutKnot(index);
  }

  float span = after.x - before.x;
  float part = saturate((clock - before.x) / span);

  return mix(before.y, after.y, part * part * (3.0 - 2.0 * part)) + part * (1.0 - part) * span * ((1.0 - part) * before.z - part * after.z);
}
