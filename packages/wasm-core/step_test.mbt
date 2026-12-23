///|
test "step moves a single foraging ant and mutates its array in place" {
  let rng = rng_new(1)
  let ant_x : FixedArray[Double] = [100.0]
  let ant_y : FixedArray[Double] = [100.0]
  let ant_direction : FixedArray[Double] = [0.0]
  let ant_has_food : FixedArray[Byte] = [0]
  let ant_target_food_index : FixedArray[Int] = [-1]
  let ant_food_amount : FixedArray[Double] = [-1.0]
  let food_x : FixedArray[Double] = []
  let food_y : FixedArray[Double] = []
  let food_amount : FixedArray[Double] = []
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  step(
    rng, ant_x, ant_y, ant_direction, ant_has_food, ant_target_food_index, ant_food_amount,
    1, food_x, food_y, food_amount, 0, pheromone_to_food, pheromone_to_nest, 80,
    60, 400.0, 300.0, 800.0, 600.0, 2.0, 0.7,
  )
  // moved away from the starting position (either x or y changed)
  assert_false(ant_x[0] == 100.0 && ant_y[0] == 100.0)
}

///|
test "step accumulates every ant's pheromone deposit onto the same cell" {
  // 帰巣中のアリ2匹を、どちらもセル(10,10)に入り、かつ衝突回避半径6.0より
  // 離れた位置((101,101)と(108,108)、距離約9.9)に置く。
  // フェロモンは移動「前」の位置に付与されるため、両方ともセル(10,10)に載る。
  //
  // 裁定済みの仕様: TS版は1フレーム内の同一セルへの付与が
  // last-write-wins(=2.0しか残らない)だが、これはTS側のバグと判断した。
  // MoonBit版は全アリ分を加算するため 2.0 * 2 = 4.0 になる。
  let rng = rng_new(1)
  let ant_x : FixedArray[Double] = [101.0, 108.0]
  let ant_y : FixedArray[Double] = [101.0, 108.0]
  let ant_direction : FixedArray[Double] = [0.0, 0.0]
  let ant_has_food : FixedArray[Byte] = [1, 1]
  let ant_target_food_index : FixedArray[Int] = [-1, -1]
  // food_amount 0.0 -> food_quality_multiplier が厳密に 1.0 になる
  let ant_food_amount : FixedArray[Double] = [0.0, 0.0]
  let food_x : FixedArray[Double] = []
  let food_y : FixedArray[Double] = []
  let food_amount : FixedArray[Double] = []
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  step(
    rng, ant_x, ant_y, ant_direction, ant_has_food, ant_target_food_index, ant_food_amount,
    2, food_x, food_y, food_amount, 0, pheromone_to_food, pheromone_to_nest, 80,
    60, 400.0, 300.0, 800.0, 600.0, 2.0, 0.7,
  )
  let shared_cell = grid_index(10, 10, 80)
  assert_eq(pheromone_to_food[shared_cell], 4.0)
  // 2匹とも巣(400,300)に向かって移動している
  assert_true(ant_x[0] > 101.0 && ant_y[0] > 101.0)
  assert_true(ant_x[1] > 108.0 && ant_y[1] > 108.0)
}

///|
test "step lets two ants draw from the same nearest food source" {
  // 食料0は(115,100)、食料1は(105,100)。どちらもアリ2匹の探知範囲
  // (food_detection_range = 20.0)の内側にあるが、近いのは常に食料1。
  //
  // 裁定済みの仕様: TS版は`array.find()`で配列順の最初の1件(=食料0)を
  // 選ぶが、これは意図的な設計ではないと判断した。MoonBit版は最近傍
  // (=食料1)を選ぶ。どちらのアリも食料1までの距離が採取範囲
  // (food_collection_range = 10.0)以内なので、同一フレームで2匹とも
  // 食料1から採取し、減算が積み上がって 30.0 -> 28.0 になる。
  // 配列順で選んでいれば食料0が減っているはずで、両者は明確に区別できる。
  let rng = rng_new(1)
  let ant_x : FixedArray[Double] = [100.0, 108.0]
  let ant_y : FixedArray[Double] = [100.0, 100.0]
  let ant_direction : FixedArray[Double] = [0.0, 0.0]
  let ant_has_food : FixedArray[Byte] = [0, 0]
  let ant_target_food_index : FixedArray[Int] = [-1, -1]
  let ant_food_amount : FixedArray[Double] = [-1.0, -1.0]
  let food_x : FixedArray[Double] = [115.0, 105.0]
  let food_y : FixedArray[Double] = [100.0, 100.0]
  let food_amount : FixedArray[Double] = [30.0, 30.0]
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  step(
    rng, ant_x, ant_y, ant_direction, ant_has_food, ant_target_food_index, ant_food_amount,
    2, food_x, food_y, food_amount, 2, pheromone_to_food, pheromone_to_nest, 80,
    60, 400.0, 300.0, 800.0, 600.0, 2.0, 0.7,
  )
  // 遠い方(配列順で先頭)の食料は手つかず
  assert_eq(food_amount[0], 30.0)
  // 近い方の食料から2匹分が減っている
  assert_eq(food_amount[1], 28.0)
  assert_eq(ant_has_food[0], 1)
  assert_eq(ant_has_food[1], 1)
  assert_eq(ant_target_food_index[0], 1)
  assert_eq(ant_target_food_index[1], 1)
}

///|
test "step runs foraging and returning ants together in one frame" {
  // 1フレームの中で採餌経路と帰巣経路の両方を通し、食料配列とフェロモン
  // グリッドが同時に更新されることを確認する。
  // アリ0: (100,100)の採餌アリ。最近傍の食料1(105,100)から採取する。
  // アリ1: (300,300)の帰巣アリ。巣(400,300)まで距離100なので到着はせず、
  //        移動前の位置=セル(30,30)にフェロモンを付与する。
  let rng = rng_new(1)
  let ant_x : FixedArray[Double] = [100.0, 300.0]
  let ant_y : FixedArray[Double] = [100.0, 300.0]
  let ant_direction : FixedArray[Double] = [0.0, 0.0]
  let ant_has_food : FixedArray[Byte] = [0, 1]
  let ant_target_food_index : FixedArray[Int] = [-1, -1]
  let ant_food_amount : FixedArray[Double] = [-1.0, 0.0]
  let food_x : FixedArray[Double] = [115.0, 105.0]
  let food_y : FixedArray[Double] = [100.0, 100.0]
  let food_amount : FixedArray[Double] = [30.0, 30.0]
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  step(
    rng, ant_x, ant_y, ant_direction, ant_has_food, ant_target_food_index, ant_food_amount,
    2, food_x, food_y, food_amount, 2, pheromone_to_food, pheromone_to_nest, 80,
    60, 400.0, 300.0, 800.0, 600.0, 2.0, 0.7,
  )
  // 採餌アリは最近傍の食料1から採取した
  assert_eq(food_amount[0], 30.0)
  assert_eq(food_amount[1], 29.0)
  assert_eq(ant_has_food[0], 1)
  // 帰巣アリは巣に向かって移動しつつ、移動前のセルにフェロモンを付与した
  assert_eq(pheromone_to_food[grid_index(30, 30, 80)], 2.0)
  assert_eq(ant_has_food[1], 1)
  assert_true(ant_x[1] > 300.0)
}

///|
test "decay reduces existing pheromones" {
  // NOTE: the brief's Step 1 originally wrote this test against `step()`,
  // matching an earlier design where step() decayed pheromones every frame.
  // Step 3's design (and its verbatim step() implementation) moved pheromone
  // decay out of step() into a separate `decay()` export, so interval control
  // can live in Plan B's JS adapter instead of running every frame. Running
  // the original test against step() fails as predicted (pheromone_to_food[42]
  // stays at 50.0, since a foraging ant with no food sources only reads
  // pheromone via follow_pheromone and never deposits/decays it). This test is
  // retargeted at the decay() export added in this same task, preserving the
  // original assertion's intent (decay lowers pheromone intensity) while
  // exercising it through the entrypoint this task defines.
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  pheromone_to_food[42] = 50.0
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  decay(pheromone_to_food, pheromone_to_nest, 0.7)
  assert_true(pheromone_to_food[42] < 50.0)
}

///|
/// 食料を持たないアリを`count`匹、同じ位置・向きに置いて`steps`回進める。
/// 食料は1か所だけ。戻り値は (x, y, 向き, 食料の所持, 食料の残量)。
fn run_foragers(
  seed : UInt,
  count : Int,
  start : Position,
  direction : Double,
  food : Position,
  amount : Double,
  steps : Int,
  trail : Array[(Int, Int)],
) -> (
  FixedArray[Double],
  FixedArray[Double],
  FixedArray[Double],
  FixedArray[Byte],
  FixedArray[Double],
) {
  let rng = rng_new(seed)
  let ant_x = FixedArray::make(count, start.x)
  let ant_y = FixedArray::make(count, start.y)
  let ant_direction = FixedArray::make(count, direction)
  let ant_has_food = FixedArray::make(count, (0 : Byte))
  let ant_target_food_index = FixedArray::make(count, -1)
  let ant_food_amount = FixedArray::make(count, -1.0)
  let food_x : FixedArray[Double] = [food.x]
  let food_y : FixedArray[Double] = [food.y]
  let food_amount : FixedArray[Double] = [amount]
  let pheromone_to_food = FixedArray::make(4800, 0.0)
  let pheromone_to_nest = FixedArray::make(4800, 0.0)
  for cell in trail {
    pheromone_to_food[grid_index(cell.0, cell.1, 80)] = 50.0
  }
  for _ in 0..<steps {
    step(
      rng, ant_x, ant_y, ant_direction, ant_has_food, ant_target_food_index, ant_food_amount,
      count, food_x, food_y, food_amount, 1, pheromone_to_food, pheromone_to_nest,
      80, 60, 400.0, 300.0, 800.0, 600.0, 2.0, 0.7,
    )
  }
  (ant_x, ant_y, ant_direction, ant_has_food, food_amount)
}

///|
test "step keeps ant directions within (-pi, pi]" {
  // JS側は初期の向きを[0, 2π)で与える。食料は探知範囲の外に置き、探索を続けさせる。
  for seed in 1..<=8 {
    let (_, _, directions, _, _) = run_foragers(
      seed.reinterpret_as_uint(),
      20,
      { x: 400.0, y: 300.0 },
      6.0,
      { x: 0.0, y: 0.0 },
      100.0,
      300,
      [],
    )
    for d in directions {
      assert_true(d > -@math.PI && d <= @math.PI)
    }
  }
}

///|
test "step moves an exploring ant the same way for direction d and d + 2*pi*k" {
  // フェロモンの跡を斜め前に置き、追従の判定(向きの差)も通す。
  let turns : FixedArray[Double] = [-5.0, -1.0, 1.0, 2.0, 5.0]
  let start : Position = { x: 200.0, y: 200.0 }
  let far_food : Position = { x: 700.0, y: 500.0 }
  let trail = [(21, 21), (22, 22), (23, 23)]
  for seed in 1..<=10 {
    let s = seed.reinterpret_as_uint()
    let (x, y, _, _, _) = run_foragers(
      s, 1, start, 0.2, far_food, 100.0, 5, trail,
    )
    for k in turns {
      let (tx, ty, _, _, _) = run_foragers(
        s,
        1,
        start,
        0.2 + 2.0 * @math.PI * k,
        far_food,
        100.0,
        5,
        trail,
      )
      assert_true((tx[0] - x[0]).abs() < 1.0e-6)
      assert_true((ty[0] - y[0]).abs() < 1.0e-6)
    }
  }
}

///|
test "step lets an ant reach nearby food no matter how many turns it has made" {
  // 食料まで15px。向きに余分な回転が積もっていても、同じように採取できる。
  for k in 0..<=5 {
    for seed in 1..<=50 {
      let (_, _, _, has_food, _) = run_foragers(
        seed.reinterpret_as_uint(),
        1,
        { x: 200.0, y: 200.0 },
        2.0 + 2.0 * @math.PI * k.to_double(),
        { x: 215.0, y: 200.0 },
        100.0,
        15,
        [],
      )
      assert_eq(has_food[0], 1)
    }
  }
}

///|
test "step gives the last piece of food to only one of five ants" {
  let start : Position = { x: 200.0, y: 200.0 }
  let (x, y, _, has_food, food_amount) = run_foragers(
    1,
    5,
    start,
    0.0,
    { x: 205.0, y: 200.0 },
    1.0,
    1,
    [],
  )
  let mut collected = 0
  for i in 0..<5 {
    if has_food[i] == 1 {
      collected += 1
    } else {
      // 取れなかったアリは止まらず、そのステップで探索に回る。
      assert_true(torus_distance({ x: x[i], y: y[i] }, start, 800.0, 600.0) > 1.0)
    }
  }
  assert_eq(collected, 1)
  assert_eq(food_amount[0], 0.0)
}

///|
test "step never leaves a negative amount when less than one piece remains" {
  let (_, _, _, has_food, food_amount) = run_foragers(
    1,
    5,
    { x: 200.0, y: 200.0 },
    0.0,
    { x: 205.0, y: 200.0 },
    0.3,
    1,
    [],
  )
  assert_eq(has_food.iter().filter(fn(b) { b == 1 }).count(), 1)
  assert_eq(food_amount[0], 0.0)
}

///|
test "step ignores depleted food and heads for the next nearest one" {
  // 手前(105,100)は枯渇済み、奥(108,100)は残っている。奥から採取する。
  let ant_has_food : FixedArray[Byte] = [0]
  let ant_target_food_index : FixedArray[Int] = [-1]
  let food_amount : FixedArray[Double] = [0.0, 30.0]
  step(
    rng_new(1),
    [100.0],
    [100.0],
    [0.0],
    ant_has_food,
    ant_target_food_index,
    [-1.0],
    1,
    [105.0, 108.0],
    [100.0, 100.0],
    food_amount,
    2,
    FixedArray::make(4800, 0.0),
    FixedArray::make(4800, 0.0),
    80,
    60,
    400.0,
    300.0,
    800.0,
    600.0,
    2.0,
    0.7,
  )
  assert_eq(ant_has_food[0], 1)
  assert_eq(ant_target_food_index[0], 1)
  assert_eq(food_amount[0], 0.0)
  assert_eq(food_amount[1], 29.0)
}
