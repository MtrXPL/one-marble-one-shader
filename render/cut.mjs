const WORLD_LENGTH = 8;
const DOORS = 8;
// film seconds per second above which a change is a jump of the cut, not motion
const JUMP = 12;
const PROBE = 0.004;

export function readCut(fragment) {
  const body = fragment.slice(fragment.indexOf("vec3 cutKnot(int index)"), fragment.indexOf("float filmTime(float clock)"));
  const knots = [...body.matchAll(/return vec3\(([-\d.]+), ([-\d.]+), ([-\d.]+)\);/g)].map((match) => match.slice(1).map(Number));

  return {
    knots,
    duration: readConstant(fragment, "DURATION"),
    flightStart: readConstant(fragment, "CUT_FLIGHT"),
    flightStep: readConstant(fragment, "CUT_STEP"),
  };
}

export function filmSpeed(cut, clock) {
  const speed = Math.abs(filmTime(cut, clock + PROBE) - filmTime(cut, clock - PROBE)) / (2 * PROBE);

  return speed > JUMP ? 1 : speed;
}

function filmTime(cut, clock) {
  const flight = (clock - cut.flightStart) / cut.flightStep;

  if (flight > 0 && flight < DOORS) {
    return WORLD_LENGTH * (Math.floor(flight) + 1) + 6.72 + 1.28 * (flight % 1);
  }

  const next = cut.knots.findIndex(([start]) => start > clock);
  const index = next === -1 ? cut.knots.length - 1 : Math.max(next, 1);
  const [before, after] = [cut.knots[index - 1], cut.knots[index]];
  const span = after[0] - before[0];
  const part = Math.min(Math.max((clock - before[0]) / span, 0), 1);
  const blend = part * part * (3 - 2 * part);

  return before[1] + (after[1] - before[1]) * blend + part * (1 - part) * span * ((1 - part) * before[2] - part * after[2]);
}

function readConstant(fragment, name) {
  return Number(fragment.match(new RegExp(`const float ${name} = ([\\d.]+);`))[1]);
}
