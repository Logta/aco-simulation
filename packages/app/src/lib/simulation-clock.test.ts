import { describe, it, expect } from "vitest";
import { MAX_STEPS_PER_FRAME, STEP_MS, advanceClock } from "./simulation-clock";

/** 一定間隔のフレームを`seconds`秒ぶん流し、進んだステップ数を数える。 */
const countSteps = (fps: number, speed: number, seconds: number): number => {
  let remainder = 0;
  let total = 0;
  let previous = 0;
  for (let frame = 1; frame <= fps * seconds; frame++) {
    // 実際のrequestAnimationFrameと同じく、時刻の差から経過時間を求める
    const now = (frame * 1000) / fps;
    const result = advanceClock(remainder, now - previous, speed);
    previous = now;
    remainder = result.remainder;
    total += result.steps;
  }
  return total;
};

describe("advanceClock", () => {
  const cases = [30, 60, 120, 144].flatMap((fps) =>
    [0.1, 0.5, 1, 1.5, 2, 3, 3.5, 5].map((speed) => ({ fps, speed })),
  );

  it.each(cases)("$fps Hz、速度 $speed で、倍率どおりの速さで進む", ({ fps, speed }) => {
    const seconds = 10;
    const expected = (1000 / STEP_MS) * speed * seconds;
    // 端数の持ち越しと丸め誤差があるので、10秒で1ステップまでの差を許す
    expect(Math.abs(countSteps(fps, speed, seconds) - expected)).toBeLessThanOrEqual(1);
  });

  it("1ステップに満たない時間を次へ持ち越す", () => {
    const first = advanceClock(0, 30, 1);
    expect(first).toEqual({ steps: 0, remainder: 30 });
    expect(advanceClock(first.remainder, 30, 1)).toEqual({ steps: 1, remainder: 10 });
  });

  it("長く止まっていた後は上限までしか進めず、残りの時間を捨てる", () => {
    expect(advanceClock(0, 60_000, 5)).toEqual({ steps: MAX_STEPS_PER_FRAME, remainder: 0 });
  });

  it("上限は、5倍速で10fpsまで落ちても倍率どおりに進める", () => {
    expect(advanceClock(0, 100, 5)).toEqual({ steps: 10, remainder: 0 });
  });

  it("時刻が戻っても進めない", () => {
    expect(advanceClock(20, -16, 1)).toEqual({ steps: 0, remainder: 20 });
  });
});
