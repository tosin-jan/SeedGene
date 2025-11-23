;; title: SeedGene
;; version: 1.0.0
;; summary: Tokenized agricultural seed batches with genetic verification
;; description: NFT-based system for tracking seed batches with on-chain genetic
;;              verification data and verifiable origin metadata

;; traits
;;

;; token definitions
(define-non-fungible-token seed-batch uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BATCH-NOT-FOUND (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-BATCH-ID (err u103))
(define-constant ERR-NOT-BATCH-OWNER (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-NOT-VERIFIER (err u106))
(define-constant ERR-INVALID-INPUT (err u107))
(define-constant ERR-BATCH-LOCKED (err u108))

;; data vars
(define-data-var last-batch-id uint u0)
(define-data-var total-batches uint u0)

;; data maps

;; Seed batch metadata
(define-map seed-batches
  { batch-id: uint }
  {
    seed-type: (string-ascii 64),
    variety-name: (string-ascii 128),
    quantity-kg: uint,
    harvest-date: uint,
    origin-country: (string-ascii 64),
    origin-region: (string-ascii 128),
    farm-id: (string-ascii 64),
    creator: principal,
    created-at: uint,
    is-locked: bool
  }
)

;; Genetic verification data
(define-map genetic-data
  { batch-id: uint }
  {
    dna-hash: (buff 32),
    gene-markers: (string-ascii 256),
    purity-percentage: uint,
    germination-rate: uint,
    disease-resistance-score: uint,
    verified: bool,
    verifier: (optional principal),
    verification-date: (optional uint)
  }
)

;; Authorized verifiers
(define-map authorized-verifiers
  { verifier: principal }
  { is-active: bool, name: (string-ascii 128) }
)

;; Batch transfer history
(define-map transfer-history
  { batch-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint,
    notes: (string-ascii 256)
  }
)

;; Transfer count per batch
(define-map batch-transfer-count
  { batch-id: uint }
  { count: uint }
)

;; public functions

;; Register a new seed batch
(define-public (register-batch
    (seed-type (string-ascii 64))
    (variety-name (string-ascii 128))
    (quantity-kg uint)
    (harvest-date uint)
    (origin-country (string-ascii 64))
    (origin-region (string-ascii 128))
    (farm-id (string-ascii 64))
    (dna-hash (buff 32))
    (gene-markers (string-ascii 256))
    (purity-percentage uint)
    (germination-rate uint)
    (disease-resistance-score uint)
  )
  (let
    (
      (new-batch-id (+ (var-get last-batch-id) u1))
    )
    ;; Validate inputs
    (asserts! (> quantity-kg u0) ERR-INVALID-INPUT)
    (asserts! (<= purity-percentage u100) ERR-INVALID-INPUT)
    (asserts! (<= germination-rate u100) ERR-INVALID-INPUT)
    (asserts! (<= disease-resistance-score u100) ERR-INVALID-INPUT)

    ;; Mint the NFT
    (try! (nft-mint? seed-batch new-batch-id tx-sender))

    ;; Store batch metadata
    (map-set seed-batches
      { batch-id: new-batch-id }
      {
        seed-type: seed-type,
        variety-name: variety-name,
        quantity-kg: quantity-kg,
        harvest-date: harvest-date,
        origin-country: origin-country,
        origin-region: origin-region,
        farm-id: farm-id,
        creator: tx-sender,
        created-at: stacks-block-height,
        is-locked: false
      }
    )

    ;; Store genetic data
    (map-set genetic-data
      { batch-id: new-batch-id }
      {
        dna-hash: dna-hash,
        gene-markers: gene-markers,
        purity-percentage: purity-percentage,
        germination-rate: germination-rate,
        disease-resistance-score: disease-resistance-score,
        verified: false,
        verifier: none,
        verification-date: none
      }
    )

    ;; Initialize transfer count
    (map-set batch-transfer-count
      { batch-id: new-batch-id }
      { count: u0 }
    )

    ;; Update counters
    (var-set last-batch-id new-batch-id)
    (var-set total-batches (+ (var-get total-batches) u1))

    (ok new-batch-id)
  )
)

;; Transfer a seed batch to a new owner
(define-public (transfer-batch (batch-id uint) (recipient principal) (notes (string-ascii 256)))
  (let
    (
      (batch-data (unwrap! (map-get? seed-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
      (current-owner (unwrap! (nft-get-owner? seed-batch batch-id) ERR-BATCH-NOT-FOUND))
      (transfer-count-data (default-to { count: u0 } (map-get? batch-transfer-count { batch-id: batch-id })))
      (new-transfer-index (get count transfer-count-data))
    )
    ;; Verify sender is the owner
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-BATCH-OWNER)
    ;; Check batch is not locked
    (asserts! (not (get is-locked batch-data)) ERR-BATCH-LOCKED)

    ;; Transfer NFT
    (try! (nft-transfer? seed-batch batch-id tx-sender recipient))

    ;; Record transfer history
    (map-set transfer-history
      { batch-id: batch-id, transfer-index: new-transfer-index }
      {
        from: tx-sender,
        to: recipient,
        timestamp: stacks-block-height,
        notes: notes
      }
    )

    ;; Update transfer count
    (map-set batch-transfer-count
      { batch-id: batch-id }
      { count: (+ new-transfer-index u1) }
    )

    (ok true)
  )
)

;; Add an authorized verifier (contract owner only)
(define-public (add-verifier (verifier principal) (name (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers
      { verifier: verifier }
      { is-active: true, name: name }
    )
    (ok true)
  )
)

;; Remove an authorized verifier (contract owner only)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete authorized-verifiers { verifier: verifier })
    (ok true)
  )
)

;; Verify genetic data for a batch (authorized verifiers only)
(define-public (verify-batch (batch-id uint))
  (let
    (
      (verifier-data (unwrap! (map-get? authorized-verifiers { verifier: tx-sender }) ERR-NOT-VERIFIER))
      (current-genetic-data (unwrap! (map-get? genetic-data { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
    )
    ;; Check verifier is active
    (asserts! (get is-active verifier-data) ERR-NOT-VERIFIER)
    ;; Check not already verified
    (asserts! (not (get verified current-genetic-data)) ERR-ALREADY-VERIFIED)

    ;; Update verification status
    (map-set genetic-data
      { batch-id: batch-id }
      (merge current-genetic-data {
        verified: true,
        verifier: (some tx-sender),
        verification-date: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Lock a batch (prevents further transfers)
(define-public (lock-batch (batch-id uint))
  (let
    (
      (batch-data (unwrap! (map-get? seed-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
      (current-owner (unwrap! (nft-get-owner? seed-batch batch-id) ERR-BATCH-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-BATCH-OWNER)
    (asserts! (not (get is-locked batch-data)) ERR-BATCH-LOCKED)

    (map-set seed-batches
      { batch-id: batch-id }
      (merge batch-data { is-locked: true })
    )

    (ok true)
  )
)

;; Update genetic data (batch owner only, before verification)
(define-public (update-genetic-data
    (batch-id uint)
    (dna-hash (buff 32))
    (gene-markers (string-ascii 256))
    (purity-percentage uint)
    (germination-rate uint)
    (disease-resistance-score uint)
  )
  (let
    (
      (current-genetic-data (unwrap! (map-get? genetic-data { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
      (current-owner (unwrap! (nft-get-owner? seed-batch batch-id) ERR-BATCH-NOT-FOUND))
    )
    ;; Verify sender is owner
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-BATCH-OWNER)
    ;; Cannot update if already verified
    (asserts! (not (get verified current-genetic-data)) ERR-ALREADY-VERIFIED)
    ;; Validate inputs
    (asserts! (<= purity-percentage u100) ERR-INVALID-INPUT)
    (asserts! (<= germination-rate u100) ERR-INVALID-INPUT)
    (asserts! (<= disease-resistance-score u100) ERR-INVALID-INPUT)

    (map-set genetic-data
      { batch-id: batch-id }
      (merge current-genetic-data {
        dna-hash: dna-hash,
        gene-markers: gene-markers,
        purity-percentage: purity-percentage,
        germination-rate: germination-rate,
        disease-resistance-score: disease-resistance-score
      })
    )

    (ok true)
  )
)

;; read only functions

;; Get batch metadata
(define-read-only (get-batch-info (batch-id uint))
  (map-get? seed-batches { batch-id: batch-id })
)

;; Get genetic data for a batch
(define-read-only (get-genetic-data (batch-id uint))
  (map-get? genetic-data { batch-id: batch-id })
)

;; Get batch owner
(define-read-only (get-batch-owner (batch-id uint))
  (nft-get-owner? seed-batch batch-id)
)

;; Check if a batch is verified
(define-read-only (is-batch-verified (batch-id uint))
  (match (map-get? genetic-data { batch-id: batch-id })
    data (ok (get verified data))
    ERR-BATCH-NOT-FOUND
  )
)

;; Get transfer history entry
(define-read-only (get-transfer-record (batch-id uint) (transfer-index uint))
  (map-get? transfer-history { batch-id: batch-id, transfer-index: transfer-index })
)

;; Get total transfer count for a batch
(define-read-only (get-transfer-count (batch-id uint))
  (match (map-get? batch-transfer-count { batch-id: batch-id })
    data (ok (get count data))
    ERR-BATCH-NOT-FOUND
  )
)

;; Get verifier info
(define-read-only (get-verifier-info (verifier principal))
  (map-get? authorized-verifiers { verifier: verifier })
)

;; Check if principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers { verifier: verifier })
    data (get is-active data)
    false
  )
)

;; Get total number of batches
(define-read-only (get-total-batches)
  (var-get total-batches)
)

;; Get last batch ID
(define-read-only (get-last-batch-id)
  (var-get last-batch-id)
)

;; Get complete batch details (combines metadata and genetic data)
(define-read-only (get-complete-batch-details (batch-id uint))
  (let
    (
      (batch-info (map-get? seed-batches { batch-id: batch-id }))
      (gene-info (map-get? genetic-data { batch-id: batch-id }))
      (owner (nft-get-owner? seed-batch batch-id))
    )
    (if (and (is-some batch-info) (is-some gene-info))
      (ok {
        batch: (unwrap-panic batch-info),
        genetic: (unwrap-panic gene-info),
        owner: owner
      })
      ERR-BATCH-NOT-FOUND
    )
  )
)

;; private functions
;;
