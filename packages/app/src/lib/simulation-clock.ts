/** 1倍速での1ステップの長さ(ミリ秒)。1倍速は毎秒20ステップになる。 */
export const STEP_MS = 50;

/**
 * 1フレームで進めるステップ数の上限。タブを裏に回して戻ったときなどに、
 * 止まっていた時間をまとめて計算しないようにする。
 * 最大の5倍速(毎秒100ステップ)で10fpsまで落ちても、倍率どおりに進める値。
 */
export const MAX_STEPS_PER_FRAME = 10;

export type ClockResult = {
  /** このフレームで進めるステップ数 */
  steps: number;
  /** 次のフレームへ持ち越す時間(倍率をかけた後のミリ秒) */
  remainder: number;
};

/**
 * 前のフレームからの経過時間を、進めるステップ数に変換する。
 * 1ステップに満たない時間は捨てずに持ち越すので、画面の更新頻度によらず
 * 平均の速さが倍率どおりになる。上限を超えた分は持ち越さない。
 */
export const advanceClock = (remainder: number, elapsedMs: number, speed: number): ClockResult => {
  const time = remainder + Math.max(0, elapsedMs) * speed;
  const steps = Math.floor(time / STEP_MS);
  if (steps > MAX_STEPS_PER_FRAME) {
    return { steps: MAX_STEPS_PER_FRAME, remainder: 0 };
  }
  return { steps, remainder: time - steps * STEP_MS };
};
