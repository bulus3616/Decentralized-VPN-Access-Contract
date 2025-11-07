(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u106))
(define-constant err-unauthorized (err u104))
(define-constant err-already-exists (err u102))
(define-constant err-expired (err u105))

(define-constant subscription-monthly u4320)
(define-constant subscription-quarterly u12960)
(define-constant subscription-yearly u51840)

(define-map node-subscription-pricing
  { node-id: principal }
  {
    monthly-price: uint,
    quarterly-price: uint,
    yearly-price: uint,
    is-enabled: bool
  }
)

(define-map user-subscriptions
  { user: principal, node-id: principal }
  {
    tier: uint,
    next-renewal: uint,
    total-paid: uint,
    is-active: bool,
    started-at: uint
  }
)

(define-public (enable-subscriptions (monthly uint) (quarterly uint) (yearly uint))
  (begin
    (asserts! (and (> monthly u0) (> quarterly u0) (> yearly u0)) err-invalid-amount)
    (map-set node-subscription-pricing
      { node-id: tx-sender }
      {
        monthly-price: monthly,
        quarterly-price: quarterly,
        yearly-price: yearly,
        is-enabled: true
      }
    )
    (ok true)
  )
)

(define-public (subscribe-to-node (node-id principal) (tier uint))
  (let (
    (pricing (unwrap! (map-get? node-subscription-pricing { node-id: node-id }) err-not-found))
    (price (if (is-eq tier u1)
              (get monthly-price pricing)
              (if (is-eq tier u2)
                (get quarterly-price pricing)
                (get yearly-price pricing))))
    (duration (if (is-eq tier u1)
                 subscription-monthly
                 (if (is-eq tier u2)
                   subscription-quarterly
                   subscription-yearly)))
    (renewal-block (+ stacks-block-height duration))
  )
    (asserts! (get is-enabled pricing) err-unauthorized)
    (asserts! (and (>= tier u1) (<= tier u3)) err-invalid-amount)
    (asserts! (is-none (map-get? user-subscriptions { user: tx-sender, node-id: node-id })) err-already-exists)
    (try! (stx-transfer? price tx-sender node-id))
    (map-set user-subscriptions
      { user: tx-sender, node-id: node-id }
      {
        tier: tier,
        next-renewal: renewal-block,
        total-paid: price,
        is-active: true,
        started-at: stacks-block-height
      }
    )
    (ok { renewal-block: renewal-block, price-paid: price })
  )
)

(define-public (cancel-subscription (node-id principal))
  (let (
    (subscription (unwrap! (map-get? user-subscriptions { user: tx-sender, node-id: node-id }) err-not-found))
  )
    (map-set user-subscriptions
      { user: tx-sender, node-id: node-id }
      (merge subscription { is-active: false })
    )
    (ok true)
  )
)

(define-read-only (get-subscription (user principal) (node-id principal))
  (map-get? user-subscriptions { user: user, node-id: node-id })
)

(define-read-only (check-subscription-status (user principal) (node-id principal))
  (let (
    (subscription (map-get? user-subscriptions { user: user, node-id: node-id }))
  )
    (match subscription
      sub
      (ok {
        is-valid: (and (get is-active sub) (> (get next-renewal sub) stacks-block-height)),
        blocks-until-renewal: (if (> (get next-renewal sub) stacks-block-height)
                                (- (get next-renewal sub) stacks-block-height)
                                u0)
      })
      err-not-found
    )
  )
)

(define-read-only (get-node-pricing (node-id principal))
  (map-get? node-subscription-pricing { node-id: node-id })
)
