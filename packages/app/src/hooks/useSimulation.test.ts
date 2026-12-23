import { describe, it, expect, beforeAll, beforeEach, afterEach, vi } from "vitest";
import { act, renderHook } from "@testing-library/react";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { useSimulation } from "./useSimulation";
import * as adapter from "../lib/aco-wasm/adapter";
import { useSimulationStore } from "../stores/simulation.store";

const { loadAdapterFromBytes, initializeSimulation } = adapter;

beforeAll(async () => {
  const wasmBytes = readFileSync(
    resolve(import.meta.dirname, "../../../wasm-core/dist/aco_core.wasm"),
  );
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

describe("useSimulation", () => {
  it("should export useSimulation function", () => {
    expect(typeof useSimulation).toBe("function");
  });

  it("should not throw when rendered", () => {
    let renderResult: ReturnType<typeof renderHook> | undefined;

    expect(() => {
      renderResult = renderHook(() => useSimulation());
    }).not.toThrow();

    // useSimulationはuseEffect内でrequestAnimationFrameの再帰ループを開始する。
    // 以前は(bun testの共有モジュールレジストリ配下では特に)このループが
    // 後続のテストファイルまで動き続け、実アダプタのモジュール単位状態を
    // 汚染してしまう問題があったため、明示的にunmountしている。
    // bun testは廃止されたが、今も明示的なunmountは防御的慣行として有効。
    renderResult?.unmount();
  });
});

describe("useSimulationの進み方", () => {
  let frame: FrameRequestCallback | undefined;
  let now = 0;

  /** 一定間隔のフレームを`seconds`秒ぶん流す。 */
  const runFrames = (fps: number, seconds: number) => {
    const start = now;
    act(() => {
      for (let i = 1; i <= fps * seconds; i++) {
        now = start + (i * 1000) / fps;
        frame?.(now);
      }
    });
  };
  const steps = () => vi.mocked(adapter.stepSimulation).mock.calls.length;
  const decays = () => vi.mocked(adapter.decaySimulation).mock.calls.length;

  beforeEach(() => {
    now = 1_000_000; // ページを開いてから時間が経った状態
    vi.spyOn(globalThis, "requestAnimationFrame").mockImplementation((callback) => {
      frame = callback;
      return 1;
    });
    vi.spyOn(globalThis, "cancelAnimationFrame").mockImplementation(() => {});
    vi.spyOn(adapter, "stepSimulation").mockImplementation(() => {});
    vi.spyOn(adapter, "decaySimulation").mockImplementation(() => {});
    useSimulationStore.setState({ isRunning: true, speed: 1 });
  });

  afterEach(() => {
    vi.restoreAllMocks();
    useSimulationStore.setState({ isRunning: false, speed: 1 });
  });

  it.each([
    { fps: 60, speed: 1 },
    { fps: 60, speed: 2 },
    { fps: 60, speed: 5 },
    { fps: 120, speed: 2 },
    { fps: 120, speed: 5 },
  ])("$fps Hz、速度 $speed で、倍率どおりのステップ数だけ進む", ({ fps, speed }) => {
    useSimulationStore.setState({ speed });
    renderHook(() => useSimulation());
    runFrames(fps, 10);

    // 最初のフレームは基準の時刻を記録するだけなので、その分も差として許す
    expect(Math.abs(steps() - 200 * speed)).toBeLessThanOrEqual(2);
  });

  it.each([1, 5])("速度 %d でも、10ステップに1回の割合で減衰させる", (speed) => {
    useSimulationStore.setState({ speed });
    renderHook(() => useSimulation());
    runFrames(60, 10);

    expect(decays()).toBe(Math.floor(steps() / 10));
  });

  it("最初のフレームで、ページを開いてからの時間をまとめて進めない", () => {
    renderHook(() => useSimulation());
    runFrames(60, 1 / 60);
    expect(steps()).toBe(0);
  });

  it("一時停止中は進まず、再開しても止まっていた時間を取り戻そうとしない", () => {
    renderHook(() => useSimulation());
    runFrames(60, 1);

    act(() => useSimulationStore.setState({ isRunning: false }));
    const atPause = steps();
    runFrames(60, 5);
    expect(steps()).toBe(atPause);

    act(() => useSimulationStore.setState({ isRunning: true }));
    runFrames(60, 1);
    expect(Math.abs(steps() - atPause - 20)).toBeLessThanOrEqual(1);
  });
});
