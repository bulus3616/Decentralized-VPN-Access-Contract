(define-constant err-invalid-code (err u201))
(define-constant err-self-referral (err u202))
(define-constant err-owner-only (err u100))
(define-constant err-invalid-amount (err u106))
(define-constant contract-owner tx-sender)

(define-data-var commission-rate uint u10)
(define-data-var total-referrals-count uint u0)

(define-map referral-codes
  { code: (string-ascii 20) }
  { referrer: principal, created-at: uint, is-active: bool }
)

(define-map user-referral-stats
  { user: principal }
  { 
    total-earned: uint,
    successful-referrals: uint,
    pending-withdrawal: uint,
    referral-code: (string-ascii 20)
  }
)

(define-map referee-records
  { referee: principal }
  { referrer: principal, joined-at: uint }
)

(define-public (generate-referral-code (code (string-ascii 20)))
  (let (
    (existing-code (map-get? referral-codes { code: code }))
    (user-stats (default-to 
      { total-earned: u0, successful-referrals: u0, pending-withdrawal: u0, referral-code: "" }
      (map-get? user-referral-stats { user: tx-sender })))
  )
    (asserts! (is-none existing-code) err-invalid-code)
    (map-set referral-codes
      { code: code }
      { referrer: tx-sender, created-at: stacks-block-height, is-active: true }
    )
    (map-set user-referral-stats
      { user: tx-sender }
      (merge user-stats { referral-code: code })
    )
    (ok code)
  )
)

(define-public (register-with-referral (referral-code (string-ascii 20)))
  (let (
    (code-data (unwrap! (map-get? referral-codes { code: referral-code }) err-invalid-code))
    (referrer (get referrer code-data))
  )
    (asserts! (not (is-eq tx-sender referrer)) err-self-referral)
    (asserts! (get is-active code-data) err-invalid-code)
    (asserts! (is-none (map-get? referee-records { referee: tx-sender })) err-invalid-code)
    
    (map-set referee-records
      { referee: tx-sender }
      { referrer: referrer, joined-at: stacks-block-height }
    )
    
    (var-set total-referrals-count (+ (var-get total-referrals-count) u1))
    (ok referrer)
  )
)

(define-public (process-referral-commission (referee principal) (purchase-amount uint))
  (let (
    (referee-record (map-get? referee-records { referee: referee }))
  )
    (match referee-record
      record
      (let (
        (referrer (get referrer record))
        (commission (/ (* purchase-amount (var-get commission-rate)) u100))
        (referrer-stats (default-to 
          { total-earned: u0, successful-referrals: u0, pending-withdrawal: u0, referral-code: "" }
          (map-get? user-referral-stats { user: referrer })))
      )
        (map-set user-referral-stats
          { user: referrer }
          (merge referrer-stats {
            total-earned: (+ (get total-earned referrer-stats) commission),
            pending-withdrawal: (+ (get pending-withdrawal referrer-stats) commission),
            successful-referrals: (+ (get successful-referrals referrer-stats) u1)
          })
        )
        (ok commission)
      )
      (ok u0)
    )
  )
)

(define-public (withdraw-referral-earnings)
  (let (
    (user-stats (unwrap! (map-get? user-referral-stats { user: tx-sender }) err-invalid-code))
    (withdrawal-amount (get pending-withdrawal user-stats))
  )
    (asserts! (> withdrawal-amount u0) err-invalid-amount)
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    (map-set user-referral-stats
      { user: tx-sender }
      (merge user-stats { pending-withdrawal: u0 })
    )
    (ok withdrawal-amount)
  )
)

(define-public (set-commission-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u50) err-invalid-amount)
    (var-set commission-rate new-rate)
    (ok true)
  )
)

(define-read-only (get-referral-stats (user principal))
  (map-get? user-referral-stats { user: user })
)

(define-read-only (get-referee-info (referee principal))
  (map-get? referee-records { referee: referee })
)

(define-read-only (get-referral-code-info (code (string-ascii 20)))
  (map-get? referral-codes { code: code })
)

(define-read-only (get-commission-rate)
  (var-get commission-rate)
)