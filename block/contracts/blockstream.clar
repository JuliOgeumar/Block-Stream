;; Block-Stream Subscriptions
;; Prepaid, block-interval subscription accounting (no auto-pull of funds; no transfers)

;; Errors
(define-constant ERR_UNAUTHORIZED (err u500))
(define-constant ERR_INVALID (err u501))
(define-constant ERR_NOT_FOUND (err u502))
(define-constant ERR_STATUS (err u503))

(define-constant ADMIN tx-sender)

(define-data-var next-plan-id uint u1)
(define-data-var next-subscription-id uint u1)

(define-map plans
  { plan-id: uint }
  {
    merchant: principal,
    name: (string-ascii 80),
    price-per-interval: uint,
    interval-blocks: uint,
    active: bool,
    created-at: uint
  }
)

(define-map subscriptions
  { subscription-id: uint }
  {
    plan-id: uint,
    subscriber: principal,
    start-block: uint,
    prepaid-balance: uint,
    last-claim-block: uint,
    status: uint ;; 1=active, 2=canceled
  }
)

;; Validation
(define-private (is-valid-principal (p principal)) (not (is-eq p 'SP000000000000000000002Q6VF78)))
(define-private (len-ok (s (string-ascii 80)) (m uint)) (and (> (len s) u0) (<= (len s) m)))
(define-private (is-valid-plan-id (id uint)) (and (> id u0) (< id (var-get next-plan-id))))
(define-private (is-valid-sub-id (id uint)) (and (> id u0) (< id (var-get next-subscription-id))))

;; Create plan
(define-public (create-plan (name (string-ascii 80)) (price-per-interval uint) (interval-blocks uint))
  (let ((pid (var-get next-plan-id)))
    (asserts! (is-valid-principal tx-sender) ERR_INVALID)
    (asserts! (len-ok name u80) ERR_INVALID)
    (asserts! (> price-per-interval u0) ERR_INVALID)
    (asserts! (>= interval-blocks u10) ERR_INVALID) ;; minimal interval to avoid dust
    (map-set plans { plan-id: pid }
      {
        merchant: tx-sender,
        name: name,
        price-per-interval: price-per-interval,
        interval-blocks: interval-blocks,
        active: true,
        created-at: stacks-block-height
      })
    (var-set next-plan-id (+ pid u1))
    (ok pid)
  )
)

;; Start subscription with prepayment
(define-public (start-subscription (plan-id uint) (prepaid-amount uint))
  (let ((pid (begin (asserts! (is-valid-plan-id plan-id) ERR_NOT_FOUND) plan-id))
        (sid (var-get next-subscription-id))
        (p (unwrap! (map-get? plans { plan-id: plan-id }) ERR_NOT_FOUND)))
    (asserts! (get active p) ERR_STATUS)
    (asserts! (>= prepaid-amount (get price-per-interval p)) ERR_INVALID)
    (map-set subscriptions { subscription-id: sid }
      {
        plan-id: pid,
        subscriber: tx-sender,
        start-block: stacks-block-height,
        prepaid-balance: prepaid-amount,
        last-claim-block: stacks-block-height,
        status: u1
      })
    (var-set next-subscription-id (+ sid u1))
    (ok sid)
  )
)

;; Merchant claim accrued amount (bounded by prepaid balance)
(define-public (claim (subscription-id uint))
  (let ((sid (begin (asserts! (is-valid-sub-id subscription-id) ERR_NOT_FOUND) subscription-id))
        (s (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) ERR_NOT_FOUND))
        (p (unwrap! (map-get? plans { plan-id: (get plan-id s) }) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get merchant p)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status s) u1) ERR_STATUS)
    (let (
          (elapsed (if (> stacks-block-height (get last-claim-block s))
                       (- stacks-block-height (get last-claim-block s))
                       u0))
          (intervals (/ elapsed (get interval-blocks p)))
          (due (* intervals (get price-per-interval p)))
          (payable (if (> due (get prepaid-balance s)) (get prepaid-balance s) due))
        )
      (map-set subscriptions { subscription-id: sid }
        (merge s { prepaid-balance: (- (get prepaid-balance s) payable), last-claim-block: stacks-block-height }))
      (ok payable)
    )
  )
)

;; Cancel
(define-public (cancel (subscription-id uint))
  (let ((sid (begin (asserts! (is-valid-sub-id subscription-id) ERR_NOT_FOUND) subscription-id))
        (s (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) ERR_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get subscriber s))
                  (is-eq tx-sender (get merchant (unwrap! (map-get? plans { plan-id: (get plan-id s) }) ERR_NOT_FOUND))))
              ERR_UNAUTHORIZED)
    (ok (map-set subscriptions { subscription-id: sid } (merge s { status: u2 })))
  )
)

;; RO
(define-read-only (get-plan (plan-id uint))
  (map-get? plans { plan-id: plan-id })
)

(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions { subscription-id: subscription-id })
)
