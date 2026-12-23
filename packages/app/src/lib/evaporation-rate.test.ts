import { describe, it, expect, beforeEach } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import {
  decaySimulation,
  getRenderView,
  initializeSimulation,
  loadAdapterFromBytes,
} from "./aco-wasm/adapter";
import {
  MAX_EVAPORATION_PERCENT,
  MIN_EVAPORATION_PERCENT,
  toDecayRate,
  toEvaporationPercent,
} from "./evaporation-rate";

const wasmBytes = readFileSync(
  resolve(import.meta.dirname, "../../../wasm-core/dist/aco_core.wasm"),
);

/** 濃度`intensity`のセルを、画面の蒸発率`percent`で1回減衰させたときに減る割合(%)。 */
const evaporatedPercent = (intensity: number, percent: number): number => {
  getRenderView().pheromoneToFood[42] = intensity;
  decaySimulation(toDecayRate(percent));
  return (1 - getRenderView().pheromoneToFood[42] / intensity) * 100;
};

describe("蒸発率の変換", () => {
  beforeEach(async () => {
    await loadAdapterFromBytes(
      wasmBytes.buffer.slice(wasmBytes.byteOffset, wasmBytes.byteOffset + wasmBytes.byteLength),
    );
    initializeSimulation({
      antCount: 1,
      nest: { x: 400, y: 300 },
      worldWidth: 800,
      worldHeight: 600,
    });
  });

  it("既定値0.99は10%と表示する", () => {
    expect(toEvaporationPercent(0.99)).toBe(10);
  });

  it("画面で選べる全ての値が、変換して戻しても変わらない", () => {
    for (let p = MIN_EVAPORATION_PERCENT; p <= MAX_EVAPORATION_PERCENT; p++) {
      expect(toEvaporationPercent(toDecayRate(p))).toBe(p);
    }
  });

  it("これまでの調整範囲(0.9〜0.999)を保つ", () => {
    expect(toDecayRate(MIN_EVAPORATION_PERCENT)).toBeCloseTo(0.999, 10);
    expect(toDecayRate(MAX_EVAPORATION_PERCENT)).toBeCloseTo(0.9, 10);
  });

  it("値を上げるほど、実際に早く蒸発する", () => {
    const evaporated = [1, 10, 50, 100].map((p) => evaporatedPercent(50, p));
    expect(evaporated).toEqual([...evaporated].sort((a, b) => a - b));
    expect(new Set(evaporated).size).toBe(evaporated.length);
  });

  it.each([1, 10, 50, 99])("%d%%は、濃度が最大のセルから1回の減衰で減る割合を表す", (percent) => {
    // 濃度によらず減る固定分(0.05)があるため、わずかに大きくなる
    expect(evaporatedPercent(100, percent)).toBeCloseTo(percent, 0);
  });
});
