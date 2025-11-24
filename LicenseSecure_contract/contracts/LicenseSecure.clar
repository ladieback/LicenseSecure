;; title: LicenseSecure
;; version: 1.0.0
;; summary: A secure escrow contract for professional license transfers with tokenized payments
;; description: Enables the secure transfer of professional licenses with escrowed funds
;;              that are released only after off-chain verification is completed.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-state (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-amount (err u107))

;; License escrow states
(define-constant state-pending u1)
(define-constant state-verified u2)
(define-constant state-completed u3)
(define-constant state-cancelled u4)
(define-constant state-disputed u5)

;; data vars
(define-data-var escrow-counter uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (250 basis points)

;; data maps
(define-map escrows
  { escrow-id: uint }
  {
    seller: principal,
    buyer: principal,
    license-id: (string-ascii 100),
    amount: uint,
    state: uint,
    verifier: (optional principal),
    created-at: uint,
    verified-at: (optional uint),
    completed-at: (optional uint)
  }
)

(define-map license-metadata
  { license-id: (string-ascii 100) }
  {
    license-type: (string-ascii 50),
    issuing-authority: (string-ascii 100),
    expiry-date: uint,
    metadata-uri: (string-ascii 256)
  }
)

(define-map authorized-verifiers
  { verifier: principal }
  { active: bool }
)

(define-map user-escrow-history
  { user: principal, index: uint }
  { escrow-id: uint }
)

(define-map user-escrow-count
  { user: principal }
  { count: uint }
)

;; private functions

(define-private (get-next-escrow-id)
  (let ((current-id (var-get escrow-counter)))
    (var-set escrow-counter (+ current-id u1))
    current-id
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

(define-private (add-to-user-history (user principal) (escrow-id uint))
  (let (
    (current-count (default-to u0 (get count (map-get? user-escrow-count { user: user }))))
  )
    (map-set user-escrow-history { user: user, index: current-count } { escrow-id: escrow-id })
    (map-set user-escrow-count { user: user } { count: (+ current-count u1) })
    true
  )
)

;; public functions

;; Initialize a verifier (only contract owner)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-verifiers { verifier: verifier } { active: true }))
  )
)

;; Remove a verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-verifiers { verifier: verifier } { active: false }))
  )
)

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (ok (var-set platform-fee-percentage new-fee))
  )
)

;; Register license metadata
(define-public (register-license-metadata
    (license-id (string-ascii 100))
    (license-type (string-ascii 50))
    (issuing-authority (string-ascii 100))
    (expiry-date uint)
    (metadata-uri (string-ascii 256)))
  (begin
    (asserts! (is-none (map-get? license-metadata { license-id: license-id })) err-already-exists)
    (ok (map-set license-metadata
      { license-id: license-id }
      {
        license-type: license-type,
        issuing-authority: issuing-authority,
        expiry-date: expiry-date,
        metadata-uri: metadata-uri
      }
    ))
  )
)

;; Create a new escrow for license transfer
(define-public (create-escrow
    (buyer principal)
    (license-id (string-ascii 100))
    (amount uint)
    (verifier (optional principal)))
  (let (
    (escrow-id (get-next-escrow-id))
    (seller tx-sender)
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? license-metadata { license-id: license-id })) err-not-found)

    ;; Verify verifier is authorized if provided
    (asserts!
      (or
        (is-none verifier)
        (default-to false (get active (map-get? authorized-verifiers { verifier: (unwrap-panic verifier) })))
      )
      err-unauthorized
    )

    (map-set escrows
      { escrow-id: escrow-id }
      {
        seller: seller,
        buyer: buyer,
        license-id: license-id,
        amount: amount,
        state: state-pending,
        verifier: verifier,
        created-at: stacks-block-height,
        verified-at: none,
        completed-at: none
      }
    )

    (add-to-user-history seller escrow-id)
    (add-to-user-history buyer escrow-id)

    (ok escrow-id)
  )
)

;; Buyer deposits funds into escrow
(define-public (deposit-funds (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    (amount (get amount escrow))
  )
    (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized)
    (asserts! (is-eq (get state escrow) state-pending) err-invalid-state)

    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    (ok true)
  )
)

;; Verifier confirms off-chain verification
(define-public (verify-license (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    (verifier-principal (unwrap! (get verifier escrow) err-unauthorized))
  )
    (asserts! (is-eq tx-sender verifier-principal) err-unauthorized)
    (asserts! (is-eq (get state escrow) state-pending) err-invalid-state)

    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow {
        state: state-verified,
        verified-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Release funds to seller after verification
(define-public (release-funds (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    (amount (get amount escrow))
    (platform-fee (calculate-platform-fee amount))
    (seller-amount (- amount platform-fee))
  )
    ;; Can be called by buyer or verifier
    (asserts!
      (or
        (is-eq tx-sender (get buyer escrow))
        (is-eq (some tx-sender) (get verifier escrow))
      )
      err-unauthorized
    )
    (asserts! (is-eq (get state escrow) state-verified) err-invalid-state)

    ;; Transfer funds to seller (minus platform fee)
    (try! (as-contract (stx-transfer? seller-amount tx-sender (get seller escrow))))

    ;; Transfer platform fee to contract owner
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))

    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow {
        state: state-completed,
        completed-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Cancel escrow and refund buyer (only before verification)
(define-public (cancel-escrow (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    (amount (get amount escrow))
  )
    ;; Can be cancelled by seller or buyer
    (asserts!
      (or
        (is-eq tx-sender (get seller escrow))
        (is-eq tx-sender (get buyer escrow))
      )
      err-unauthorized
    )
    (asserts! (is-eq (get state escrow) state-pending) err-invalid-state)

    ;; Refund buyer
    (try! (as-contract (stx-transfer? amount tx-sender (get buyer escrow))))

    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow { state: state-cancelled })
    )

    (ok true)
  )
)

;; Raise a dispute (only buyer can dispute after verification)
(define-public (raise-dispute (escrow-id uint))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized)
    (asserts! (is-eq (get state escrow) state-verified) err-invalid-state)

    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow { state: state-disputed })
    )

    (ok true)
  )
)

;; Resolve dispute (only contract owner)
(define-public (resolve-dispute (escrow-id uint) (refund-buyer bool))
  (let (
    (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    (amount (get amount escrow))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get state escrow) state-disputed) err-invalid-state)

    (if refund-buyer
      ;; Refund to buyer
      (try! (as-contract (stx-transfer? amount tx-sender (get buyer escrow))))
      ;; Pay to seller (minus platform fee)
      (let (
        (platform-fee (calculate-platform-fee amount))
        (seller-amount (- amount platform-fee))
      )
        (try! (as-contract (stx-transfer? seller-amount tx-sender (get seller escrow))))
        (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
      )
    )

    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow {
        state: state-completed,
        completed-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; read only functions

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
  (ok (map-get? escrows { escrow-id: escrow-id }))
)

;; Get license metadata
(define-read-only (get-license-metadata (license-id (string-ascii 100)))
  (ok (map-get? license-metadata { license-id: license-id }))
)

;; Check if a principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
  (ok (default-to false (get active (map-get? authorized-verifiers { verifier: verifier }))))
)

;; Get user's escrow count
(define-read-only (get-user-escrow-count (user principal))
  (ok (default-to u0 (get count (map-get? user-escrow-count { user: user }))))
)

;; Get user's escrow by index
(define-read-only (get-user-escrow-at-index (user principal) (index uint))
  (ok (map-get? user-escrow-history { user: user, index: index }))
)

;; Get current platform fee percentage
(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

;; Get total escrow count
(define-read-only (get-total-escrow-count)
  (ok (var-get escrow-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
