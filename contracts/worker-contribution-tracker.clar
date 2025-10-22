;; Worker Contribution Tracker
;; Manages automatic micro-contributions from gig payments and tracks member eligibility

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-category (err u104))
(define-constant err-platform-not-found (err u105))
(define-constant err-invalid-rate (err u106))

;; Work category classifications
(define-constant category-rideshare u1)
(define-constant category-delivery u2)
(define-constant category-freelance u3)
(define-constant category-other u4)

;; Data Variables
(define-data-var total-pool-balance uint u0)
(define-data-var total-members uint u0)
(define-data-var minimum-contribution-rate uint u100) ;; 1% = 100 basis points
(define-data-var maximum-contribution-rate uint u1000) ;; 10% = 1000 basis points

;; Data Maps

;; Member profile storage
(define-map members
  principal
  {
    joined-at: uint,
    total-contributed: uint,
    contribution-count: uint,
    work-category: uint,
    contribution-rate: uint, ;; in basis points (100 = 1%)
    is-active: bool,
    eligibility-score: uint
  }
)

;; Platform integration tracking
(define-map platform-integrations
  { platform-id: (string-ascii 50) }
  {
    platform-name: (string-ascii 100),
    is-active: bool,
    total-contributions: uint,
    member-count: uint
  }
)

;; Individual contribution history
(define-map contribution-history
  { member: principal, contribution-id: uint }
  {
    amount: uint,
    timestamp: uint,
    platform-id: (string-ascii 50),
    job-payment: uint,
    work-category: uint
  }
)

;; Member contribution counter
(define-map member-contribution-counter
  principal
  uint
)

;; Work category risk adjustments (basis points)
(define-map category-risk-multipliers
  uint
  uint
)

;; Read-only functions

(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

(define-read-only (get-total-pool-balance)
  (ok (var-get total-pool-balance))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-member-contribution-count (member principal))
  (ok (default-to u0 (map-get? member-contribution-counter member)))
)

(define-read-only (get-contribution-details (member principal) (contribution-id uint))
  (ok (map-get? contribution-history { member: member, contribution-id: contribution-id }))
)

(define-read-only (get-platform-info (platform-id (string-ascii 50)))
  (ok (map-get? platform-integrations { platform-id: platform-id }))
)

(define-read-only (calculate-eligibility-score (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) (err err-not-member)))
      (contribution-count (get contribution-count member-data))
      (total-contributed (get total-contributed member-data))
      (base-score (+ (* contribution-count u10) (/ total-contributed u1000000)))
    )
    (ok base-score)
  )
)

(define-read-only (get-category-risk-multiplier (category uint))
  (ok (default-to u100 (map-get? category-risk-multipliers category)))
)

;; Public functions

(define-public (register-member (work-category uint) (contribution-rate uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? members caller)) err-already-member)
    (asserts! (and (>= work-category category-rideshare) (<= work-category category-other)) err-invalid-category)
    (asserts! (and (>= contribution-rate (var-get minimum-contribution-rate)) 
                   (<= contribution-rate (var-get maximum-contribution-rate))) err-invalid-rate)
    
    (map-set members caller {
      joined-at: stacks-block-height,
      total-contributed: u0,
      contribution-count: u0,
      work-category: work-category,
      contribution-rate: contribution-rate,
      is-active: true,
      eligibility-score: u0
    })
    
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (record-contribution (amount uint) (platform-id (string-ascii 50)) (job-payment uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (current-count (default-to u0 (map-get? member-contribution-counter caller)))
      (new-count (+ current-count u1))
      (work-category (get work-category member-data))
      (expected-contribution (/ (* job-payment (get contribution-rate member-data)) u10000))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= amount expected-contribution) err-invalid-amount)
    
    ;; Record contribution history
    (map-set contribution-history
      { member: caller, contribution-id: new-count }
      {
        amount: amount,
        timestamp: stacks-block-height,
        platform-id: platform-id,
        job-payment: job-payment,
        work-category: work-category
      }
    )
    
    ;; Update member statistics
    (map-set members caller
      (merge member-data {
        total-contributed: (+ (get total-contributed member-data) amount),
        contribution-count: (+ (get contribution-count member-data) u1)
      })
    )
    
    ;; Update counters
    (map-set member-contribution-counter caller new-count)
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    
    ;; Update platform statistics
    (match (map-get? platform-integrations { platform-id: platform-id })
      platform-data
        (map-set platform-integrations { platform-id: platform-id }
          (merge platform-data {
            total-contributions: (+ (get total-contributions platform-data) amount)
          })
        )
      true ;; Platform not registered yet, contribution still recorded
    )
    
    (ok new-count)
  )
)

(define-public (update-contribution-rate (new-rate uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (asserts! (and (>= new-rate (var-get minimum-contribution-rate)) 
                   (<= new-rate (var-get maximum-contribution-rate))) err-invalid-rate)
    
    (map-set members caller (merge member-data { contribution-rate: new-rate }))
    (ok true)
  )
)

(define-public (update-work-category (new-category uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (asserts! (and (>= new-category category-rideshare) (<= new-category category-other)) err-invalid-category)
    
    (map-set members caller (merge member-data { work-category: new-category }))
    (ok true)
  )
)

(define-public (deactivate-membership)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (map-set members caller (merge member-data { is-active: false }))
    (ok true)
  )
)

(define-public (reactivate-membership)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (map-set members caller (merge member-data { is-active: true }))
    (ok true)
  )
)

;; Admin functions

(define-public (register-platform (platform-id (string-ascii 50)) (platform-name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set platform-integrations
      { platform-id: platform-id }
      {
        platform-name: platform-name,
        is-active: true,
        total-contributions: u0,
        member-count: u0
      }
    )
    (ok true)
  )
)

(define-public (set-category-risk-multiplier (category uint) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= category category-rideshare) (<= category category-other)) err-invalid-category)
    
    (map-set category-risk-multipliers category multiplier)
    (ok true)
  )
)

(define-public (update-contribution-limits (min-rate uint) (max-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-rate max-rate) err-invalid-rate)
    
    (var-set minimum-contribution-rate min-rate)
    (var-set maximum-contribution-rate max-rate)
    (ok true)
  )
)

;; Initialize default risk multipliers
(map-set category-risk-multipliers category-rideshare u110) ;; 1.1x
(map-set category-risk-multipliers category-delivery u105) ;; 1.05x
(map-set category-risk-multipliers category-freelance u100) ;; 1.0x
(map-set category-risk-multipliers category-other u115) ;; 1.15x

;; title: worker-contribution-tracker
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

