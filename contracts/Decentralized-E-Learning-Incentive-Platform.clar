(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-not-enrolled (err u104))
(define-constant err-already-completed (err u105))
(define-constant err-invalid-score (err u106))
(define-constant err-course-not-active (err u107))

(define-fungible-token learn-token)

(define-map courses
  { course-id: uint }
  {
    title: (string-ascii 100),
    instructor: principal,
    completion-reward: uint,
    milestone-reward: uint,
    top-performer-reward: uint,
    total-milestones: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map enrollments
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    completed-milestones: uint,
    final-score: uint,
    is-completed: bool,
    completion-time: uint
  }
)

(define-map student-profiles
  { student: principal }
  {
    total-courses-completed: uint,
    total-tokens-earned: uint,
    reputation-score: uint,
    joined-at: uint
  }
)

(define-map course-leaderboard
  { course-id: uint, student: principal }
  {
    score: uint,
    completion-time: uint,
    rank: uint
  }
)

(define-data-var next-course-id uint u1)
(define-data-var total-students uint u0)
(define-data-var platform-fee-rate uint u5)

(define-public (create-course 
  (title (string-ascii 100))
  (completion-reward uint)
  (milestone-reward uint)
  (top-performer-reward uint)
  (total-milestones uint))
  (let ((course-id (var-get next-course-id)))
    (map-set courses
      { course-id: course-id }
      {
        title: title,
        instructor: tx-sender,
        completion-reward: completion-reward,
        milestone-reward: milestone-reward,
        top-performer-reward: top-performer-reward,
        total-milestones: total-milestones,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    (var-set next-course-id (+ course-id u1))
    (ok course-id)
  )
)

(define-public (enroll-in-course (course-id uint))
  (let ((course (unwrap! (map-get? courses { course-id: course-id }) err-not-found)))
    (asserts! (get is-active course) err-course-not-active)
    (asserts! (is-none (map-get? enrollments { student: tx-sender, course-id: course-id })) err-already-exists)
    
    (map-set enrollments
      { student: tx-sender, course-id: course-id }
      {
        enrolled-at: stacks-block-height,
        completed-milestones: u0,
        final-score: u0,
        is-completed: false,
        completion-time: u0
      }
    )
    
    (if (is-none (map-get? student-profiles { student: tx-sender }))
      (begin
        (map-set student-profiles
          { student: tx-sender }
          {
            total-courses-completed: u0,
            total-tokens-earned: u0,
            reputation-score: u100,
            joined-at: stacks-block-height
          }
        )
        (var-set total-students (+ (var-get total-students) u1))
      )
      true
    )
    (ok true)
  )
)

(define-public (complete-milestone (course-id uint))
  (let (
    (course (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    (enrollment (unwrap! (map-get? enrollments { student: tx-sender, course-id: course-id }) err-not-enrolled))
  )
    (asserts! (get is-active course) err-course-not-active)
    (asserts! (not (get is-completed enrollment)) err-already-completed)
    (asserts! (< (get completed-milestones enrollment) (get total-milestones course)) err-already-completed)
    
    (let ((new-milestones (+ (get completed-milestones enrollment) u1)))
      (map-set enrollments
        { student: tx-sender, course-id: course-id }
        (merge enrollment { completed-milestones: new-milestones })
      )
      
      (try! (ft-mint? learn-token (get milestone-reward course) tx-sender))
      (update-student-tokens (get milestone-reward course))
      (ok new-milestones)
    )
  )
)

(define-public (complete-course (course-id uint) (final-score uint))
  (let (
    (course (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    (enrollment (unwrap! (map-get? enrollments { student: tx-sender, course-id: course-id }) err-not-enrolled))
  )
    (asserts! (get is-active course) err-course-not-active)
    (asserts! (not (get is-completed enrollment)) err-already-completed)
    (asserts! (>= final-score u0) err-invalid-score)
    (asserts! (<= final-score u100) err-invalid-score)
    (asserts! (>= (get completed-milestones enrollment) (get total-milestones course)) err-not-enrolled)
    
    (map-set enrollments
      { student: tx-sender, course-id: course-id }
      (merge enrollment {
        final-score: final-score,
        is-completed: true,
        completion-time: stacks-block-height
      })
    )
    
    (map-set course-leaderboard
      { course-id: course-id, student: tx-sender }
      {
        score: final-score,
        completion-time: stacks-block-height,
        rank: u0
      }
    )
    
    (try! (ft-mint? learn-token (get completion-reward course) tx-sender))
    (update-student-tokens (get completion-reward course))
    (update-student-completion)
    
    (if (>= final-score u90)
      (begin
        (try! (ft-mint? learn-token (get top-performer-reward course) tx-sender))
        (update-student-tokens (get top-performer-reward course))
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (withdraw-tokens (amount uint))
  (let ((balance (ft-get-balance learn-token tx-sender)))
    (asserts! (>= balance amount) err-insufficient-balance)
    (ft-transfer? learn-token amount tx-sender contract-owner)
  )
)

(define-public (transfer-tokens (amount uint) (recipient principal))
  (ft-transfer? learn-token amount tx-sender recipient)
)

(define-public (deactivate-course (course-id uint))
  (let ((course (unwrap! (map-get? courses { course-id: course-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get instructor course)) err-owner-only)
    (map-set courses
      { course-id: course-id }
      (merge course { is-active: false })
    )
    (ok true)
  )
)

(define-public (mint-bonus-tokens (student principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-mint? learn-token amount student))
    (update-student-tokens-for-user student amount)
    (ok true)
  )
)

(define-private (update-student-tokens (amount uint))
  (let ((profile (default-to 
    { total-courses-completed: u0, total-tokens-earned: u0, reputation-score: u100, joined-at: stacks-block-height }
    (map-get? student-profiles { student: tx-sender }))))
    (map-set student-profiles
      { student: tx-sender }
      (merge profile { total-tokens-earned: (+ (get total-tokens-earned profile) amount) })
    )
  )
)

(define-private (update-student-tokens-for-user (student principal) (amount uint))
  (let ((profile (default-to 
    { total-courses-completed: u0, total-tokens-earned: u0, reputation-score: u100, joined-at: stacks-block-height }
    (map-get? student-profiles { student: student }))))
    (map-set student-profiles
      { student: student }
      (merge profile { total-tokens-earned: (+ (get total-tokens-earned profile) amount) })
    )
  )
)

(define-private (update-student-completion)
  (let ((profile (default-to 
    { total-courses-completed: u0, total-tokens-earned: u0, reputation-score: u100, joined-at: stacks-block-height }
    (map-get? student-profiles { student: tx-sender }))))
    (map-set student-profiles
      { student: tx-sender }
      (merge profile { 
        total-courses-completed: (+ (get total-courses-completed profile) u1),
        reputation-score: (+ (get reputation-score profile) u10)
      })
    )
  )
)

(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-enrollment (student principal) (course-id uint))
  (map-get? enrollments { student: student, course-id: course-id })
)

(define-read-only (get-student-profile (student principal))
  (map-get? student-profiles { student: student })
)

(define-read-only (get-leaderboard-entry (course-id uint) (student principal))
  (map-get? course-leaderboard { course-id: course-id, student: student })
)

(define-read-only (get-token-balance (user principal))
  (ft-get-balance learn-token user)
)

(define-read-only (get-total-supply)
  (ft-get-supply learn-token)
)

(define-read-only (get-platform-stats)
  {
    total-students: (var-get total-students),
    total-courses: (- (var-get next-course-id) u1),
    total-token-supply: (ft-get-supply learn-token)
  }
)
