;; CharFi - Blockchain Biochar Credit System
;; A decentralized platform for tokenizing soil carbon storage through biochar production

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-batch-not-found (err u102))
(define-constant err-already-verified (err u103))
(define-constant err-not-verified (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-invalid-percentage (err u107))
(define-constant err-already-minted (err u108))
(define-constant err-batch-rejected (err u109))
(define-constant err-system-paused (err u110))
(define-constant err-verifier-exists (err u111))
(define-constant err-verifier-not-found (err u112))
(define-constant err-invalid-weight (err u113))
(define-constant err-self-transfer (err u114))
(define-constant err-zero-credits (err u115))

;; Carbon content percentage multiplier (100 = 100%)
(define-constant percentage-multiplier u100)

;; Data Variables
(define-data-var total-credits-minted uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var batch-nonce uint u0)
(define-data-var system-paused bool false)

;; Data Maps

;; Biochar batch information
(define-map biochar-batches
  uint
  {
    producer: principal,
    weight-kg: uint,
    carbon-content-percentage: uint,
    description: (string-ascii 256),
    feedstock-type: (string-ascii 64),
    production-timestamp: uint,
    latitude: int,
    longitude: int,
    verification-status: (string-ascii 20),
    verifier: (optional principal),
    verification-timestamp: (optional uint),
    credits-minted: uint,
    minted: bool
  }
)

;; Carbon credit balances
(define-map credit-balances
  principal
  uint
)

;; Retired credits tracking
(define-map retired-credits
  { user: principal, retirement-id: uint }
  {
    amount: uint,
    reason: (string-ascii 256),
    timestamp: uint,
    batch-ids: (list 10 uint)
  }
)

(define-map user-retirement-count
  principal
  uint
)

;; Authorized verifiers
(define-map authorized-verifiers
  principal
  bool
)

;; Producer statistics
(define-map producer-stats
  principal
  {
    total-batches: uint,
    total-credits-earned: uint,
    verified-batches: uint
  }
)

;; Batch verification history
(define-map verification-history
  uint
  {
    verifier: principal,
    action: (string-ascii 20),
    timestamp: uint,
    notes: (string-ascii 256)
  }
)

;; Read-only functions

(define-read-only (get-batch-info (batch-id uint))
  (map-get? biochar-batches batch-id)
)

(define-read-only (get-credit-balance (user principal))
  (default-to u0 (map-get? credit-balances user))
)

(define-read-only (get-total-credits-minted)
  (var-get total-credits-minted)
)

(define-read-only (get-total-credits-retired)
  (var-get total-credits-retired)
)

(define-read-only (get-credits-in-circulation)
  (- (var-get total-credits-minted) (var-get total-credits-retired))
)

(define-read-only (is-verifier (user principal))
  (default-to false (map-get? authorized-verifiers user))
)

(define-read-only (get-producer-stats (producer principal))
  (default-to 
    { total-batches: u0, total-credits-earned: u0, verified-batches: u0 }
    (map-get? producer-stats producer)
  )
)

(define-read-only (get-retirement-info (user principal) (retirement-id uint))
  (map-get? retired-credits { user: user, retirement-id: retirement-id })
)

(define-read-only (get-user-retirement-count (user principal))
  (default-to u0 (map-get? user-retirement-count user))
)

(define-read-only (get-verification-history (batch-id uint))
  (map-get? verification-history batch-id)
)

(define-read-only (is-system-paused)
  (var-get system-paused)
)

(define-read-only (calculate-credits-from-batch (weight-kg uint) (carbon-percentage uint))
  (/ (* weight-kg carbon-percentage) percentage-multiplier)
)

;; Private functions

(define-private (update-producer-stats (producer principal) (credits uint) (verified bool))
  (let
    (
      (current-stats (get-producer-stats producer))
      (new-batches (+ (get total-batches current-stats) u1))
      (new-credits (+ (get total-credits-earned current-stats) credits))
      (new-verified (if verified (+ (get verified-batches current-stats) u1) (get verified-batches current-stats)))
    )
    (map-set producer-stats producer {
      total-batches: new-batches,
      total-credits-earned: new-credits,
      verified-batches: new-verified
    })
  )
)

(define-private (add-credits-to-balance (user principal) (amount uint))
  (let
    (
      (current-balance (get-credit-balance user))
    )
    (map-set credit-balances user (+ current-balance amount))
  )
)

(define-private (subtract-credits-from-balance (user principal) (amount uint))
  (let
    (
      (current-balance (get-credit-balance user))
    )
    (if (>= current-balance amount)
      (begin
        (map-set credit-balances user (- current-balance amount))
        (ok true)
      )
      err-insufficient-balance
    )
  )
)

;; Administrative functions

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-verifier verifier)) err-verifier-exists)
    (ok (map-set authorized-verifiers verifier true))
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-verifier verifier) err-verifier-not-found)
    (ok (map-delete authorized-verifiers verifier))
  )
)

(define-public (toggle-system-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set system-paused (not (var-get system-paused))))
  )
)

;; Core functions

(define-public (register-batch 
  (weight-kg uint)
  (carbon-content-percentage uint)
  (description (string-ascii 256))
  (feedstock-type (string-ascii 64))
  (production-timestamp uint)
  (latitude int)
  (longitude int)
)
  (let
    (
      (batch-id (+ (var-get batch-nonce) u1))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (> weight-kg u0) err-invalid-weight)
    (asserts! (and (> carbon-content-percentage u0) (<= carbon-content-percentage u100)) err-invalid-percentage)
    
    (map-set biochar-batches batch-id {
      producer: tx-sender,
      weight-kg: weight-kg,
      carbon-content-percentage: carbon-content-percentage,
      description: description,
      feedstock-type: feedstock-type,
      production-timestamp: production-timestamp,
      latitude: latitude,
      longitude: longitude,
      verification-status: "pending",
      verifier: none,
      verification-timestamp: none,
      credits-minted: u0,
      minted: false
    })
    
    (update-producer-stats tx-sender u0 false)
    (var-set batch-nonce batch-id)
    (ok batch-id)
  )
)

(define-public (verify-and-mint-credits (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? biochar-batches batch-id) err-batch-not-found))
      (credits-amount (calculate-credits-from-batch 
        (get weight-kg batch) 
        (get carbon-content-percentage batch)
      ))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (is-verifier tx-sender) err-not-authorized)
    (asserts! (is-eq (get verification-status batch) "pending") err-already-verified)
    (asserts! (not (get minted batch)) err-already-minted)
    
    ;; Update batch status
    (map-set biochar-batches batch-id (merge batch {
      verification-status: "verified",
      verifier: (some tx-sender),
      verification-timestamp: (some stacks-block-height),
      credits-minted: credits-amount,
      minted: true
    }))
    
    ;; Record verification history
    (map-set verification-history batch-id {
      verifier: tx-sender,
      action: "verified",
      timestamp: stacks-block-height,
      notes: "Batch verified and credits minted"
    })
    
    ;; Mint credits to producer
    (add-credits-to-balance (get producer batch) credits-amount)
    
    ;; Update global stats
    (var-set total-credits-minted (+ (var-get total-credits-minted) credits-amount))
    
    ;; Update producer stats
    (update-producer-stats (get producer batch) credits-amount true)
    
    (ok credits-amount)
  )
)

(define-public (reject-batch (batch-id uint) (reason (string-ascii 256)))
  (let
    (
      (batch (unwrap! (map-get? biochar-batches batch-id) err-batch-not-found))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (is-verifier tx-sender) err-not-authorized)
    (asserts! (is-eq (get verification-status batch) "pending") err-already-verified)
    
    ;; Update batch status
    (map-set biochar-batches batch-id (merge batch {
      verification-status: "rejected",
      verifier: (some tx-sender),
      verification-timestamp: (some stacks-block-height)
    }))
    
    ;; Record verification history
    (map-set verification-history batch-id {
      verifier: tx-sender,
      action: "rejected",
      timestamp: stacks-block-height,
      notes: reason
    })
    
    (ok true)
  )
)

(define-public (transfer-credits (recipient principal) (amount uint))
  (begin
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-eq tx-sender recipient)) err-self-transfer)
    (asserts! (>= (get-credit-balance tx-sender) amount) err-insufficient-balance)
    
    (try! (subtract-credits-from-balance tx-sender amount))
    (add-credits-to-balance recipient amount)
    
    (ok true)
  )
)

(define-public (retire-credits (amount uint) (reason (string-ascii 256)))
  (let
    (
      (current-count (get-user-retirement-count tx-sender))
      (retirement-id (+ current-count u1))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (> amount u0) err-zero-credits)
    (asserts! (>= (get-credit-balance tx-sender) amount) err-insufficient-balance)
    
    (try! (subtract-credits-from-balance tx-sender amount))
    
    (map-set retired-credits { user: tx-sender, retirement-id: retirement-id } {
      amount: amount,
      reason: reason,
      timestamp: stacks-block-height,
      batch-ids: (list)
    })
    
    (map-set user-retirement-count tx-sender retirement-id)
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))
    
    (ok retirement-id)
  )
)

(define-public (update-batch-metadata 
  (batch-id uint)
  (description (string-ascii 256))
  (feedstock-type (string-ascii 64))
)
  (let
    (
      (batch (unwrap! (map-get? biochar-batches batch-id) err-batch-not-found))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (is-eq tx-sender (get producer batch)) err-not-authorized)
    (asserts! (is-eq (get verification-status batch) "pending") err-already-verified)
    
    (map-set biochar-batches batch-id (merge batch {
      description: description,
      feedstock-type: feedstock-type
    }))
    
    (ok true)
  )
)

;; Batch operations for efficiency

(define-public (transfer-credits-batch (transfers (list 10 { recipient: principal, amount: uint })))
  (begin
    (asserts! (not (var-get system-paused)) err-system-paused)
    (ok (map process-transfer transfers))
  )
)

(define-private (process-transfer (transfer { recipient: principal, amount: uint }))
  (begin
    (unwrap-panic (transfer-credits (get recipient transfer) (get amount transfer)))
    true
  )
)

;; Query functions for analytics

(define-read-only (get-system-statistics)
  (ok {
    total-minted: (var-get total-credits-minted),
    total-retired: (var-get total-credits-retired),
    in-circulation: (get-credits-in-circulation),
    total-batches: (var-get batch-nonce),
    system-paused: (var-get system-paused)
  })
)

(define-read-only (get-batch-credits-calculation (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? biochar-batches batch-id) err-batch-not-found))
    )
    (ok (calculate-credits-from-batch 
      (get weight-kg batch) 
      (get carbon-content-percentage batch)
    ))
  )
)

;; title: biochar-credits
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

