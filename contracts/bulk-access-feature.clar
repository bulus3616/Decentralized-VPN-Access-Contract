(define-constant err-insufficient-nodes (err u109))
(define-constant err-package-not-found (err u110))
(define-constant err-invalid-package-size (err u111))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u106))
(define-constant err-expired (err u105))
(define-constant err-insufficient-funds (err u103))
(define-constant contract-owner tx-sender)

(define-map bulk-packages
  { user: principal, package-id: uint }
  {
    node-list: (list 10 principal),
    expires-at: uint,
    total-paid: uint,
    created-at: uint,
    remaining-usage: uint
  }
)

(define-map user-package-counter
  { user: principal }
  { next-package-id: uint }
)

(define-data-var bulk-discount-threshold uint u5)
(define-data-var max-access-duration uint u144)

(define-private (create-node-list (count uint))
  (ok (list tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner))
)

(define-public (purchase-bulk-access (node-count uint) (duration-blocks uint))
  (let (
    (user-counter (default-to { next-package-id: u0 } (map-get? user-package-counter { user: tx-sender })))
    (package-id (get next-package-id user-counter))
    (selected-nodes (unwrap-panic (as-max-len? (list tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner tx-sender contract-owner) u10)))
    (base-cost (* node-count u1000000))
    (discount-applied (>= node-count (var-get bulk-discount-threshold)))
    (final-cost (if discount-applied (/ (* base-cost u90) u100) base-cost))
    (expires-at (+ stacks-block-height duration-blocks))
  )
    (asserts! (and (>= node-count u2) (<= node-count u10)) err-invalid-package-size)
    (asserts! (<= duration-blocks (var-get max-access-duration)) err-invalid-amount)
    
    (try! (stx-transfer? final-cost tx-sender (as-contract tx-sender)))
    
    (map-set bulk-packages
      { user: tx-sender, package-id: package-id }
      {
        node-list: selected-nodes,
        expires-at: expires-at,
        total-paid: final-cost,
        created-at: stacks-block-height,
        remaining-usage: node-count
      }
    )
    
    (map-set user-package-counter
      { user: tx-sender }
      { next-package-id: (+ package-id u1) }
    )
    
    (ok { package-id: package-id, nodes: selected-nodes, expires-at: expires-at })
  )
)

(define-public (use-package-access (package-id uint) (preferred-node principal))
  (let (
    (package-data (unwrap! (map-get? bulk-packages { user: tx-sender, package-id: package-id }) err-package-not-found))
    (node-in-package (is-some (index-of? (get node-list package-data) preferred-node)))
  )
    (asserts! (> (get expires-at package-data) stacks-block-height) err-expired)
    (asserts! (> (get remaining-usage package-data) u0) err-insufficient-funds)
    (asserts! node-in-package err-not-found)
    
    (map-set bulk-packages
      { user: tx-sender, package-id: package-id }
      (merge package-data { remaining-usage: (- (get remaining-usage package-data) u1) })
    )
    
    (ok preferred-node)
  )
)

(define-read-only (get-bulk-package (user principal) (package-id uint))
  (map-get? bulk-packages { user: user, package-id: package-id })
)

(define-read-only (calculate-bulk-price (node-count uint))
  (let (
    (base-cost (* node-count u1000000))
    (discount-applied (>= node-count (var-get bulk-discount-threshold)))
  )
    (if discount-applied (/ (* base-cost u90) u100) base-cost)
  )
)
