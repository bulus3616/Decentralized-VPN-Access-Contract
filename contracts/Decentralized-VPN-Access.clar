(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-amount (err u106))

(define-data-var min-access-fee uint u1000000)
(define-data-var max-access-duration uint u144)

(define-map vpn-nodes
  { node-id: principal }
  {
    endpoint: (string-ascii 256),
    price-per-block: uint,
    reputation-score: uint,
    total-earnings: uint,
    is-active: bool,
    registered-at: uint
  }
)

(define-map user-access
  { user: principal, node-id: principal }
  {
    expires-at: uint,
    paid-amount: uint,
    access-key: (buff 32),
    purchased-at: uint
  }
)

(define-map node-earnings
  { node-id: principal }
  { pending-withdrawal: uint }
)

(define-public (register-node (endpoint (string-ascii 256)) (price-per-block uint))
  (let ((node-data (map-get? vpn-nodes { node-id: tx-sender })))
    (asserts! (is-none node-data) err-already-exists)
    (asserts! (> price-per-block u0) err-invalid-amount)
    (map-set vpn-nodes
      { node-id: tx-sender }
      {
        endpoint: endpoint,
        price-per-block: price-per-block,
        reputation-score: u50,
        total-earnings: u0,
        is-active: true,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (update-node-status (is-active bool))
  (let ((node-data (unwrap! (map-get? vpn-nodes { node-id: tx-sender }) err-not-found)))
    (map-set vpn-nodes
      { node-id: tx-sender }
      (merge node-data { is-active: is-active })
    )
    (ok true)
  )
)

(define-public (purchase-access (node-id principal) (duration-blocks uint))
  (let (
    (node-data (unwrap! (map-get? vpn-nodes { node-id: node-id }) err-not-found))
    (total-cost (* (get price-per-block node-data) duration-blocks))
    (access-key (unwrap-panic (as-max-len? (concat (unwrap-panic (to-consensus-buff? tx-sender)) (unwrap-panic (to-consensus-buff? stacks-block-height))) u32)))
    (expires-at (+ stacks-block-height duration-blocks))
  )
    (asserts! (get is-active node-data) err-unauthorized)
    (asserts! (<= duration-blocks (var-get max-access-duration)) err-invalid-amount)
    (asserts! (>= total-cost (var-get min-access-fee)) err-insufficient-funds)
    
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    (map-set user-access
      { user: tx-sender, node-id: node-id }
      {
        expires-at: expires-at,
        paid-amount: total-cost,
        access-key: access-key,
        purchased-at: stacks-block-height
      }
    )
    
    (map-set node-earnings
      { node-id: node-id }
      { pending-withdrawal: (+ (default-to u0 (get pending-withdrawal (map-get? node-earnings { node-id: node-id }))) total-cost) }
    )
    
    (ok { access-key: access-key, expires-at: expires-at })
  )
)

(define-public (verify-access (user principal) (node-id principal))
  (let ((access-data (map-get? user-access { user: user, node-id: node-id })))
    (match access-data
      some-access
      (if (> (get expires-at some-access) stacks-block-height)
        (ok (get access-key some-access))
        err-expired
      )
      err-not-found
    )
  )
)

(define-public (withdraw-earnings)
  (let (
    (node-data (unwrap! (map-get? vpn-nodes { node-id: tx-sender }) err-not-found))
    (earnings-data (unwrap! (map-get? node-earnings { node-id: tx-sender }) err-not-found))
    (withdrawal-amount (get pending-withdrawal earnings-data))
  )
    (asserts! (> withdrawal-amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    (map-set node-earnings
      { node-id: tx-sender }
      { pending-withdrawal: u0 }
    )
    
    (map-set vpn-nodes
      { node-id: tx-sender }
      (merge node-data { total-earnings: (+ (get total-earnings node-data) withdrawal-amount) })
    )
    
    (ok withdrawal-amount)
  )
)

(define-public (rate-node (node-id principal) (rating uint))
  (let ((node-data (unwrap! (map-get? vpn-nodes { node-id: node-id }) err-not-found)))
    (asserts! (and (>= rating u1) (<= rating u100)) err-invalid-amount)
    (asserts! (is-some (map-get? user-access { user: tx-sender, node-id: node-id })) err-unauthorized)
    
    (map-set vpn-nodes
      { node-id: node-id }
      (merge node-data { reputation-score: (/ (+ (* (get reputation-score node-data) u9) rating) u10) })
    )
    (ok true)
  )
)

(define-public (set-min-access-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-access-fee new-fee)
    (ok true)
  )
)

(define-public (set-max-access-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set max-access-duration new-duration)
    (ok true)
  )
)

(define-read-only (get-node-info (node-id principal))
  (map-get? vpn-nodes { node-id: node-id })
)

(define-read-only (get-user-access (user principal) (node-id principal))
  (map-get? user-access { user: user, node-id: node-id })
)

(define-read-only (get-node-earnings (node-id principal))
  (map-get? node-earnings { node-id: node-id })
)

(define-read-only (get-contract-settings)
  {
    min-access-fee: (var-get min-access-fee),
    max-access-duration: (var-get max-access-duration),
    contract-owner: contract-owner
  }
)

(define-read-only (check-access-validity (user principal) (node-id principal))
  (let ((access-data (map-get? user-access { user: user, node-id: node-id })))
    (match access-data
      some-access
      (ok {
        is-valid: (> (get expires-at some-access) stacks-block-height),
        expires-at: (get expires-at some-access),
        blocks-remaining: (if (> (get expires-at some-access) stacks-block-height)
                            (- (get expires-at some-access) stacks-block-height)
                            u0)
      })
      err-not-found
    )
  )
)
