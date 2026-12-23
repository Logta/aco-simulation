// 計算側(wasm-core の decay_pheromones)の decayRate は、値が大きいほどフェロモンが
// 残る。1回の減衰で減る割合は濃度が高いほど大きく、濃度が最大のセルでは
// (1 - decayRate) * 10 になる。画面ではこの割合を「蒸発率」として見せる。
// 値を上げるほど早く蒸発し、表示した数字も実際に減る量と対応する。

export const MIN_EVAPORATION_PERCENT = 1;
export const MAX_EVAPORATION_PERCENT = 100;

export const toEvaporationPercent = (decayRate: number): number =>
  Math.round((1 - decayRate) * 1000);

export const toDecayRate = (evaporationPercent: number): number => 1 - evaporationPercent / 1000;
