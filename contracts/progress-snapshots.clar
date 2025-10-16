(define-constant err-snapshot-exists (err u501))
(define-constant err-snapshot-not-found (err u502))
(define-constant err-invalid-interval (err u503))
(define-constant err-too-soon (err u504))

(define-constant min-snapshot-interval u1440)
(define-constant snapshot-token-reward u75)

(define-fungible-token progress-token)

(define-map student-snapshots
  { student: principal, snapshot-id: uint }
  {
    courses-completed: uint,
    total-tokens-earned: uint,
    reputation-score: uint,
    snapshot-block: uint,
    snapshot-hash: (buff 32)
  }
)

(define-map snapshot-metadata
  { student: principal }
  {
    snapshot-count: uint,
    last-snapshot-block: uint,
    total-snapshots-value: uint
  }
)

(define-data-var total-snapshots uint u0)

(define-public (create-progress-snapshot
  (courses-completed uint)
  (total-tokens-earned uint)
  (reputation-score uint))
  (let (
    (metadata (default-to
      { snapshot-count: u0, last-snapshot-block: u0, total-snapshots-value: u0 }
      (map-get? snapshot-metadata { student: tx-sender })))
    (next-snapshot-id (+ (get snapshot-count metadata) u1))
    (blocks-since-last (- stacks-block-height (get last-snapshot-block metadata)))
  )
    (asserts! (or (is-eq (get snapshot-count metadata) u0) (>= blocks-since-last min-snapshot-interval)) err-too-soon)
    (let (
      (snapshot-data (concat
        (unwrap-panic (to-consensus-buff? tx-sender))
        (concat
          (unwrap-panic (to-consensus-buff? courses-completed))
          (unwrap-panic (to-consensus-buff? stacks-block-height)))))
      (snapshot-hash (sha256 snapshot-data))
    )
      (map-set student-snapshots
        { student: tx-sender, snapshot-id: next-snapshot-id }
        {
          courses-completed: courses-completed,
          total-tokens-earned: total-tokens-earned,
          reputation-score: reputation-score,
          snapshot-block: stacks-block-height,
          snapshot-hash: snapshot-hash
        }
      )
      (map-set snapshot-metadata
        { student: tx-sender }
        {
          snapshot-count: next-snapshot-id,
          last-snapshot-block: stacks-block-height,
          total-snapshots-value: (+ (get total-snapshots-value metadata) total-tokens-earned)
        }
      )
      (var-set total-snapshots (+ (var-get total-snapshots) u1))
      (try! (ft-mint? progress-token snapshot-token-reward tx-sender))
      (ok next-snapshot-id)
    )
  )
)

(define-read-only (get-snapshot (student principal) (snapshot-id uint))
  (map-get? student-snapshots { student: student, snapshot-id: snapshot-id })
)

(define-read-only (get-snapshot-metadata (student principal))
  (map-get? snapshot-metadata { student: student })
)

(define-read-only (verify-snapshot-hash (student principal) (snapshot-id uint))
  (match (get-snapshot student snapshot-id)
    some-snapshot (get snapshot-hash some-snapshot)
    0x00
  )
)

(define-read-only (get-total-snapshots)
  (var-get total-snapshots)
)
