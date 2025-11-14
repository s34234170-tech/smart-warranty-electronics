;; Smart Warranty Manager for Electronics
;; Manages warranty registration, transfers, and claims for electronic devices

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WARRANTY-NOT-FOUND (err u101))
(define-constant ERR-CLAIM-NOT-FOUND (err u102))
(define-constant ERR-INVALID-WARRANTY (err u103))
(define-constant ERR-WARRANTY-EXPIRED (err u104))
(define-constant ERR-NOT-WARRANTY-OWNER (err u105))
(define-constant ERR-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-STATUS (err u107))
(define-constant ERR-INVALID-TRANSFER (err u108))
(define-constant ERR-INVALID-PARAMETERS (err u109))

;; Warranty Status Constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-EXPIRED u2)
(define-constant STATUS-VOIDED u3)
(define-constant STATUS-TRANSFERRED u4)

;; Claim Status Constants
(define-constant CLAIM-PENDING u1)
(define-constant CLAIM-APPROVED u2)
(define-constant CLAIM-REJECTED u3)
(define-constant CLAIM-COMPLETED u4)

;; Data Variables
(define-data-var warranty-nonce uint u0)
(define-data-var claim-nonce uint u0)

;; Data Maps
(define-map warranties
  uint
  {
    device-serial: (string-ascii 64),
    device-model: (string-ascii 64),
    manufacturer: (string-ascii 64),
    owner: principal,
    issuer: principal,
    issue-date: uint,
    expiration-date: uint,
    coverage-terms: (string-ascii 256),
    status: uint,
    transfer-count: uint
  }
)

(define-map warranty-by-serial
  (string-ascii 64)
  uint
)

(define-map claims
  uint
  {
    warranty-id: uint,
    claimant: principal,
    claim-date: uint,
    issue-description: (string-ascii 256),
    issue-category: (string-ascii 64),
    status: uint,
    resolution-notes: (string-ascii 256),
    resolution-date: (optional uint)
  }
)

(define-map warranty-claims-list
  uint
  (list 50 uint)
)

(define-map authorized-issuers
  principal
  bool
)

(define-map transfer-history
  { warranty-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-issuer)
  (or 
    (is-contract-owner)
    (default-to false (map-get? authorized-issuers tx-sender))
  )
)

;; Administrative Functions
(define-public (add-authorized-issuer (issuer principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-issuers issuer true))
  )
)

(define-public (remove-authorized-issuer (issuer principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-issuers issuer))
  )
)

;; Warranty Registration
(define-public (register-warranty
  (device-serial (string-ascii 64))
  (device-model (string-ascii 64))
  (manufacturer (string-ascii 64))
  (owner principal)
  (coverage-months uint)
  (coverage-terms (string-ascii 256))
)
  (let
    (
      (warranty-id (+ (var-get warranty-nonce) u1))
      (current-height stacks-block-height)
      (expiration-height (+ current-height (* coverage-months u144 u30)))
    )
    (asserts! (is-authorized-issuer) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? warranty-by-serial device-serial)) ERR-ALREADY-EXISTS)
    (asserts! (> coverage-months u0) ERR-INVALID-PARAMETERS)
    
    (map-set warranties warranty-id {
      device-serial: device-serial,
      device-model: device-model,
      manufacturer: manufacturer,
      owner: owner,
      issuer: tx-sender,
      issue-date: current-height,
      expiration-date: expiration-height,
      coverage-terms: coverage-terms,
      status: STATUS-ACTIVE,
      transfer-count: u0
    })
    
    (map-set warranty-by-serial device-serial warranty-id)
    (var-set warranty-nonce warranty-id)
    (ok warranty-id)
  )
)

;; Warranty Transfer
(define-public (transfer-warranty (warranty-id uint) (new-owner principal))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (current-owner (get owner warranty))
      (transfer-count (get transfer-count warranty))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-WARRANTY-OWNER)
    (asserts! (not (is-eq new-owner current-owner)) ERR-INVALID-TRANSFER)
    (asserts! (is-eq (get status warranty) STATUS-ACTIVE) ERR-INVALID-WARRANTY)
    
    (map-set transfer-history 
      { warranty-id: warranty-id, transfer-index: transfer-count }
      {
        from: current-owner,
        to: new-owner,
        transfer-date: stacks-block-height
      }
    )
    
    (map-set warranties warranty-id 
      (merge warranty {
        owner: new-owner,
        transfer-count: (+ transfer-count u1)
      })
    )
    
    (ok true)
  )
)

;; Update Warranty Status
(define-public (update-warranty-status (warranty-id uint) (new-status uint))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
    )
    (asserts! (is-authorized-issuer) ERR-NOT-AUTHORIZED)
    (asserts! 
      (or 
        (is-eq new-status STATUS-ACTIVE)
        (is-eq new-status STATUS-EXPIRED)
        (is-eq new-status STATUS-VOIDED)
      )
      ERR-INVALID-STATUS
    )
    
    (ok (map-set warranties warranty-id (merge warranty { status: new-status })))
  )
)

;; Extend Warranty
(define-public (extend-warranty (warranty-id uint) (additional-months uint))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (additional-blocks (* additional-months u144 u30))
    )
    (asserts! (is-authorized-issuer) ERR-NOT-AUTHORIZED)
    (asserts! (> additional-months u0) ERR-INVALID-PARAMETERS)
    
    (ok (map-set warranties warranty-id 
      (merge warranty {
        expiration-date: (+ (get expiration-date warranty) additional-blocks)
      })
    ))
  )
)

;; Submit Claim
(define-public (submit-claim
  (warranty-id uint)
  (issue-description (string-ascii 256))
  (issue-category (string-ascii 64))
)
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (claim-id (+ (var-get claim-nonce) u1))
      (existing-claims (default-to (list) (map-get? warranty-claims-list warranty-id)))
    )
    (asserts! (is-eq tx-sender (get owner warranty)) ERR-NOT-WARRANTY-OWNER)
    (asserts! (is-eq (get status warranty) STATUS-ACTIVE) ERR-INVALID-WARRANTY)
    (asserts! (<= stacks-block-height (get expiration-date warranty)) ERR-WARRANTY-EXPIRED)
    
    (map-set claims claim-id {
      warranty-id: warranty-id,
      claimant: tx-sender,
      claim-date: stacks-block-height,
      issue-description: issue-description,
      issue-category: issue-category,
      status: CLAIM-PENDING,
      resolution-notes: "",
      resolution-date: none
    })
    
    (map-set warranty-claims-list warranty-id (unwrap-panic (as-max-len? (append existing-claims claim-id) u50)))
    (var-set claim-nonce claim-id)
    (ok claim-id)
  )
)

;; Update Claim Status
(define-public (update-claim-status
  (claim-id uint)
  (new-status uint)
  (resolution-notes (string-ascii 256))
)
  (let
    (
      (claim (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
    )
    (asserts! (is-authorized-issuer) ERR-NOT-AUTHORIZED)
    (asserts!
      (or
        (is-eq new-status CLAIM-PENDING)
        (is-eq new-status CLAIM-APPROVED)
        (is-eq new-status CLAIM-REJECTED)
        (is-eq new-status CLAIM-COMPLETED)
      )
      ERR-INVALID-STATUS
    )
    
    (ok (map-set claims claim-id 
      (merge claim {
        status: new-status,
        resolution-notes: resolution-notes,
        resolution-date: (some stacks-block-height)
      })
    ))
  )
)

;; Read-Only Functions
(define-read-only (get-warranty-info (warranty-id uint))
  (ok (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
)

(define-read-only (get-warranty-by-serial (device-serial (string-ascii 64)))
  (let
    (
      (warranty-id (unwrap! (map-get? warranty-by-serial device-serial) ERR-WARRANTY-NOT-FOUND))
    )
    (ok (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
  )
)

(define-read-only (get-warranty-owner (warranty-id uint))
  (ok (get owner (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND)))
)

(define-read-only (verify-warranty-active (warranty-id uint))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
    )
    (ok (and
      (is-eq (get status warranty) STATUS-ACTIVE)
      (<= stacks-block-height (get expiration-date warranty))
    ))
  )
)

(define-read-only (get-claim-details (claim-id uint))
  (ok (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
)

(define-read-only (get-claims-by-warranty (warranty-id uint))
  (ok (default-to (list) (map-get? warranty-claims-list warranty-id)))
)

(define-read-only (get-transfer-history (warranty-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { warranty-id: warranty-id, transfer-index: transfer-index }))
)

(define-read-only (is-issuer-authorized (issuer principal))
  (ok (or 
    (is-eq issuer CONTRACT-OWNER)
    (default-to false (map-get? authorized-issuers issuer))
  ))
)

(define-read-only (get-warranty-nonce)
  (ok (var-get warranty-nonce))
)

(define-read-only (get-claim-nonce)
  (ok (var-get claim-nonce))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: warranty-manager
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

