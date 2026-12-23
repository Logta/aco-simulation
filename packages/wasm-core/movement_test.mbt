///|
test "move_towards_target returns the target once within speed distance" {
  let result = move_towards_target(
    { x: 0.0, y: 0.0 },
    { x: 1.0, y: 0.0 },
    100.0,
    100.0,
    2.0,
  )
  assert_eq(result, { x: 1.0, y: 0.0 })
}

///|
test "move_towards_target moves by exactly speed units toward a distant target" {
  let result = move_towards_target(
    { x: 0.0, y: 0.0 },
    { x: 10.0, y: 0.0 },
    100.0,
    100.0,
    2.0,
  )
  assert_eq(result, { x: 2.0, y: 0.0 })
}

///|
test "move_towards_target lands exactly on target when distance equals speed" {
  let result = move_towards_target(
    { x: 0.0, y: 0.0 },
    { x: 3.0, y: 4.0 },
    100.0,
    100.0,
    5.0,
  )
  assert_eq(result, { x: 3.0, y: 4.0 })
}

///|
test "move_towards_target takes the shorter path across the torus boundary" {
  let result = move_towards_target(
    { x: 5.0, y: 50.0 },
    { x: 95.0, y: 50.0 },
    100.0,
    100.0,
    2.0,
  )
  assert_eq(result, { x: 3.0, y: 50.0 })
}

///|
test "move_ant moves in a straight line when random_turn_range is 0" {
  let rng = rng_new(1)
  let result = move_ant(rng, { x: 0.0, y: 0.0 }, 0.0, 100.0, 100.0, 2.0, 0.0)
  assert_eq(result.direction, 0.0)
  assert_true((result.position.x - 2.0).abs() < 1.0e-10)
  assert_true((result.position.y - 0.0).abs() < 1.0e-10)
}

///|
test "move_with_bias keeps direction unchanged when aligned and no randomness" {
  let rng = rng_new(1)
  let result = move_with_bias(
    rng,
    { x: 0.0, y: 0.0 },
    0.0,
    { x: 10.0, y: 0.0 },
    100.0,
    100.0,
    2.0,
    0.0,
    0.3,
  )
  assert_eq(result.direction, 0.0)
  assert_true((result.position.x - 2.0).abs() < 1.0e-10)
}

///|
test "move_with_bias blends toward the target direction proportional to bias_strength" {
  let rng = rng_new(1)
  let result = move_with_bias(
    rng,
    { x: 0.0, y: 0.0 },
    0.0,
    { x: 0.0, y: 10.0 },
    100.0,
    100.0,
    2.0,
    0.0,
    0.5,
  )
  let expected_direction = @math.PI / 4.0
  assert_true((result.direction - expected_direction).abs() < 1.0e-10)
}

///|
test "move_ant and move_with_bias ignore full turns in the input direction" {
  // 向き d と d+2πk は同じ向きなので、同じシードなら同じ動きになる。
  // 2πk の加算で丸め誤差が出るため、厳密一致ではなく許容誤差で比べる。
  let turns : FixedArray[Double] = [-5.0, -2.0, -1.0, 1.0, 2.0, 5.0]
  let directions : FixedArray[Double] = [-3.0, -0.5, 0.0, 1.0, 3.0]
  let position : Position = { x: 50.0, y: 50.0 }
  let target : Position = { x: 35.0, y: 52.0 }
  for d in directions {
    let base_walk = move_ant(rng_new(7), position, d, 100.0, 100.0, 2.0, 0.5)
    let base_bias = move_with_bias(
      rng_new(7),
      position,
      d,
      target,
      100.0,
      100.0,
      2.0,
      0.8,
      0.4,
    )
    for k in turns {
      let turned = d + 2.0 * @math.PI * k
      let walk = move_ant(
        rng_new(7),
        position,
        turned,
        100.0,
        100.0,
        2.0,
        0.5,
      )
      let bias = move_with_bias(
        rng_new(7),
        position,
        turned,
        target,
        100.0,
        100.0,
        2.0,
        0.8,
        0.4,
      )
      assert_true(
        torus_distance(walk.position, base_walk.position, 100.0, 100.0) < 1.0e-9,
      )
      assert_true(
        torus_distance(bias.position, base_bias.position, 100.0, 100.0) < 1.0e-9,
      )
      assert_true(
        normalize_angle(walk.direction - base_walk.direction).abs() < 1.0e-9,
      )
      assert_true(
        normalize_angle(bias.direction - base_bias.direction).abs() < 1.0e-9,
      )
    }
  }
}
