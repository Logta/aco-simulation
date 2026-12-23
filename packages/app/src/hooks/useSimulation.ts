import { useEffect, useRef } from "react";
import { useSimulationStore } from "../stores/simulation.store";
import { stepSimulation, decaySimulation } from "../lib/aco-wasm/adapter";
import { advanceClock } from "../lib/simulation-clock";

// 減衰は実時間ではなくステップ数に合わせる。実時間のままだと、速度を変えたときに
// 1ステップあたりの蒸発量まで変わり、アリの動きと釣り合わなくなる。
// 10ステップは、1倍速では500msに当たる。
const PHEROMONE_DECAY_INTERVAL_STEPS = 10;

export const useSimulation = () => {
  const animationFrameRef = useRef<number>(0);
  const lastTimeRef = useRef<number | null>(null);
  const remainderRef = useRef<number>(0);
  const stepsSinceDecayRef = useRef<number>(0);

  const simulationState = useSimulationStore();
  // RAFループ(useEffect内)は毎フレーム実行されるが、simulationStateの変化のたびに
  // effectを再実行してループを再起動したくない(cancel + reschedule のオーバーヘッドと、
  // それに伴うreact-hooks/exhaustive-deps警告を避けるため)。そこでrefに最新値を
  // 保持し、ループ内では常にref経由で最新のisRunning/speedを読む。
  // ref の更新はレンダー中ではなくコミット後（effect 内）に行う。
  const simulationStateRef = useRef(simulationState);
  useEffect(() => {
    simulationStateRef.current = simulationState;
  });

  useEffect(() => {
    const performSimulationStep = () => {
      const { pheromoneDepositAmount, pheromoneTrackingStrength, pheromoneDecayRate } =
        useSimulationStore.getState();

      stepSimulation({ pheromoneDepositAmount, pheromoneTrackingStrength });

      stepsSinceDecayRef.current += 1;
      if (stepsSinceDecayRef.current >= PHEROMONE_DECAY_INTERVAL_STEPS) {
        decaySimulation(pheromoneDecayRate);
        stepsSinceDecayRef.current = 0;
      }
    };

    const animate = (currentTime: number) => {
      const state = simulationStateRef.current;
      const elapsed = currentTime - (lastTimeRef.current ?? currentTime);
      // 停止中も時刻は進めておき、再開時に止まっていた時間を数えないようにする
      lastTimeRef.current = currentTime;

      if (state.isRunning) {
        const { steps, remainder } = advanceClock(remainderRef.current, elapsed, state.speed);
        remainderRef.current = remainder;
        for (let i = 0; i < steps; i++) {
          performSimulationStep();
        }
      }

      animationFrameRef.current = requestAnimationFrame(animate);
    };

    animationFrameRef.current = requestAnimationFrame(animate);

    return () => {
      if (animationFrameRef.current) {
        cancelAnimationFrame(animationFrameRef.current);
      }
    };
  }, []);
};
