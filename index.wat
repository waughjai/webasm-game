(module
    (import "console" "log" (func $log (param i32)))
    (memory 1)
    (export "memory" (memory 0))
    (global $rng (mut i32) (i32.const 0))

    (func (export "init")
        (param $seed i32)

        (local $startX i32)
        (local $startY i32)
        (local $addr i32)
        (local $gfxId i32)

        ;; Init RNG with seed gotten from JS.
        (global.set $rng (local.get $seed))

        ;; Init player position.
        (local.set $startX (i32.const 256))
        (i32.store (i32.const 0) (local.get $startX))
        (i32.store (i32.const 404) (call $pixelsToSubPixels (local.get $startX)))

        (local.set $startY (i32.const 160))
        (i32.store (i32.const 4) (local.get $startY))
        (i32.store (i32.const 408) (call $pixelsToSubPixels (local.get $startY)))

        ;; Init enemy positions.
        (local.set $addr (i32.const 420))
        (local.set $gfxId (i32.const 8))
        (loop $initEnemyPositions
            (local.set $startX (i32.rem_s (call $getRNG) (i32.const 512)))
            (i32.store (local.get $gfxId) (local.get $startX))
            (i32.store (local.get $addr) (call $pixelsToSubPixels (local.get $startX)))

            (local.set $addr (i32.add (local.get $addr) (i32.const 4)))
            (local.set $gfxId (i32.add (local.get $gfxId) (i32.const 4)))

            (local.set $startY (i32.rem_s (call $getRNG) (i32.const 320)))
            (i32.store (local.get $gfxId) (local.get $startY))
            (i32.store (local.get $addr) (call $pixelsToSubPixels (local.get $startY)))

            (local.set $addr (i32.add (local.get $addr) (i32.const 12)))
            (local.set $gfxId (i32.add (local.get $gfxId) (i32.const 4)))

            (br_if $initEnemyPositions (i32.lt_s (local.get $gfxId) (i32.const 400)))
        )
    )

    (func (export "update")
        (call $updatePlayerPosition)
        (call $updateEnemies)
    )

    (func (export "held") (param $key i32)
        (i32.store
            (i32.const 400)
            (i32.or
                (i32.load (i32.const 400))
                (local.get $key)
            )
        )
    )

    (func (export "released") (param $key i32)
        (i32.store
            (i32.const 400)
            (i32.xor
                (i32.load (i32.const 400))
                (local.get $key)
            )
        )
    )

    (func $getRNG
        (result i32)

        ;; Quick & dirty Knuth RNG.
        (global.set $rng (i32.add (i32.mul (global.get $rng) (i32.const 1664525)) (i32.const 1013904223)))
        (global.get $rng)
    )

    (func $subPixelsToPixels
        (param $v i32)
        (result i32)

        (i32.shr_u (local.get $v) (i32.const 16))
    )

    (func $pixelsToSubPixels
        (param $v i32)
        (result i32)

        (i32.shl (local.get $v) (i32.const 16))
    )

    (func $neg
        (param $v i32)
        (result i32)

        ;; Get negative by using the “complement + 1” trick.
        (i32.add (i32.xor (local.get $v) (i32.const 0xFFFFFFFF)) (i32.const 1))
    )

    (func $updateSpritePosition
        (param $addr i32)
        (param $gfxId i32)
        (param $input i32)
        (param $startSpeed i32)
        (param $maxSpeed i32)

        (local $accx i32)
        (local $accy i32)
        (local $x i32)
        (local $y i32)
        (local $vx i32)
        (local $vy i32)
        (local $negStartSpeed i32)
        (local $negMaxSpeed i32)
        (local.set $accx (i32.const 0))
        (local.set $accy (i32.const 0))
        (local.set $x (i32.load (local.get $addr)))
        (local.set $addr (i32.add (local.get $addr) (i32.const 4)))
        (local.set $y (i32.load (local.get $addr)))
        (local.set $addr (i32.add (local.get $addr) (i32.const 4)))
        (local.set $vx (i32.load (local.get $addr)))
        (local.set $addr (i32.add (local.get $addr) (i32.const 4)))
        (local.set $vy (i32.load (local.get $addr)))
        (local.set $negMaxSpeed (call $neg (local.get $maxSpeed)))

        ;; Set x acceleration if right or left inputs held.
        (if (i32.and (local.get $input) (i32.const 1) )
            (then (local.set $accx (local.get $startSpeed)))
            (else 
                (if (i32.and (local.get $input) (i32.const 2) )
                    (then (local.set $accx (call $neg (local.get $startSpeed))))
                )
            )
        )

        ;; Set y acceleration if down or up inputs held.
        (if (i32.and (local.get $input) (i32.const 4) )
            (then (local.set $accy (local.get $startSpeed)))
            (else 
                (if (i32.and (local.get $input) (i32.const 8) )
                    (then (local.set $accy (call $neg (local.get $startSpeed))))
                )
            )
        )

        ;; Add x acceleration to x speed.
        (local.set $vx (i32.add (local.get $vx) (local.get $accx)))

        ;; Limit top speed to 1 pixels ( 256 subpixels ) per frame.
        (if (i32.gt_s (local.get $vx) (local.get $maxSpeed))
            (then (local.set $vx (local.get $maxSpeed)))
            (else
                (if (i32.lt_s (local.get $vx) (local.get $negMaxSpeed))
                    (then (local.set $vx (local.get $negMaxSpeed)))
                )
            )
        )

        ;; Add y acceleration to y speed.
        (local.set $vy (i32.add (local.get $vy) (local.get $accy)))

        ;; Limit top speed to 1 pixels ( 256 subpixels ) per frame.
        (if (i32.gt_s (local.get $vy) (local.get $maxSpeed))
            (then (local.set $vy (local.get $maxSpeed)))
            (else
                (if (i32.lt_s (local.get $vy) (local.get $negMaxSpeed))
                    (then (local.set $vy (local.get $negMaxSpeed)))
                )
            )
        )

        ;; Decelerate if not moving.
        (if (i32.eq (local.get $accx) (i32.const 0))
            (then
                (if (i32.gt_s (local.get $vx) (i32.const 0))
                    (then
                        (local.set $vx (i32.shr_u (local.get $vx) (i32.const 1)))
                    )
                    (else
                        (if (i32.lt_s (local.get $vx) (i32.const 0))
                            (then
                                (local.set $vx (i32.shr_s (local.get $vx) (i32.const 1)))
                            )
                        )
                    )
                )
            )
        )
        (if (i32.eq (local.get $accy) (i32.const 0))
            (then
                (if (i32.gt_s (local.get $vy) (i32.const 0))
                    (then
                        (local.set $vy (i32.shr_u (local.get $vy) (i32.const 1)))
                    )
                    (else
                        (if (i32.lt_s (local.get $vy) (i32.const 0))
                            (then
                                (local.set $vy (i32.shr_s (local.get $vy) (i32.const 1)))
                            )
                        )
                    )
                )
            )
        )

        ;; Add vx to x position.
        (local.set
            $x
            (i32.add
                (local.get $x)
                (local.get $vx)
            )
        )

        ;; Add vy to y position.
        (local.set
            $y
            (i32.add
                (local.get $y)
                (local.get $vy)
            )
        )

        ;; Convert x position in subpixels to GFX pixels.
        (i32.store
            (local.get $gfxId)
            (call $subPixelsToPixels (local.get $x))
        )

        ;; Convert y position in subpixels to GFX pixels.
        (local.set $gfxId (i32.add (local.get $gfxId) (i32.const 4)))
        (i32.store
            (local.get $gfxId)
            (call $subPixelsToPixels (local.get $y))
        )

        ;; Save updated x & vx values.
        (i32.store (local.get $addr) (local.get $vy))
        (local.set $addr (i32.sub (local.get $addr) (i32.const 4)))
        (i32.store (local.get $addr) (local.get $vx))
        (local.set $addr (i32.sub (local.get $addr) (i32.const 4)))
        (i32.store (local.get $addr) (local.get $y))
        (local.set $addr (i32.sub (local.get $addr) (i32.const 4)))
        (i32.store (local.get $addr) (local.get $x))
    )

    (func $updatePlayerPosition
        (call $updateSpritePosition
            (i32.const 404)
            (i32.const 0)
            (i32.load (i32.const 400))
            (i32.const 25000)
            (i32.const 100000)
        )
    )

    (func $updateEnemy
        (param $addr i32)
        (param $gfxId i32)

        (local $x i32)
        (local $playerX i32)
        (local $y i32)
        (local $playerY i32)
        (local $input i32)

        (local.set $x (i32.load (local.get $addr)))
        (local.set $playerX (i32.load (i32.const 404)))
        (local.set $y (i32.load (i32.add (local.get $addr) (i32.const 4))))
        (local.set $playerY (i32.load (i32.const 408)))
        (local.set $input (i32.const 0))

        ;; Set input based on player X & Y position to make enemy go toward player.
        (if (i32.gt_s (local.get $playerX) (local.get $x))
            (then (local.set $input (i32.or (local.get $input) (i32.const 1))))
            (else (if (i32.lt_s (local.get $playerX) (local.get $x))
                (then (local.set $input (i32.or (local.get $input) (i32.const 2))))
            ))
        )
        (if (i32.gt_s (local.get $playerY) (local.get $y))
            (then (local.set $input (i32.or (local.get $input) (i32.const 4))))
            (else (if (i32.lt_s (local.get $playerY) (local.get $y))
                (then (local.set $input (i32.or (local.get $input) (i32.const 8))))
            ))
        )

        (call $updateSpritePosition
            (local.get $addr)
            (local.get $gfxId)
            (local.get $input)
            (i32.const 10000)
            (i32.const 40000)
        )
    )

    (func $updateEnemies
        (local $addr i32)
        (local $gfxId i32)

        (local.set $addr (i32.const 420))
        (local.set $gfxId (i32.const 8))

        (loop $updateEnemyPositions
            (call $updateEnemy (local.get $addr) (local.get $gfxId))
            (local.set $addr (i32.add (local.get $addr) (i32.const 16)))
            (local.set $gfxId (i32.add (local.get $gfxId) (i32.const 8)))

            (br_if $updateEnemyPositions (i32.lt_s (local.get $gfxId) (i32.const 400)))
        )
    )
)