(define-constant err-streak-not-found (err u401))
(define-constant err-too-early (err u402))
(define-constant err-streak-broken (err u403))

(define-constant blocks-per-day u144)
(define-constant base-reward u50)
(define-constant max-multiplier u5)

(define-fungible-token streak-token)

(define-map user-streaks
  { user: principal }
  {
    current-streak: uint,
    longest-streak: uint,
    last-activity: uint,
    total-rewards: uint,
    streak-start: uint
  }
)

(define-map daily-activities
  { user: principal, day: uint }
  {
    activity-count: uint,
    reward-claimed: bool
  }
)

(define-data-var total-active-streaks uint u0)

(define-public (record-activity)
  (let (
    (current-day (/ stacks-block-height blocks-per-day))
    (streak (default-to
      { current-streak: u0, longest-streak: u0, last-activity: u0, total-rewards: u0, streak-start: u0 }
      (map-get? user-streaks { user: tx-sender })))
    (last-day (/ (get last-activity streak) blocks-per-day))
  )
    (if (is-eq (get current-streak streak) u0)
      (begin
        (var-set total-active-streaks (+ (var-get total-active-streaks) u1))
        (map-set user-streaks
          { user: tx-sender }
          {
            current-streak: u1,
            longest-streak: u1,
            last-activity: stacks-block-height,
            total-rewards: (get total-rewards streak),
            streak-start: stacks-block-height
          }
        )
      )
      (if (is-eq current-day (+ last-day u1))
        (let ((new-streak (+ (get current-streak streak) u1)))
          (map-set user-streaks
            { user: tx-sender }
            {
              current-streak: new-streak,
              longest-streak: (if (> new-streak (get longest-streak streak)) new-streak (get longest-streak streak)),
              last-activity: stacks-block-height,
              total-rewards: (get total-rewards streak),
              streak-start: (get streak-start streak)
            }
          )
        )
        (if (> current-day (+ last-day u1))
          (begin
            (map-set user-streaks
              { user: tx-sender }
              {
                current-streak: u1,
                longest-streak: (get longest-streak streak),
                last-activity: stacks-block-height,
                total-rewards: (get total-rewards streak),
                streak-start: stacks-block-height
              }
            )
            true
          )
          false
        )
      )
    )
    (map-set daily-activities
      { user: tx-sender, day: current-day }
      {
        activity-count: u1,
        reward-claimed: false
      }
    )
    (ok true)
  )
)

(define-public (claim-streak-reward)
  (let (
    (current-day (/ stacks-block-height blocks-per-day))
    (streak (unwrap! (map-get? user-streaks { user: tx-sender }) err-streak-not-found))
    (activity (unwrap! (map-get? daily-activities { user: tx-sender, day: current-day }) err-streak-not-found))
  )
    (asserts! (not (get reward-claimed activity)) err-too-early)
    (let (
      (multiplier (if (< (get current-streak streak) max-multiplier) (get current-streak streak) max-multiplier))
      (reward (* base-reward multiplier))
    )
      (map-set daily-activities
        { user: tx-sender, day: current-day }
        (merge activity { reward-claimed: true })
      )
      (map-set user-streaks
        { user: tx-sender }
        (merge streak { total-rewards: (+ (get total-rewards streak) reward) })
      )
      (try! (ft-mint? streak-token reward tx-sender))
      (ok reward)
    )
  )
)

(define-read-only (get-user-streak (user principal))
  (map-get? user-streaks { user: user })
)

(define-read-only (calculate-potential-reward (user principal))
  (match (map-get? user-streaks { user: user })
    some-streak (* base-reward (if (< (get current-streak some-streak) max-multiplier) (get current-streak some-streak) max-multiplier))
    u0
  )
)

(define-read-only (get-streak-leaderboard)
  {
    total-active: (var-get total-active-streaks),
    max-possible-reward: (* base-reward max-multiplier)
  }
)

(define-read-only (is-streak-active (user principal))
  (match (map-get? user-streaks { user: user })
    some-streak (> (get current-streak some-streak) u0)
    false
  )
)
