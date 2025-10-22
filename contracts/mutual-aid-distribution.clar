;; Mutual Aid Distribution
;; Distributes benefits based on transparent criteria and community verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-request-not-found (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-insufficient-funds (err u204))
(define-constant err-already-processed (err u205))
(define-constant err-invalid-status (err u206))
(define-constant err-already-vouched (err u207))
(define-constant err-cannot-vouch-self (err u208))
(define-constant err-insufficient-vouches (err u209))
(define-constant err-appeal-not-found (err u210))

;; Benefit types
(define-constant benefit-sick-leave u1)
(define-constant benefit-equipment u2)
(define-constant benefit-emergency u3)

;; Request statuses
(define-constant status-pending u1)
(define-constant status-approved u2)
(define-constant status-denied u3)
(define-constant status-appealed u4)
(define-constant status-paid u5)

;; Data Variables
(define-data-var total-distributed uint u0)
(define-data-var total-requests uint u0)
(define-data-var minimum-vouches-required uint u3)
(define-data-var maximum-benefit-amount uint u10000000000) ;; 10,000 STX
(define-data-var pool-balance uint u0)

;; Data Maps

;; Benefit requests
(define-map benefit-requests
  { request-id: uint }
  {
    requester: principal,
    benefit-type: uint,
    amount: uint,
    reason: (string-utf8 500),
    timestamp: uint,
    status: uint,
    vouches: uint,
    denial-reason: (optional (string-utf8 200)),
    processed-at: (optional uint)
  }
)

;; Request counter
(define-data-var request-counter uint u0)

;; Vouching system - tracks who vouched for which request
(define-map request-vouches
  { request-id: uint, voucher: principal }
  bool
)

;; Member vouch count tracking
(define-map member-vouch-history
  principal
  { total-vouches: uint, successful-vouches: uint }
)

;; Appeals for denied requests
(define-map benefit-appeals
  { request-id: uint }
  {
    appeal-reason: (string-utf8 500),
    appealed-at: uint,
    appeal-status: uint,
    additional-vouches: uint
  }
)

;; Distribution history
(define-map distribution-history
  { recipient: principal, distribution-id: uint }
  {
    amount: uint,
    benefit-type: uint,
    timestamp: uint,
    request-id: uint
  }
)

;; Distribution counter per member
(define-map member-distribution-counter
  principal
  uint
)

;; Benefit type limits and rules
(define-map benefit-type-rules
  uint
  {
    max-amount: uint,
    min-vouches: uint,
    cooldown-period: uint
  }
)

;; Track last benefit received by member for cooldown
(define-map member-last-benefit
  { member: principal, benefit-type: uint }
  uint
)

;; Read-only functions

(define-read-only (get-request-info (request-id uint))
  (ok (map-get? benefit-requests { request-id: request-id }))
)

(define-read-only (get-total-distributed)
  (ok (var-get total-distributed))
)

(define-read-only (get-total-requests)
  (ok (var-get total-requests))
)

(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

(define-read-only (has-vouched (request-id uint) (voucher principal))
  (ok (default-to false (map-get? request-vouches { request-id: request-id, voucher: voucher })))
)

(define-read-only (get-member-vouch-stats (member principal))
  (ok (map-get? member-vouch-history member))
)

(define-read-only (get-appeal-info (request-id uint))
  (ok (map-get? benefit-appeals { request-id: request-id }))
)

(define-read-only (get-distribution-details (recipient principal) (distribution-id uint))
  (ok (map-get? distribution-history { recipient: recipient, distribution-id: distribution-id }))
)

(define-read-only (get-benefit-type-rules (benefit-type uint))
  (ok (map-get? benefit-type-rules benefit-type))
)

(define-read-only (get-last-benefit-time (member principal) (benefit-type uint))
  (ok (map-get? member-last-benefit { member: member, benefit-type: benefit-type }))
)

;; Public functions

(define-public (submit-benefit-request (benefit-type uint) (amount uint) (reason (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (new-request-id (+ (var-get request-counter) u1))
      (type-rules (unwrap! (map-get? benefit-type-rules benefit-type) err-invalid-status))
    )
    (asserts! (and (>= benefit-type benefit-sick-leave) (<= benefit-type benefit-emergency)) err-invalid-status)
    (asserts! (and (> amount u0) (<= amount (get max-amount type-rules))) err-invalid-amount)
    (asserts! (<= amount (var-get maximum-benefit-amount)) err-invalid-amount)
    
    ;; Check cooldown period
    (match (map-get? member-last-benefit { member: caller, benefit-type: benefit-type })
      last-time
        (asserts! (>= (- stacks-block-height last-time) (get cooldown-period type-rules)) err-invalid-status)
      true
    )
    
    (map-set benefit-requests
      { request-id: new-request-id }
      {
        requester: caller,
        benefit-type: benefit-type,
        amount: amount,
        reason: reason,
        timestamp: stacks-block-height,
        status: status-pending,
        vouches: u0,
        denial-reason: none,
        processed-at: none
      }
    )
    
    (var-set request-counter new-request-id)
    (var-set total-requests (+ (var-get total-requests) u1))
    (ok new-request-id)
  )
)

(define-public (vouch-for-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (request-data (unwrap! (map-get? benefit-requests { request-id: request-id }) err-request-not-found))
      (current-vouches (get vouches request-data))
    )
    (asserts! (is-eq (get status request-data) status-pending) err-already-processed)
    (asserts! (not (is-eq caller (get requester request-data))) err-cannot-vouch-self)
    (asserts! (not (default-to false (map-get? request-vouches { request-id: request-id, voucher: caller }))) err-already-vouched)
    
    ;; Record vouch
    (map-set request-vouches { request-id: request-id, voucher: caller } true)
    
    ;; Update vouch count
    (map-set benefit-requests
      { request-id: request-id }
      (merge request-data { vouches: (+ current-vouches u1) })
    )
    
    ;; Update member vouch history
    (match (map-get? member-vouch-history caller)
      vouch-stats
        (map-set member-vouch-history caller
          (merge vouch-stats { total-vouches: (+ (get total-vouches vouch-stats) u1) })
        )
      (map-set member-vouch-history caller { total-vouches: u1, successful-vouches: u0 })
    )
    
    (ok (+ current-vouches u1))
  )
)

(define-public (approve-request (request-id uint))
  (let
    (
      (request-data (unwrap! (map-get? benefit-requests { request-id: request-id }) err-request-not-found))
      (type-rules (unwrap! (map-get? benefit-type-rules (get benefit-type request-data)) err-invalid-status))
      (required-vouches (get min-vouches type-rules))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status request-data) status-pending) err-already-processed)
    (asserts! (>= (get vouches request-data) required-vouches) err-insufficient-vouches)
    (asserts! (<= (get amount request-data) (var-get pool-balance)) err-insufficient-funds)
    
    (map-set benefit-requests
      { request-id: request-id }
      (merge request-data {
        status: status-approved,
        processed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-public (deny-request (request-id uint) (reason (string-utf8 200)))
  (let
    (
      (request-data (unwrap! (map-get? benefit-requests { request-id: request-id }) err-request-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status request-data) status-pending) err-already-processed)
    
    (map-set benefit-requests
      { request-id: request-id }
      (merge request-data {
        status: status-denied,
        denial-reason: (some reason),
        processed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

(define-public (distribute-benefit (request-id uint))
  (let
    (
      (request-data (unwrap! (map-get? benefit-requests { request-id: request-id }) err-request-not-found))
      (recipient (get requester request-data))
      (amount (get amount request-data))
      (benefit-type (get benefit-type request-data))
      (distribution-count (default-to u0 (map-get? member-distribution-counter recipient)))
      (new-distribution-id (+ distribution-count u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status request-data) status-approved) err-invalid-status)
    (asserts! (<= amount (var-get pool-balance)) err-insufficient-funds)
    
    ;; Record distribution
    (map-set distribution-history
      { recipient: recipient, distribution-id: new-distribution-id }
      {
        amount: amount,
        benefit-type: benefit-type,
        timestamp: stacks-block-height,
        request-id: request-id
      }
    )
    
    ;; Update counters and balances
    (map-set member-distribution-counter recipient new-distribution-id)
    (var-set pool-balance (- (var-get pool-balance) amount))
    (var-set total-distributed (+ (var-get total-distributed) amount))
    
    ;; Update request status
    (map-set benefit-requests
      { request-id: request-id }
      (merge request-data { status: status-paid })
    )
    
    ;; Update last benefit time for cooldown
    (map-set member-last-benefit
      { member: recipient, benefit-type: benefit-type }
      stacks-block-height
    )
    
    (ok new-distribution-id)
  )
)

(define-public (submit-appeal (request-id uint) (appeal-reason (string-utf8 500)))
  (let
    (
      (request-data (unwrap! (map-get? benefit-requests { request-id: request-id }) err-request-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get requester request-data)) err-not-authorized)
    (asserts! (is-eq (get status request-data) status-denied) err-invalid-status)
    
    (map-set benefit-appeals
      { request-id: request-id }
      {
        appeal-reason: appeal-reason,
        appealed-at: stacks-block-height,
        appeal-status: status-pending,
        additional-vouches: u0
      }
    )
    
    (map-set benefit-requests
      { request-id: request-id }
      (merge request-data { status: status-appealed })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (add-to-pool (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (var-set pool-balance (+ (var-get pool-balance) amount))
    (ok true)
  )
)

(define-public (set-benefit-type-rules (benefit-type uint) (max-amount uint) (min-vouches uint) (cooldown-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= benefit-type benefit-sick-leave) (<= benefit-type benefit-emergency)) err-invalid-status)
    
    (map-set benefit-type-rules benefit-type
      {
        max-amount: max-amount,
        min-vouches: min-vouches,
        cooldown-period: cooldown-period
      }
    )
    (ok true)
  )
)

(define-public (update-minimum-vouches (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set minimum-vouches-required new-minimum)
    (ok true)
  )
)

;; Initialize default benefit rules
(map-set benefit-type-rules benefit-sick-leave { max-amount: u5000000000, min-vouches: u3, cooldown-period: u4320 }) ;; ~30 days
(map-set benefit-type-rules benefit-equipment { max-amount: u3000000000, min-vouches: u2, cooldown-period: u8640 }) ;; ~60 days
(map-set benefit-type-rules benefit-emergency { max-amount: u2000000000, min-vouches: u4, cooldown-period: u2160 }) ;; ~15 days

;; title: mutual-aid-distribution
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

