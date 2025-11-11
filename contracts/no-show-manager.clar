;; Transit Paratransit No-Show Management Contract
;; Track missed trips, implement progressive penalties, and optimize service reliability

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-suspended (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-appeal-exists (err u106))

;; Rider status types
(define-constant status-active u1)
(define-constant status-warning u2)
(define-constant status-suspended u3)
(define-constant status-appealing u4)
(define-constant status-reinstated u5)

;; Incident types
(define-constant incident-no-show u1)
(define-constant incident-late-cancel u2)
(define-constant incident-excused u3)

;; Appeal status
(define-constant appeal-pending u1)
(define-constant appeal-approved u2)
(define-constant appeal-denied u3)

;; Data Variables
(define-data-var rider-nonce uint u0)
(define-data-var incident-nonce uint u0)
(define-data-var warning-nonce uint u0)
(define-data-var suspension-nonce uint u0)
(define-data-var appeal-nonce uint u0)
(define-data-var no-show-threshold uint u3) ;; no-shows before suspension
(define-data-var warning-period uint u2592) ;; blocks (~30 days)
(define-data-var suspension-duration uint u1008) ;; blocks (~7 days)

;; Data Maps

;; Rider registry
(define-map riders
  { rider-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    registration-date: uint,
    status: uint,
    total-trips: uint,
    total-no-shows: uint,
    total-excused: uint,
    last-incident-date: uint,
    active: bool
  }
)

;; Incident records
(define-map incidents
  { incident-id: uint }
  {
    rider-id: uint,
    incident-type: uint,
    incident-date: uint,
    trip-id: (string-ascii 50),
    scheduled-time: uint,
    route-info: (string-ascii 100),
    notes: (string-ascii 200),
    excused: bool,
    excuse-reason: (optional (string-ascii 200))
  }
)

;; Warning records
(define-map warnings
  { warning-id: uint }
  {
    rider-id: uint,
    issue-date: uint,
    warning-level: uint,
    incident-count: uint,
    expires-at: uint,
    active: bool
  }
)

;; Suspension records
(define-map suspensions
  { suspension-id: uint }
  {
    rider-id: uint,
    start-date: uint,
    end-date: uint,
    reason: (string-ascii 200),
    no-show-count: uint,
    reinstated: bool,
    reinstatement-date: (optional uint)
  }
)

;; Appeal records
(define-map appeals
  { appeal-id: uint }
  {
    rider-id: uint,
    incident-id: uint,
    appeal-date: uint,
    appeal-reason: (string-ascii 300),
    status: uint,
    reviewed-by: (optional principal),
    review-date: (optional uint),
    review-notes: (optional (string-ascii 200))
  }
)

;; Rider lookup by principal
(define-map rider-principals
  { owner: principal }
  { rider-id: uint }
)

;; Service utilization metrics
(define-map utilization-metrics
  { rider-id: uint }
  {
    completed-trips: uint,
    no-shows: uint,
    late-cancels: uint,
    on-time-rate: uint,
    last-calculated: uint
  }
)

;; Read-only functions

(define-read-only (get-rider (rider-id uint))
  (map-get? riders { rider-id: rider-id })
)

(define-read-only (get-incident (incident-id uint))
  (map-get? incidents { incident-id: incident-id })
)

(define-read-only (get-warning (warning-id uint))
  (map-get? warnings { warning-id: warning-id })
)

(define-read-only (get-suspension (suspension-id uint))
  (map-get? suspensions { suspension-id: suspension-id })
)

(define-read-only (get-appeal (appeal-id uint))
  (map-get? appeals { appeal-id: appeal-id })
)

(define-read-only (get-rider-by-principal (owner principal))
  (match (map-get? rider-principals { owner: owner })
    rider-data (map-get? riders { rider-id: (get rider-id rider-data) })
    none
  )
)

(define-read-only (get-utilization-metrics (rider-id uint))
  (map-get? utilization-metrics { rider-id: rider-id })
)

(define-read-only (calculate-no-show-rate (rider-id uint))
  (match (map-get? riders { rider-id: rider-id })
    rider
      (let
        (
          (total-trips (get total-trips rider))
          (no-shows (get total-no-shows rider))
        )
        (if (> total-trips u0)
          (ok (/ (* no-shows u100) total-trips))
          (ok u0)
        )
      )
    (err err-not-found)
  )
)

(define-read-only (is-rider-eligible (rider-id uint))
  (match (map-get? riders { rider-id: rider-id })
    rider
      (ok (and
        (get active rider)
        (not (is-eq (get status rider) status-suspended))
      ))
    (err err-not-found)
  )
)

;; Public functions

;; Register a new rider
(define-public (register-rider (name (string-ascii 100)))
  (let
    (
      (new-rider-id (+ (var-get rider-nonce) u1))
      (current-height block-height)
    )
    (asserts! (is-none (map-get? rider-principals { owner: tx-sender })) (err err-already-exists))
    
    (map-set riders
      { rider-id: new-rider-id }
      {
        owner: tx-sender,
        name: name,
        registration-date: current-height,
        status: status-active,
        total-trips: u0,
        total-no-shows: u0,
        total-excused: u0,
        last-incident-date: u0,
        active: true
      }
    )
    
    (map-set rider-principals
      { owner: tx-sender }
      { rider-id: new-rider-id }
    )
    
    (map-set utilization-metrics
      { rider-id: new-rider-id }
      {
        completed-trips: u0,
        no-shows: u0,
        late-cancels: u0,
        on-time-rate: u100,
        last-calculated: current-height
      }
    )
    
    (var-set rider-nonce new-rider-id)
    (ok new-rider-id)
  )
)

;; Record a no-show incident
(define-public (record-no-show
  (rider-id uint)
  (trip-id (string-ascii 50))
  (scheduled-time uint)
  (route-info (string-ascii 100))
  (notes (string-ascii 200))
)
  (let
    (
      (new-incident-id (+ (var-get incident-nonce) u1))
      (current-height block-height)
      (rider-data (unwrap! (map-get? riders { rider-id: rider-id }) (err err-not-found)))
      (metrics (unwrap! (map-get? utilization-metrics { rider-id: rider-id }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    ;; Record incident
    (map-set incidents
      { incident-id: new-incident-id }
      {
        rider-id: rider-id,
        incident-type: incident-no-show,
        incident-date: current-height,
        trip-id: trip-id,
        scheduled-time: scheduled-time,
        route-info: route-info,
        notes: notes,
        excused: false,
        excuse-reason: none
      }
    )
    
    ;; Update rider record
    (map-set riders
      { rider-id: rider-id }
      (merge rider-data {
        total-no-shows: (+ (get total-no-shows rider-data) u1),
        last-incident-date: current-height
      })
    )
    
    ;; Update metrics
    (map-set utilization-metrics
      { rider-id: rider-id }
      (merge metrics {
        no-shows: (+ (get no-shows metrics) u1),
        last-calculated: current-height
      })
    )
    
    (var-set incident-nonce new-incident-id)
    (ok new-incident-id)
  )
)

;; Record excuse for an incident
(define-public (record-excuse (incident-id uint) (excuse-reason (string-ascii 200)))
  (let
    (
      (incident-data (unwrap! (map-get? incidents { incident-id: incident-id }) (err err-not-found)))
      (rider-data (unwrap! (map-get? riders { rider-id: (get rider-id incident-data) }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    ;; Update incident as excused
    (map-set incidents
      { incident-id: incident-id }
      (merge incident-data {
        excused: true,
        excuse-reason: (some excuse-reason),
        incident-type: incident-excused
      })
    )
    
    ;; Update rider record
    (map-set riders
      { rider-id: (get rider-id incident-data) }
      (merge rider-data {
        total-excused: (+ (get total-excused rider-data) u1),
        total-no-shows: (if (> (get total-no-shows rider-data) u0)
                          (- (get total-no-shows rider-data) u1)
                          u0)
      })
    )
    
    (ok true)
  )
)

;; Issue warning to rider
(define-public (issue-warning (rider-id uint) (warning-level uint))
  (let
    (
      (new-warning-id (+ (var-get warning-nonce) u1))
      (current-height block-height)
      (rider-data (unwrap! (map-get? riders { rider-id: rider-id }) (err err-not-found)))
      (warning-period-blocks (var-get warning-period))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set warnings
      { warning-id: new-warning-id }
      {
        rider-id: rider-id,
        issue-date: current-height,
        warning-level: warning-level,
        incident-count: (get total-no-shows rider-data),
        expires-at: (+ current-height warning-period-blocks),
        active: true
      }
    )
    
    ;; Update rider status
    (map-set riders
      { rider-id: rider-id }
      (merge rider-data { status: status-warning })
    )
    
    (var-set warning-nonce new-warning-id)
    (ok new-warning-id)
  )
)

;; Suspend rider
(define-public (suspend-rider (rider-id uint) (reason (string-ascii 200)))
  (let
    (
      (new-suspension-id (+ (var-get suspension-nonce) u1))
      (current-height block-height)
      (rider-data (unwrap! (map-get? riders { rider-id: rider-id }) (err err-not-found)))
      (suspension-blocks (var-get suspension-duration))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set suspensions
      { suspension-id: new-suspension-id }
      {
        rider-id: rider-id,
        start-date: current-height,
        end-date: (+ current-height suspension-blocks),
        reason: reason,
        no-show-count: (get total-no-shows rider-data),
        reinstated: false,
        reinstatement-date: none
      }
    )
    
    ;; Update rider status
    (map-set riders
      { rider-id: rider-id }
      (merge rider-data { status: status-suspended })
    )
    
    (var-set suspension-nonce new-suspension-id)
    (ok new-suspension-id)
  )
)

;; Submit appeal
(define-public (appeal-penalty
  (incident-id uint)
  (appeal-reason (string-ascii 300))
)
  (let
    (
      (new-appeal-id (+ (var-get appeal-nonce) u1))
      (current-height block-height)
      (incident-data (unwrap! (map-get? incidents { incident-id: incident-id }) (err err-not-found)))
      (rider-data (unwrap! (map-get? riders { rider-id: (get rider-id incident-data) }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender (get owner rider-data)) (err err-unauthorized))
    
    (map-set appeals
      { appeal-id: new-appeal-id }
      {
        rider-id: (get rider-id incident-data),
        incident-id: incident-id,
        appeal-date: current-height,
        appeal-reason: appeal-reason,
        status: appeal-pending,
        reviewed-by: none,
        review-date: none,
        review-notes: none
      }
    )
    
    ;; Update rider status
    (map-set riders
      { rider-id: (get rider-id incident-data) }
      (merge rider-data { status: status-appealing })
    )
    
    (var-set appeal-nonce new-appeal-id)
    (ok new-appeal-id)
  )
)

;; Review appeal
(define-public (review-appeal
  (appeal-id uint)
  (approved bool)
  (review-notes (string-ascii 200))
)
  (let
    (
      (appeal-data (unwrap! (map-get? appeals { appeal-id: appeal-id }) (err err-not-found)))
      (current-height block-height)
      (new-status (if approved appeal-approved appeal-denied))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set appeals
      { appeal-id: appeal-id }
      (merge appeal-data {
        status: new-status,
        reviewed-by: (some tx-sender),
        review-date: (some current-height),
        review-notes: (some review-notes)
      })
    )
    
    ;; If approved, excuse the incident
    (if approved
      (record-excuse (get incident-id appeal-data) review-notes)
      (ok true)
    )
  )
)

;; Reinstate suspended rider
(define-public (reinstate-rider (suspension-id uint))
  (let
    (
      (suspension-data (unwrap! (map-get? suspensions { suspension-id: suspension-id }) (err err-not-found)))
      (current-height block-height)
      (rider-data (unwrap! (map-get? riders { rider-id: (get rider-id suspension-data) }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (asserts! (>= current-height (get end-date suspension-data)) (err err-invalid-status))
    
    ;; Update suspension record
    (map-set suspensions
      { suspension-id: suspension-id }
      (merge suspension-data {
        reinstated: true,
        reinstatement-date: (some current-height)
      })
    )
    
    ;; Restore rider status
    (map-set riders
      { rider-id: (get rider-id suspension-data) }
      (merge rider-data { status: status-reinstated })
    )
    
    (ok true)
  )
)

;; Record completed trip
(define-public (record-completed-trip (rider-id uint))
  (let
    (
      (rider-data (unwrap! (map-get? riders { rider-id: rider-id }) (err err-not-found)))
      (metrics (unwrap! (map-get? utilization-metrics { rider-id: rider-id }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    ;; Update rider record
    (map-set riders
      { rider-id: rider-id }
      (merge rider-data {
        total-trips: (+ (get total-trips rider-data) u1)
      })
    )
    
    ;; Update metrics
    (map-set utilization-metrics
      { rider-id: rider-id }
      (merge metrics {
        completed-trips: (+ (get completed-trips metrics) u1),
        last-calculated: block-height
      })
    )
    
    (ok true)
  )
)

;; Update policy thresholds
(define-public (set-no-show-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set no-show-threshold new-threshold)
    (ok true)
  )
)

(define-public (set-suspension-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set suspension-duration new-duration)
    (ok true)
  )
)


;; title: no-show-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

