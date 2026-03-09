;; NGO Supply Chain Tracker
;; A comprehensive system for tracking humanitarian supplies from donors to beneficiaries

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-quantity (err u105))
(define-constant err-beneficiary-not-found (err u106))
(define-constant err-checkpoint-not-found (err u107))
(define-constant err-invalid-transition (err u108))
(define-constant err-donor-not-verified (err u109))

;; Supply Status Constants
(define-constant status-pledged u1)
(define-constant status-received u2)
(define-constant status-in-storage u3)
(define-constant status-in-transit u4)
(define-constant status-at-distribution u5)
(define-constant status-delivered u6)
(define-constant status-verified u7)

;; Supply Category Constants
(define-constant category-food u1)
(define-constant category-medicine u2)
(define-constant category-clothing u3)
(define-constant category-equipment u4)
(define-constant category-shelter u5)
(define-constant category-water u6)

;; Data Variables
(define-data-var donor-count uint u0)
(define-data-var supply-count uint u0)
(define-data-var beneficiary-count uint u0)
(define-data-var checkpoint-count uint u0)
(define-data-var movement-count uint u0)

;; Data Maps

;; Donor Registry
(define-map donors
  { donor-id: uint }
  {
    donor-address: principal,
    organization-name: (string-ascii 100),
    contact-info: (string-ascii 200),
    total-pledged: uint,
    total-delivered: uint,
    verified: bool,
    reputation-score: uint,
    registration-height: uint
  }
)

;; Donor Address Lookup
(define-map donor-addresses
  { address: principal }
  { donor-id: uint }
)

;; Supply Records
(define-map supplies
  { supply-id: uint }
  {
    tracking-number: (string-ascii 50),
    category: uint,
    description: (string-ascii 200),
    quantity: uint,
    unit: (string-ascii 20),
    donor-id: uint,
    current-checkpoint: uint,
    current-status: uint,
    beneficiary-id: (optional uint),
    created-height: uint,
    last-updated: uint,
    handler: principal
  }
)

;; Beneficiary Registry
(define-map beneficiaries
  { beneficiary-id: uint }
  {
    beneficiary-address: principal,
    location: (string-ascii 100),
    demographic-info: (string-ascii 200),
    verified: bool,
    total-aid-received: uint,
    registration-height: uint,
    needs-assessment: (string-ascii 300)
  }
)

;; Beneficiary Address Lookup
(define-map beneficiary-addresses
  { address: principal }
  { beneficiary-id: uint }
)

;; Checkpoint Registry
(define-map checkpoints
  { checkpoint-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    facility-type: (string-ascii 50),
    operating-org: (string-ascii 100),
    capacity: uint,
    manager: principal,
    active: bool
  }
)

;; Supply Movement History
(define-map supply-movements
  { movement-id: uint }
  {
    supply-id: uint,
    from-checkpoint: uint,
    to-checkpoint: uint,
    status-change: uint,
    handler: principal,
    timestamp: uint,
    notes: (string-ascii 200)
  }
)

;; Supply Movement Index (track movements per supply)
(define-map supply-movement-index
  { supply-id: uint, movement-number: uint }
  { movement-id: uint }
)

;; Track movement count per supply
(define-map supply-movement-counts
  { supply-id: uint }
  { count: uint }
)

;; NGO Staff Registry
(define-map ngo-staff
  { staff-address: principal }
  {
    authorized: bool,
    name: (string-ascii 100),
    role: (string-ascii 50),
    assigned-checkpoint: uint
  }
)

;; Delivery Confirmations
(define-map delivery-confirmations
  { supply-id: uint }
  {
    beneficiary-confirmed: bool,
    confirmation-height: uint,
    feedback: (string-ascii 300)
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-staff)
  (match (map-get? ngo-staff { staff-address: tx-sender })
    staff (get authorized staff)
    false
  )
)

(define-private (is-valid-status (status uint))
  (and (>= status status-pledged) (<= status status-verified))
)

(define-private (is-valid-category (category uint))
  (and (>= category category-food) (<= category category-water))
)

(define-private (increment-donor-count)
  (let ((current (var-get donor-count)))
    (var-set donor-count (+ current u1))
    current
  )
)

(define-private (increment-supply-count)
  (let ((current (var-get supply-count)))
    (var-set supply-count (+ current u1))
    current
  )
)

(define-private (increment-beneficiary-count)
  (let ((current (var-get beneficiary-count)))
    (var-set beneficiary-count (+ current u1))
    current
  )
)

(define-private (increment-checkpoint-count)
  (let ((current (var-get checkpoint-count)))
    (var-set checkpoint-count (+ current u1))
    current
  )
)

(define-private (increment-movement-count)
  (let ((current (var-get movement-count)))
    (var-set movement-count (+ current u1))
    current
  )
)

;; Public Functions

;; Register a new donor
(define-public (register-donor (org-name (string-ascii 100)) (contact (string-ascii 200)))
  (let
    (
      (new-id (increment-donor-count))
    )
    (asserts! (is-none (map-get? donor-addresses { address: tx-sender })) err-already-exists)
    (map-set donors
      { donor-id: new-id }
      {
        donor-address: tx-sender,
        organization-name: org-name,
        contact-info: contact,
        total-pledged: u0,
        total-delivered: u0,
        verified: false,
        reputation-score: u100,
        registration-height: stacks-block-height
      }
    )
    (map-set donor-addresses { address: tx-sender } { donor-id: new-id })
    (ok new-id)
  )
)

;; Verify a donor (admin only)
(define-public (verify-donor (donor-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? donors { donor-id: donor-id })
      donor
      (begin
        (map-set donors
          { donor-id: donor-id }
          (merge donor { verified: true })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Pledge a donation
(define-public (pledge-donation (donor-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-quantity)
    (match (map-get? donors { donor-id: donor-id })
      donor
      (begin
        (asserts! (is-eq (get donor-address donor) tx-sender) err-unauthorized)
        (map-set donors
          { donor-id: donor-id }
          (merge donor { total-pledged: (+ (get total-pledged donor) amount) })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Create a new supply record
(define-public (create-supply 
  (tracking-num (string-ascii 50))
  (category uint)
  (description (string-ascii 200))
  (quantity uint)
  (unit (string-ascii 20))
  (donor-id uint)
  (checkpoint-id uint))
  (let
    (
      (new-supply-id (increment-supply-count))
    )
    (asserts! (or (is-contract-owner) (is-authorized-staff)) err-unauthorized)
    (asserts! (is-valid-category category) err-invalid-status)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (is-some (map-get? donors { donor-id: donor-id })) err-not-found)
    (asserts! (is-some (map-get? checkpoints { checkpoint-id: checkpoint-id })) err-checkpoint-not-found)
    (map-set supplies
      { supply-id: new-supply-id }
      {
        tracking-number: tracking-num,
        category: category,
        description: description,
        quantity: quantity,
        unit: unit,
        donor-id: donor-id,
        current-checkpoint: checkpoint-id,
        current-status: status-received,
        beneficiary-id: none,
        created-height: stacks-block-height,
        last-updated: stacks-block-height,
        handler: tx-sender
      }
    )
    (map-set supply-movement-counts { supply-id: new-supply-id } { count: u0 })
    (ok new-supply-id)
  )
)

;; Update supply location and status
(define-public (update-supply-location
  (supply-id uint)
  (new-checkpoint uint)
  (new-status uint)
  (notes (string-ascii 200)))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-staff)) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    (asserts! (is-some (map-get? checkpoints { checkpoint-id: new-checkpoint })) err-checkpoint-not-found)
    (match (map-get? supplies { supply-id: supply-id })
      supply
      (let
        (
          (movement-id (increment-movement-count))
          (current-movement-count (default-to u0 (get count (map-get? supply-movement-counts { supply-id: supply-id }))))
          (new-movement-count (+ current-movement-count u1))
        )
        (map-set supply-movements
          { movement-id: movement-id }
          {
            supply-id: supply-id,
            from-checkpoint: (get current-checkpoint supply),
            to-checkpoint: new-checkpoint,
            status-change: new-status,
            handler: tx-sender,
            timestamp: stacks-block-height,
            notes: notes
          }
        )
        (map-set supply-movement-index
          { supply-id: supply-id, movement-number: new-movement-count }
          { movement-id: movement-id }
        )
        (map-set supply-movement-counts
          { supply-id: supply-id }
          { count: new-movement-count }
        )
        (map-set supplies
          { supply-id: supply-id }
          (merge supply {
            current-checkpoint: new-checkpoint,
            current-status: new-status,
            last-updated: stacks-block-height,
            handler: tx-sender
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Register a beneficiary
(define-public (register-beneficiary
  (location (string-ascii 100))
  (demographic (string-ascii 200))
  (needs (string-ascii 300)))
  (let
    (
      (new-id (increment-beneficiary-count))
    )
    (asserts! (is-none (map-get? beneficiary-addresses { address: tx-sender })) err-already-exists)
    (map-set beneficiaries
      { beneficiary-id: new-id }
      {
        beneficiary-address: tx-sender,
        location: location,
        demographic-info: demographic,
        verified: false,
        total-aid-received: u0,
        registration-height: stacks-block-height,
        needs-assessment: needs
      }
    )
    (map-set beneficiary-addresses { address: tx-sender } { beneficiary-id: new-id })
    (ok new-id)
  )
)

;; Verify a beneficiary (admin only)
(define-public (verify-beneficiary (beneficiary-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
      beneficiary
      (begin
        (map-set beneficiaries
          { beneficiary-id: beneficiary-id }
          (merge beneficiary { verified: true })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Record distribution to beneficiary
(define-public (record-distribution (supply-id uint) (beneficiary-id uint))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-staff)) err-unauthorized)
    (asserts! (is-some (map-get? beneficiaries { beneficiary-id: beneficiary-id })) err-beneficiary-not-found)
    (match (map-get? supplies { supply-id: supply-id })
      supply
      (begin
        (map-set supplies
          { supply-id: supply-id }
          (merge supply {
            current-status: status-delivered,
            beneficiary-id: (some beneficiary-id),
            last-updated: stacks-block-height
          })
        )
        (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
          beneficiary
          (begin
            (map-set beneficiaries
              { beneficiary-id: beneficiary-id }
              (merge beneficiary {
                total-aid-received: (+ (get total-aid-received beneficiary) (get quantity supply))
              })
            )
            (ok true)
          )
          err-beneficiary-not-found
        )
      )
      err-not-found
    )
  )
)

;; Verify delivery by beneficiary
(define-public (verify-delivery (supply-id uint) (feedback (string-ascii 300)))
  (match (map-get? supplies { supply-id: supply-id })
    supply
    (let
      (
        (beneficiary-id-opt (get beneficiary-id supply))
      )
      (asserts! (is-some beneficiary-id-opt) err-beneficiary-not-found)
      (let
        (
          (beneficiary-id (unwrap-panic beneficiary-id-opt))
        )
        (match (map-get? beneficiaries { beneficiary-id: beneficiary-id })
          beneficiary
          (begin
            (asserts! (is-eq (get beneficiary-address beneficiary) tx-sender) err-unauthorized)
            (map-set supplies
              { supply-id: supply-id }
              (merge supply { current-status: status-verified })
            )
            (map-set delivery-confirmations
              { supply-id: supply-id }
              {
                beneficiary-confirmed: true,
                confirmation-height: stacks-block-height,
                feedback: feedback
              }
            )
            (ok true)
          )
          err-beneficiary-not-found
        )
      )
    )
    err-not-found
  )
)

;; Add a checkpoint
(define-public (add-checkpoint
  (name (string-ascii 100))
  (location (string-ascii 200))
  (facility-type (string-ascii 50))
  (operating-org (string-ascii 100))
  (capacity uint))
  (let
    (
      (new-id (increment-checkpoint-count))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set checkpoints
      { checkpoint-id: new-id }
      {
        name: name,
        location: location,
        facility-type: facility-type,
        operating-org: operating-org,
        capacity: capacity,
        manager: tx-sender,
        active: true
      }
    )
    (ok new-id)
  )
)

;; Authorize NGO staff
(define-public (authorize-staff
  (staff-address principal)
  (staff-name (string-ascii 100))
  (role (string-ascii 50))
  (checkpoint-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set ngo-staff
      { staff-address: staff-address }
      {
        authorized: true,
        name: staff-name,
        role: role,
        assigned-checkpoint: checkpoint-id
      }
    )
    (ok true)
  )
)

;; Revoke staff authorization
(define-public (revoke-staff-authorization (staff-address principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? ngo-staff { staff-address: staff-address })
      staff
      (begin
        (map-set ngo-staff
          { staff-address: staff-address }
          (merge staff { authorized: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only Functions

;; Get donor information
(define-read-only (get-donor-info (donor-id uint))
  (ok (map-get? donors { donor-id: donor-id }))
)

;; Get donor ID by address
(define-read-only (get-donor-id-by-address (address principal))
  (ok (map-get? donor-addresses { address: address }))
)

;; Get supply status
(define-read-only (get-supply-status (supply-id uint))
  (ok (map-get? supplies { supply-id: supply-id }))
)

;; Get beneficiary information
(define-read-only (get-beneficiary-info (beneficiary-id uint))
  (ok (map-get? beneficiaries { beneficiary-id: beneficiary-id }))
)

;; Get beneficiary ID by address
(define-read-only (get-beneficiary-id-by-address (address principal))
  (ok (map-get? beneficiary-addresses { address: address }))
)

;; Get checkpoint details
(define-read-only (get-checkpoint-details (checkpoint-id uint))
  (ok (map-get? checkpoints { checkpoint-id: checkpoint-id }))
)

;; Get supply movement
(define-read-only (get-supply-movement (movement-id uint))
  (ok (map-get? supply-movements { movement-id: movement-id }))
)

;; Get supply movement by index
(define-read-only (get-supply-movement-by-index (supply-id uint) (movement-number uint))
  (match (map-get? supply-movement-index { supply-id: supply-id, movement-number: movement-number })
    index
    (ok (map-get? supply-movements { movement-id: (get movement-id index) }))
    (ok none)
  )
)

;; Get total movements for a supply
(define-read-only (get-supply-movement-count (supply-id uint))
  (ok (map-get? supply-movement-counts { supply-id: supply-id }))
)

;; Get delivery confirmation
(define-read-only (get-delivery-confirmation (supply-id uint))
  (ok (map-get? delivery-confirmations { supply-id: supply-id }))
)

;; Get staff authorization status
(define-read-only (get-staff-info (staff-address principal))
  (ok (map-get? ngo-staff { staff-address: staff-address }))
)

;; Get total counts
(define-read-only (get-donor-count)
  (ok (var-get donor-count))
)

(define-read-only (get-supply-count)
  (ok (var-get supply-count))
)

(define-read-only (get-beneficiary-count)
  (ok (var-get beneficiary-count))
)

(define-read-only (get-checkpoint-count)
  (ok (var-get checkpoint-count))
)

(define-read-only (get-movement-count)
  (ok (var-get movement-count))
)

;; Calculate donor statistics
(define-read-only (get-donor-statistics (donor-id uint))
  (match (map-get? donors { donor-id: donor-id })
    donor
    (ok {
      total-pledged: (get total-pledged donor),
      total-delivered: (get total-delivered donor),
      fulfillment-rate: (if (> (get total-pledged donor) u0)
        (/ (* (get total-delivered donor) u100) (get total-pledged donor))
        u0
      ),
      reputation-score: (get reputation-score donor)
    })
    err-not-found
  )
)

;; title: supply-tracker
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

