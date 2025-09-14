(define-constant err-badge-not-found (err u301))
(define-constant err-badge-already-earned (err u302))

(define-constant badge-novice-threshold u3)
(define-constant badge-expert-threshold u10)
(define-constant badge-master-threshold u20)
(define-constant badge-perfectionist-threshold u95)

(define-fungible-token learn-token)

(define-map skill-badges
  { badge-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 100),
    icon: (string-ascii 10),
    token-reward: uint,
    is-active: bool
  }
)

(define-map student-badges
  { student: principal, badge-id: uint }
  {
    earned-at: uint,
    verification-hash: (buff 32)
  }
)

(define-data-var next-badge-id uint u1)

(define-public (initialize-badges)
  (begin
    (create-badge "Novice" "Complete 3 courses" "NOVICE" u200)
    (create-badge "Expert" "Complete 10 courses" "EXPERT" u500)
    (create-badge "Master" "Complete 20 courses" "MASTER" u1000)
    (create-badge "Perfect" "Achieve 95%+ scores" "PERFECT" u400)
    (ok true)
  )
)

(define-private (create-badge (name (string-ascii 50)) (desc (string-ascii 100)) (icon (string-ascii 10)) (reward uint))
  (let ((badge-id (var-get next-badge-id)))
    (map-set skill-badges
      { badge-id: badge-id }
      {
        name: name,
        description: desc,
        icon: icon,
        token-reward: reward,
        is-active: true
      }
    )
    (var-set next-badge-id (+ badge-id u1))
    badge-id
  )
)

(define-public (award-badge (student principal) (badge-id uint))
  (let ((badge (unwrap! (map-get? skill-badges { badge-id: badge-id }) err-badge-not-found)))
    (asserts! (not (has-badge? student badge-id)) err-badge-already-earned)
    (map-set student-badges
      { student: student, badge-id: badge-id }
      {
        earned-at: stacks-block-height,
        verification-hash: (sha256 (concat (unwrap-panic (to-consensus-buff? student)) (unwrap-panic (to-consensus-buff? badge-id))))
      }
    )
    (try! (as-contract (ft-mint? learn-token (get token-reward badge) student)))
    (ok true)
  )
)

(define-private (has-badge? (student principal) (badge-id uint))
  (is-some (map-get? student-badges { student: student, badge-id: badge-id }))
)

(define-read-only (get-badge (badge-id uint))
  (map-get? skill-badges { badge-id: badge-id })
)

(define-read-only (get-student-badge (student principal) (badge-id uint))
  (map-get? student-badges { student: student, badge-id: badge-id })
)

(define-read-only (get-badge-count (student principal))
  (fold + (map check-badge (list u1 u2 u3 u4)) u0)
)

(define-private (check-badge (badge-id uint))
  (if (has-badge? tx-sender badge-id) u1 u0)
)

(define-read-only (verify-badge (student principal) (badge-id uint) (hash (buff 32)))
  (match (get-student-badge student badge-id)
    some-badge (is-eq (get verification-hash some-badge) hash)
    false
  )
)