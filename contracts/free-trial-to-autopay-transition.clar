;; title: free-trial-to-autopay-transition
;; version: 1.0.0
;; summary: Tracks the silent conversion from free trials to paid autopay subscriptions
;; description: Monitors streaming service trial periods and their conversion to billing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-trial-expired (err u105))
(define-constant err-already-converted (err u106))
(define-constant err-invalid-date (err u107))

;; Data Variables
(define-data-var subscription-counter uint u0)
(define-data-var total-conversions uint u0)
(define-data-var total-active-trials uint u0)

;; Data Maps
(define-map subscriptions
  { subscription-id: uint }
  {
    user: principal,
    service-name: (string-ascii 50),
    provider: (string-ascii 50),
    trial-start-date: uint,
    trial-end-date: uint,
    monthly-fee: uint,
    converted-to-paid: bool,
    conversion-date: (optional uint),
    notification-enabled: bool,
    auto-renew: bool,
    created-at: uint
  }
)

(define-map user-subscriptions
  { user: principal }
  { subscription-ids: (list 100 uint) }
)

(define-map service-statistics
  { service-name: (string-ascii 50) }
  {
    total-trials: uint,
    total-conversions: uint,
    conversion-rate: uint
  }
)

;; Private Functions

(define-private (calculate-conversion-rate (trials uint) (conversions uint))
  (if (is-eq trials u0)
    u0
    (/ (* conversions u100) trials)
  )
)

(define-private (is-trial-active (trial-end uint))
  (> trial-end stacks-block-height)
)

(define-private (update-service-stats (service (string-ascii 50)) (is-conversion bool))
  (let (
    (current-stats (default-to 
      { total-trials: u0, total-conversions: u0, conversion-rate: u0 }
      (map-get? service-statistics { service-name: service })
    ))
  )
    (let (
      (new-trials (if is-conversion (get total-trials current-stats) (+ (get total-trials current-stats) u1)))
      (new-conversions (if is-conversion (+ (get total-conversions current-stats) u1) (get total-conversions current-stats)))
    )
      (map-set service-statistics
        { service-name: service }
        {
          total-trials: new-trials,
          total-conversions: new-conversions,
          conversion-rate: (calculate-conversion-rate new-trials new-conversions)
        }
      )
    )
  )
)

;; Read-Only Functions

(define-read-only (get-subscription (subscription-id uint))
  (ok (map-get? subscriptions { subscription-id: subscription-id }))
)

(define-read-only (get-user-subscriptions (user principal))
  (ok (default-to 
    { subscription-ids: (list) }
    (map-get? user-subscriptions { user: user })
  ))
)

(define-read-only (get-service-statistics (service (string-ascii 50)))
  (ok (map-get? service-statistics { service-name: service }))
)

(define-read-only (get-total-conversions)
  (ok (var-get total-conversions))
)

(define-read-only (get-total-active-trials)
  (ok (var-get total-active-trials))
)

(define-read-only (get-subscription-counter)
  (ok (var-get subscription-counter))
)

(define-read-only (is-subscription-converted (subscription-id uint))
  (match (map-get? subscriptions { subscription-id: subscription-id })
    subscription (ok (get converted-to-paid subscription))
    (err err-not-found)
  )
)

;; Public Functions

(define-public (register-trial 
  (service-name (string-ascii 50))
  (provider (string-ascii 50))
  (trial-duration uint)
  (monthly-fee uint)
  (notification-enabled bool)
)
  (let (
    (subscription-id (+ (var-get subscription-counter) u1))
    (trial-start stacks-block-height)
    (trial-end (+ stacks-block-height trial-duration))
    (user-subs (default-to 
      { subscription-ids: (list) }
      (map-get? user-subscriptions { user: tx-sender })
    ))
  )
    (asserts! (> monthly-fee u0) err-invalid-amount)
    (asserts! (> trial-duration u0) err-invalid-date)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        user: tx-sender,
        service-name: service-name,
        provider: provider,
        trial-start-date: trial-start,
        trial-end-date: trial-end,
        monthly-fee: monthly-fee,
        converted-to-paid: false,
        conversion-date: none,
        notification-enabled: notification-enabled,
        auto-renew: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-subscriptions
      { user: tx-sender }
      { subscription-ids: (unwrap-panic (as-max-len? (append (get subscription-ids user-subs) subscription-id) u100)) }
    )
    
    (update-service-stats service-name false)
    (var-set subscription-counter subscription-id)
    (var-set total-active-trials (+ (var-get total-active-trials) u1))
    
    (ok subscription-id)
  )
)

(define-public (convert-to-paid (subscription-id uint))
  (let (
    (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
  )
    (asserts! (is-eq (get user subscription) tx-sender) err-unauthorized)
    (asserts! (not (get converted-to-paid subscription)) err-already-converted)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription {
        converted-to-paid: true,
        conversion-date: (some stacks-block-height)
      })
    )
    
    (update-service-stats (get service-name subscription) true)
    (var-set total-conversions (+ (var-get total-conversions) u1))
    (var-set total-active-trials (- (var-get total-active-trials) u1))
    
    (ok true)
  )
)

(define-public (update-notification-preference (subscription-id uint) (enabled bool))
  (let (
    (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
  )
    (asserts! (is-eq (get user subscription) tx-sender) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { notification-enabled: enabled })
    )
    
    (ok true)
  )
)

(define-public (update-auto-renew (subscription-id uint) (auto-renew bool))
  (let (
    (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
  )
    (asserts! (is-eq (get user subscription) tx-sender) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { auto-renew: auto-renew })
    )
    
    (ok true)
  )
)

