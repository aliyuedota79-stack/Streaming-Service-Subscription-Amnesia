;; title: cancel-intention-execution-gap
;; version: 1.0.0
;; summary: Measures the lag between cancellation intention and actual execution
;; description: Tracks behavioral patterns in subscription cancellation decisions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-timestamp (err u204))
(define-constant err-already-cancelled (err u205))
(define-constant err-no-intention (err u206))
(define-constant err-intention-exists (err u207))

;; Data Variables
(define-data-var cancellation-counter uint u0)
(define-data-var total-executed-cancellations uint u0)
(define-data-var total-pending-intentions uint u0)
(define-data-var average-gap-duration uint u0)

;; Data Maps
(define-map cancellation-records
  { record-id: uint }
  {
    user: principal,
    service-name: (string-ascii 50),
    provider: (string-ascii 50),
    subscription-start-date: uint,
    intention-timestamp: uint,
    execution-timestamp: (optional uint),
    gap-duration: (optional uint),
    reason: (string-ascii 100),
    reminder-count: uint,
    is-executed: bool,
    created-at: uint
  }
)

(define-map user-cancellation-records
  { user: principal }
  { record-ids: (list 100 uint) }
)

(define-map service-cancellation-stats
  { service-name: (string-ascii 50) }
  {
    total-intentions: uint,
    total-executions: uint,
    execution-rate: uint,
    average-gap: uint
  }
)

(define-map reminder-settings
  { user: principal, record-id: uint }
  {
    reminder-enabled: bool,
    reminder-frequency: uint,
    last-reminder: uint
  }
)

;; Private Functions

(define-private (calculate-gap (intention-time uint) (execution-time uint))
  (if (>= execution-time intention-time)
    (- execution-time intention-time)
    u0
  )
)

(define-private (calculate-execution-rate (intentions uint) (executions uint))
  (if (is-eq intentions u0)
    u0
    (/ (* executions u100) intentions)
  )
)

(define-private (update-service-cancellation-stats 
  (service (string-ascii 50)) 
  (is-execution bool) 
  (gap-duration uint)
)
  (let (
    (current-stats (default-to 
      { total-intentions: u0, total-executions: u0, execution-rate: u0, average-gap: u0 }
      (map-get? service-cancellation-stats { service-name: service })
    ))
  )
    (let (
      (new-intentions (if is-execution (get total-intentions current-stats) (+ (get total-intentions current-stats) u1)))
      (new-executions (if is-execution (+ (get total-executions current-stats) u1) (get total-executions current-stats)))
      (new-average (if is-execution 
        (/ (+ (* (get average-gap current-stats) (get total-executions current-stats)) gap-duration) new-executions)
        (get average-gap current-stats)
      ))
    )
      (map-set service-cancellation-stats
        { service-name: service }
        {
          total-intentions: new-intentions,
          total-executions: new-executions,
          execution-rate: (calculate-execution-rate new-intentions new-executions),
          average-gap: new-average
        }
      )
    )
  )
)

(define-private (calculate-average-gap-overall)
  (let (
    (total-executed (var-get total-executed-cancellations))
    (current-avg (var-get average-gap-duration))
  )
    (if (is-eq total-executed u0)
      u0
      current-avg
    )
  )
)

;; Read-Only Functions

(define-read-only (get-cancellation-record (record-id uint))
  (ok (map-get? cancellation-records { record-id: record-id }))
)

(define-read-only (get-user-cancellation-records (user principal))
  (ok (default-to 
    { record-ids: (list) }
    (map-get? user-cancellation-records { user: user })
  ))
)

(define-read-only (get-service-cancellation-stats (service (string-ascii 50)))
  (ok (map-get? service-cancellation-stats { service-name: service }))
)

(define-read-only (get-reminder-settings (user principal) (record-id uint))
  (ok (map-get? reminder-settings { user: user, record-id: record-id }))
)

(define-read-only (get-total-executed-cancellations)
  (ok (var-get total-executed-cancellations))
)

(define-read-only (get-total-pending-intentions)
  (ok (var-get total-pending-intentions))
)

(define-read-only (get-average-gap-duration)
  (ok (var-get average-gap-duration))
)

(define-read-only (is-cancellation-executed (record-id uint))
  (match (map-get? cancellation-records { record-id: record-id })
    record (ok (get is-executed record))
    (err err-not-found)
  )
)

(define-read-only (get-gap-duration (record-id uint))
  (match (map-get? cancellation-records { record-id: record-id })
    record (ok (get gap-duration record))
    (err err-not-found)
  )
)

;; Public Functions

(define-public (record-cancellation-intention
  (service-name (string-ascii 50))
  (provider (string-ascii 50))
  (subscription-start-date uint)
  (reason (string-ascii 100))
)
  (let (
    (record-id (+ (var-get cancellation-counter) u1))
    (user-records (default-to 
      { record-ids: (list) }
      (map-get? user-cancellation-records { user: tx-sender })
    ))
  )
    (asserts! (> subscription-start-date u0) err-invalid-timestamp)
    
    (map-set cancellation-records
      { record-id: record-id }
      {
        user: tx-sender,
        service-name: service-name,
        provider: provider,
        subscription-start-date: subscription-start-date,
        intention-timestamp: stacks-block-height,
        execution-timestamp: none,
        gap-duration: none,
        reason: reason,
        reminder-count: u0,
        is-executed: false,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-cancellation-records
      { user: tx-sender }
      { record-ids: (unwrap-panic (as-max-len? (append (get record-ids user-records) record-id) u100)) }
    )
    
    (update-service-cancellation-stats service-name false u0)
    (var-set cancellation-counter record-id)
    (var-set total-pending-intentions (+ (var-get total-pending-intentions) u1))
    
    (ok record-id)
  )
)

(define-public (execute-cancellation (record-id uint))
  (let (
    (record (unwrap! (map-get? cancellation-records { record-id: record-id }) err-not-found))
    (gap (calculate-gap (get intention-timestamp record) stacks-block-height))
  )
    (asserts! (is-eq (get user record) tx-sender) err-unauthorized)
    (asserts! (not (get is-executed record)) err-already-cancelled)
    
    (map-set cancellation-records
      { record-id: record-id }
      (merge record {
        execution-timestamp: (some stacks-block-height),
        gap-duration: (some gap),
        is-executed: true
      })
    )
    
    (update-service-cancellation-stats (get service-name record) true gap)
    
    (let (
      (total-exec (var-get total-executed-cancellations))
      (current-avg (var-get average-gap-duration))
      (new-avg (/ (+ (* current-avg total-exec) gap) (+ total-exec u1)))
    )
      (var-set total-executed-cancellations (+ total-exec u1))
      (var-set average-gap-duration new-avg)
      (var-set total-pending-intentions (- (var-get total-pending-intentions) u1))
    )
    
    (ok gap)
  )
)

(define-public (configure-reminder 
  (record-id uint) 
  (enabled bool) 
  (frequency uint)
)
  (let (
    (record (unwrap! (map-get? cancellation-records { record-id: record-id }) err-not-found))
  )
    (asserts! (is-eq (get user record) tx-sender) err-unauthorized)
    (asserts! (not (get is-executed record)) err-already-cancelled)
    
    (map-set reminder-settings
      { user: tx-sender, record-id: record-id }
      {
        reminder-enabled: enabled,
        reminder-frequency: frequency,
        last-reminder: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (increment-reminder-count (record-id uint))
  (let (
    (record (unwrap! (map-get? cancellation-records { record-id: record-id }) err-not-found))
  )
    (asserts! (is-eq (get user record) tx-sender) err-unauthorized)
    (asserts! (not (get is-executed record)) err-already-cancelled)
    
    (map-set cancellation-records
      { record-id: record-id }
      (merge record { reminder-count: (+ (get reminder-count record) u1) })
    )
    
    (ok (+ (get reminder-count record) u1))
  )
)

