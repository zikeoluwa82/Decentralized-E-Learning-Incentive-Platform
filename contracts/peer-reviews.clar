(define-constant err-not-enrolled (err u601))
(define-constant err-self-review (err u602))
(define-constant err-already-reviewed (err u603))
(define-constant err-invalid-rating (err u604))
(define-constant err-submission-not-found (err u605))

(define-constant base-review-reward u30)
(define-constant max-reputation-multiplier u3)
(define-constant min-rating u1)
(define-constant max-rating u5)

(define-fungible-token review-token)

(define-map work-submissions
  { student: principal, course-id: uint }
  {
    submission-hash: (buff 32),
    submitted-at: uint,
    review-count: uint,
    average-rating: uint,
    total-rating-sum: uint
  }
)

(define-map peer-reviews
  { reviewer: principal, student: principal, course-id: uint }
  {
    rating: uint,
    feedback-hash: (buff 32),
    reviewed-at: uint,
    helpfulness-score: uint
  }
)

(define-map reviewer-stats
  { reviewer: principal }
  {
    total-reviews: uint,
    total-earned: uint,
    review-reputation: uint,
    last-review-block: uint
  }
)

(define-data-var total-reviews uint u0)

(define-public (submit-work (course-id uint) (work-hash (buff 32)))
  (begin
    (map-set work-submissions
      { student: tx-sender, course-id: course-id }
      {
        submission-hash: work-hash,
        submitted-at: stacks-block-height,
        review-count: u0,
        average-rating: u0,
        total-rating-sum: u0
      }
    )
    (ok true)
  )
)

(define-public (submit-review (student principal) (course-id uint) (rating uint) (feedback-hash (buff 32)))
  (let (
    (submission (unwrap! (map-get? work-submissions { student: student, course-id: course-id }) err-submission-not-found))
    (stats (default-to { total-reviews: u0, total-earned: u0, review-reputation: u100, last-review-block: u0 }
                        (map-get? reviewer-stats { reviewer: tx-sender })))
  )
    (asserts! (not (is-eq tx-sender student)) err-self-review)
    (asserts! (>= rating min-rating) err-invalid-rating)
    (asserts! (<= rating max-rating) err-invalid-rating)
    (asserts! (is-none (map-get? peer-reviews { reviewer: tx-sender, student: student, course-id: course-id })) err-already-reviewed)
    (let (
      (new-total (+ (get total-rating-sum submission) rating))
      (new-count (+ (get review-count submission) u1))
      (reputation-level (/ (get review-reputation stats) u100))
      (multiplier (if (> reputation-level max-reputation-multiplier) max-reputation-multiplier reputation-level))
      (reward (* base-review-reward (if (< multiplier u1) u1 multiplier)))
    )
      (map-set peer-reviews
        { reviewer: tx-sender, student: student, course-id: course-id }
        { rating: rating, feedback-hash: feedback-hash, reviewed-at: stacks-block-height, helpfulness-score: u0 }
      )
      (map-set work-submissions
        { student: student, course-id: course-id }
        (merge submission { review-count: new-count, total-rating-sum: new-total, average-rating: (/ new-total new-count) })
      )
      (map-set reviewer-stats
        { reviewer: tx-sender }
        { total-reviews: (+ (get total-reviews stats) u1), total-earned: (+ (get total-earned stats) reward),
          review-reputation: (get review-reputation stats), last-review-block: stacks-block-height }
      )
      (var-set total-reviews (+ (var-get total-reviews) u1))
      (try! (ft-mint? review-token reward tx-sender))
      (ok reward)
    )
  )
)

(define-read-only (get-submission (student principal) (course-id uint))
  (map-get? work-submissions { student: student, course-id: course-id })
)

(define-read-only (get-review (reviewer principal) (student principal) (course-id uint))
  (map-get? peer-reviews { reviewer: reviewer, student: student, course-id: course-id })
)

(define-read-only (get-reviewer-stats (reviewer principal))
  (map-get? reviewer-stats { reviewer: reviewer })
)

(define-read-only (get-platform-review-stats)
  { total-reviews: (var-get total-reviews), base-reward: base-review-reward }
)
