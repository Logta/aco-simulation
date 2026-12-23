import { describe, it, expect, beforeEach } from "vitest";
import { fireEvent, render, screen } from "@testing-library/react";
import { useSimulationStore } from "@/stores/simulation.store";
import { ControlPanel } from "./ControlPanel";

// Radix UIのSliderが使うが、jsdomには無い
globalThis.ResizeObserver ??= class {
  observe() {}
  unobserve() {}
  disconnect() {}
};

const evaporationThumb = (): HTMLElement => {
  const thumb = document.querySelector<HTMLElement>('#decayRate [role="slider"]');
  if (!thumb) throw new Error("蒸発率のスライダーが見つかりません");
  return thumb;
};

describe("フェロモン蒸発率のスライダー", () => {
  beforeEach(() => {
    useSimulationStore.setState({ pheromoneDecayRate: 0.99 });
  });

  it("既定では10%と表示する", () => {
    render(<ControlPanel />);
    expect(screen.getByText("フェロモン蒸発率").parentElement).toHaveTextContent("10%");
    expect(evaporationThumb()).toHaveAttribute("aria-valuenow", "10");
  });

  it("右に動かすと表示が増え、計算側の残りやすさ(decayRate)は下がる", () => {
    render(<ControlPanel />);
    fireEvent.keyDown(evaporationThumb(), { key: "ArrowRight" });

    expect(screen.getByText("フェロモン蒸発率").parentElement).toHaveTextContent("11%");
    expect(useSimulationStore.getState().pheromoneDecayRate).toBeCloseTo(0.989, 10);
  });

  it("左に動かすと表示が減り、decayRateは上がる", () => {
    render(<ControlPanel />);
    fireEvent.keyDown(evaporationThumb(), { key: "ArrowLeft" });

    expect(screen.getByText("フェロモン蒸発率").parentElement).toHaveTextContent("9%");
    expect(useSimulationStore.getState().pheromoneDecayRate).toBeCloseTo(0.991, 10);
  });
});
