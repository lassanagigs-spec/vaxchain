;; VaxChain - Health Supply Chain Proof System
;; A comprehensive vaccine supply chain tracking system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-batch-not-found (err u102))
(define-constant err-batch-exists (err u103))
(define-constant err-shipment-not-found (err u104))
(define-constant err-shipment-exists (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-invalid-quantity (err u107))
(define-constant err-expired-batch (err u108))
(define-constant err-temperature-violation (err u109))
(define-constant err-quality-failed (err u110))
(define-constant err-already-registered (err u111))
(define-constant err-invalid-role (err u112))

;; Status constants
(define-constant status-manufactured u1)
(define-constant status-in-transit u2)
(define-constant status-delivered u3)
(define-constant status-rejected u4)

;; Role constants
(define-constant role-manufacturer u1)
(define-constant role-distributor u2)
(define-constant role-healthcare u3)
(define-constant role-inspector u4)

;; Temperature thresholds (in celsius * 10 for decimal precision)
(define-constant temp-min-threshold -200) ;; -20.0C
(define-constant temp-max-threshold 80)   ;; 8.0C

;; Data Variables
(define-data-var batch-nonce uint u0)
(define-data-var shipment-nonce uint u0)
(define-data-var temp-log-nonce uint u0)
(define-data-var quality-check-nonce uint u0)

;; Data Maps

;; User roles and registrations
(define-map user-roles
  principal
  {
    role: uint,
    organization: (string-ascii 100),
    registered-at: uint,
    is-active: bool
  }
)

;; Vaccine batch registry
(define-map vaccine-batches
  uint ;; batch-id
  {
    manufacturer: principal,
    vaccine-type: (string-ascii 50),
    batch-number: (string-ascii 50),
    quantity: uint,
    manufactured-date: uint,
    expiry-date: uint,
    current-status: uint,
    current-holder: principal,
    is-flagged: bool,
    created-at: uint
  }
)

;; Shipment tracking
(define-map shipments
  uint ;; shipment-id
  {
    batch-id: uint,
    from-location: (string-ascii 100),
    to-location: (string-ascii 100),
    from-holder: principal,
    to-holder: principal,
    current-holder: principal,
    status: uint,
    shipped-at: uint,
    delivered-at: (optional uint),
    estimated-delivery: uint
  }
)

;; Temperature monitoring logs
(define-map temperature-logs
  uint ;; log-id
  {
    batch-id: uint,
    shipment-id: uint,
    temperature: int,
    location: (string-ascii 100),
    recorded-by: principal,
    recorded-at: uint,
    is-violation: bool
  }
)

;; Quality check records
(define-map quality-checks
  uint ;; check-id
  {
    batch-id: uint,
    inspector: principal,
    passed: bool,
    notes: (string-ascii 200),
    checked-at: uint,
    location: (string-ascii 100)
  }
)

;; Batch to shipment mapping for tracking
(define-map batch-shipments
  uint ;; batch-id
  (list 50 uint) ;; list of shipment-ids
)

;; Batch temperature history
(define-map batch-temp-logs
  uint ;; batch-id
  (list 100 uint) ;; list of temp-log-ids
)

;; Batch quality history
(define-map batch-quality-checks
  uint ;; batch-id
  (list 20 uint) ;; list of quality-check-ids
)

;; Read-only functions

(define-read-only (get-batch-info (batch-id uint))
  (map-get? vaccine-batches batch-id)
)

(define-read-only (get-shipment-info (shipment-id uint))
  (map-get? shipments shipment-id)
)

(define-read-only (get-temperature-log (log-id uint))
  (map-get? temperature-logs log-id)
)

(define-read-only (get-quality-check (check-id uint))
  (map-get? quality-checks check-id)
)

(define-read-only (get-user-role (user principal))
  (map-get? user-roles user)
)

(define-read-only (get-batch-shipments (batch-id uint))
  (default-to (list) (map-get? batch-shipments batch-id))
)

(define-read-only (get-batch-temp-logs (batch-id uint))
  (default-to (list) (map-get? batch-temp-logs batch-id))
)

(define-read-only (get-batch-quality-checks (batch-id uint))
  (default-to (list) (map-get? batch-quality-checks batch-id))
)

(define-read-only (get-current-batch-nonce)
  (var-get batch-nonce)
)

(define-read-only (get-current-shipment-nonce)
  (var-get shipment-nonce)
)

(define-read-only (is-batch-expired (batch-id uint) (current-height uint))
  (match (get-batch-info batch-id)
    batch (> current-height (get expiry-date batch))
    false
  )
)

(define-read-only (is-temperature-valid (temperature int))
  (and (>= temperature temp-min-threshold)
       (<= temperature temp-max-threshold))
)

;; Authorization helpers

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (has-role (user principal) (required-role uint))
  (match (map-get? user-roles user)
    user-data (and (is-eq (get role user-data) required-role)
                   (get is-active user-data))
    false
  )
)

(define-private (is-manufacturer (user principal))
  (has-role user role-manufacturer)
)

(define-private (is-distributor (user principal))
  (has-role user role-distributor)
)

(define-private (is-healthcare (user principal))
  (has-role user role-healthcare)
)

(define-private (is-inspector (user principal))
  (has-role user role-inspector)
)

(define-private (is-batch-holder (batch-id uint) (user principal))
  (match (get-batch-info batch-id)
    batch (is-eq (get current-holder batch) user)
    false
  )
)

;; Public functions

;; Register a new user with a role
(define-public (register-user (user principal) (role uint) (organization (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (>= role role-manufacturer) (<= role role-inspector)) err-invalid-role)
    (asserts! (is-none (map-get? user-roles user)) err-already-registered)
    (ok (map-set user-roles user {
      role: role,
      organization: organization,
      registered-at: burn-block-height,
      is-active: true
    }))
  )
)

;; Update user active status
(define-public (update-user-status (user principal) (is-active bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? user-roles user)
      user-data (ok (map-set user-roles user (merge user-data { is-active: is-active })))
      err-not-authorized
    )
  )
)

;; Register a new vaccine batch
(define-public (register-batch 
  (vaccine-type (string-ascii 50))
  (batch-number (string-ascii 50))
  (quantity uint)
  (manufactured-date uint)
  (expiry-date uint))
  (let
    (
      (new-batch-id (+ (var-get batch-nonce) u1))
    )
    (asserts! (is-manufacturer tx-sender) err-not-authorized)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (> expiry-date manufactured-date) err-invalid-status)
    (var-set batch-nonce new-batch-id)
    (ok (map-set vaccine-batches new-batch-id {
      manufacturer: tx-sender,
      vaccine-type: vaccine-type,
      batch-number: batch-number,
      quantity: quantity,
      manufactured-date: manufactured-date,
      expiry-date: expiry-date,
      current-status: status-manufactured,
      current-holder: tx-sender,
      is-flagged: false,
      created-at: burn-block-height
    }))
  )
)

;; Create a new shipment
(define-public (create-shipment
  (batch-id uint)
  (from-location (string-ascii 100))
  (to-location (string-ascii 100))
  (to-holder principal)
  (estimated-delivery uint))
  (let
    (
      (new-shipment-id (+ (var-get shipment-nonce) u1))
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
      (current-shipments (get-batch-shipments batch-id))
    )
    (asserts! (is-batch-holder batch-id tx-sender) err-not-authorized)
    (asserts! (not (is-batch-expired batch-id burn-block-height)) err-expired-batch)
    (asserts! (not (get is-flagged batch)) err-quality-failed)
    (var-set shipment-nonce new-shipment-id)
    (map-set shipments new-shipment-id {
      batch-id: batch-id,
      from-location: from-location,
      to-location: to-location,
      from-holder: tx-sender,
      to-holder: to-holder,
      current-holder: tx-sender,
      status: status-in-transit,
      shipped-at: burn-block-height,
      delivered-at: none,
      estimated-delivery: estimated-delivery
    })
    (map-set vaccine-batches batch-id (merge batch { current-status: status-in-transit }))
    (map-set batch-shipments batch-id (unwrap-panic (as-max-len? (append current-shipments new-shipment-id) u50)))
    (ok new-shipment-id)
  )
)

;; Accept shipment delivery
(define-public (accept-delivery (shipment-id uint))
  (let
    (
      (shipment (unwrap! (get-shipment-info shipment-id) err-shipment-not-found))
      (batch (unwrap! (get-batch-info (get batch-id shipment)) err-batch-not-found))
    )
    (asserts! (is-eq tx-sender (get to-holder shipment)) err-not-authorized)
    (asserts! (is-eq (get status shipment) status-in-transit) err-invalid-status)
    (map-set shipments shipment-id (merge shipment {
      status: status-delivered,
      current-holder: tx-sender,
      delivered-at: (some burn-block-height)
    }))
    (map-set vaccine-batches (get batch-id shipment) (merge batch {
      current-status: status-delivered,
      current-holder: tx-sender
    }))
    (ok true)
  )
)

;; Reject a shipment
(define-public (reject-delivery (shipment-id uint) (reason (string-ascii 200)))
  (let
    (
      (shipment (unwrap! (get-shipment-info shipment-id) err-shipment-not-found))
      (batch (unwrap! (get-batch-info (get batch-id shipment)) err-batch-not-found))
    )
    (asserts! (is-eq tx-sender (get to-holder shipment)) err-not-authorized)
    (asserts! (is-eq (get status shipment) status-in-transit) err-invalid-status)
    (map-set shipments shipment-id (merge shipment {
      status: status-rejected,
      delivered-at: (some burn-block-height)
    }))
    (map-set vaccine-batches (get batch-id shipment) (merge batch {
      current-status: status-rejected,
      is-flagged: true
    }))
    (ok true)
  )
)

;; Record temperature reading
(define-public (record-temperature
  (batch-id uint)
  (shipment-id uint)
  (temperature int)
  (location (string-ascii 100)))
  (let
    (
      (new-log-id (+ (var-get temp-log-nonce) u1))
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
      (is-violation (not (is-temperature-valid temperature)))
      (current-logs (get-batch-temp-logs batch-id))
    )
    (asserts! (or (is-distributor tx-sender) 
                  (is-batch-holder batch-id tx-sender)) 
              err-not-authorized)
    (var-set temp-log-nonce new-log-id)
    (map-set temperature-logs new-log-id {
      batch-id: batch-id,
      shipment-id: shipment-id,
      temperature: temperature,
      location: location,
      recorded-by: tx-sender,
      recorded-at: burn-block-height,
      is-violation: is-violation
    })
    (map-set batch-temp-logs batch-id (unwrap-panic (as-max-len? (append current-logs new-log-id) u100)))
    (if is-violation
      (map-set vaccine-batches batch-id (merge batch { is-flagged: true }))
      true
    )
    (ok new-log-id)
  )
)

;; Conduct quality check
(define-public (conduct-quality-check
  (batch-id uint)
  (passed bool)
  (notes (string-ascii 200))
  (location (string-ascii 100)))
  (let
    (
      (new-check-id (+ (var-get quality-check-nonce) u1))
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
      (current-checks (get-batch-quality-checks batch-id))
    )
    (asserts! (is-inspector tx-sender) err-not-authorized)
    (var-set quality-check-nonce new-check-id)
    (map-set quality-checks new-check-id {
      batch-id: batch-id,
      inspector: tx-sender,
      passed: passed,
      notes: notes,
      checked-at: burn-block-height,
      location: location
    })
    (map-set batch-quality-checks batch-id (unwrap-panic (as-max-len? (append current-checks new-check-id) u20)))
    (if (not passed)
      (map-set vaccine-batches batch-id (merge batch { is-flagged: true }))
      true
    )
    (ok new-check-id)
  )
)

;; Update batch quantity (after distribution)
(define-public (update-batch-quantity (batch-id uint) (new-quantity uint))
  (let
    (
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
    )
    (asserts! (is-batch-holder batch-id tx-sender) err-not-authorized)
    (asserts! (<= new-quantity (get quantity batch)) err-invalid-quantity)
    (ok (map-set vaccine-batches batch-id (merge batch { quantity: new-quantity })))
  )
)

;; Flag a batch manually
(define-public (flag-batch (batch-id uint) (flag bool))
  (let
    (
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
    )
    (asserts! (or (is-inspector tx-sender) (is-contract-owner)) err-not-authorized)
    (ok (map-set vaccine-batches batch-id (merge batch { is-flagged: flag })))
  )
)

;; Transfer batch ownership (for emergency situations)
(define-public (transfer-batch-custody (batch-id uint) (new-holder principal))
  (let
    (
      (batch (unwrap! (get-batch-info batch-id) err-batch-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set vaccine-batches batch-id (merge batch { current-holder: new-holder })))
  )
)

