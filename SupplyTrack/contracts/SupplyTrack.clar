;; SupplyTrack - Supply Chain Transparency & Product Authentication
;; Track products from manufacturing to delivery with immutable records

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-verified (err u104))

(define-data-var next-product-id uint u1)
(define-data-var next-checkpoint-id uint u1)
(define-data-var total-verified-products uint u0)

(define-map products
  uint
  {
    manufacturer: principal,
    product-name: (string-ascii 128),
    batch-number: (string-ascii 64),
    manufacture-date: uint,
    expiry-date: uint,
    current-holder: principal,
    status: (string-ascii 32),
    verified: bool,
    created-at: uint
  }
)

(define-map checkpoints
  uint
  {
    product-id: uint,
    location: (string-ascii 128),
    handler: principal,
    checkpoint-type: (string-ascii 32),
    temperature: (optional uint),
    notes: (string-ascii 256),
    timestamp: uint
  }
)

(define-map product-checkpoints
  uint
  (list 20 uint)
)

(define-public (register-product
    (product-name (string-ascii 128))
    (batch-number (string-ascii 64))
    (manufacture-date uint)
    (expiry-date uint))
  (let ((product-id (var-get next-product-id)))
    (asserts! (> (len product-name) u0) err-invalid-status)

    (map-set products product-id {
      manufacturer: tx-sender,
      product-name: product-name,
      batch-number: batch-number,
      manufacture-date: manufacture-date,
      expiry-date: expiry-date,
      current-holder: tx-sender,
      status: "manufactured",
      verified: false,
      created-at: block-height
    })

    (var-set next-product-id (+ product-id u1))

    (print {event: "product-registered", product-id: product-id, manufacturer: tx-sender})
    (ok product-id)
  )
)

(define-public (add-checkpoint
    (product-id uint)
    (location (string-ascii 128))
    (checkpoint-type (string-ascii 32))
    (temperature (optional uint))
    (notes (string-ascii 256)))
  (let (
    (product (unwrap! (map-get? products product-id) err-not-found))
    (checkpoint-id (var-get next-checkpoint-id))
    (existing-checkpoints (default-to (list) (map-get? product-checkpoints product-id)))
  )
    (map-set checkpoints checkpoint-id {
      product-id: product-id,
      location: location,
      handler: tx-sender,
      checkpoint-type: checkpoint-type,
      temperature: temperature,
      notes: notes,
      timestamp: block-height
    })

    (map-set product-checkpoints product-id
      (unwrap-panic (as-max-len? (append existing-checkpoints checkpoint-id) u20)))

    (var-set next-checkpoint-id (+ checkpoint-id u1))

    (print {event: "checkpoint-added", product-id: product-id, checkpoint-id: checkpoint-id})
    (ok checkpoint-id)
  )
)

(define-public (transfer-custody (product-id uint) (new-holder principal))
  (let ((product (unwrap! (map-get? products product-id) err-not-found)))
    (asserts! (is-eq tx-sender (get current-holder product)) err-unauthorized)

    (map-set products product-id
      (merge product {
        current-holder: new-holder,
        status: "in-transit"
      }))

    (print {event: "custody-transferred", product-id: product-id, new-holder: new-holder})
    (ok true)
  )
)

(define-public (mark-delivered (product-id uint))
  (let ((product (unwrap! (map-get? products product-id) err-not-found)))
    (asserts! (is-eq tx-sender (get current-holder product)) err-unauthorized)

    (map-set products product-id
      (merge product {status: "delivered"}))

    (print {event: "product-delivered", product-id: product-id})
    (ok true)
  )
)

(define-public (verify-product (product-id uint))
  (let ((product (unwrap! (map-get? products product-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get verified product)) err-already-verified)

    (map-set products product-id (merge product {verified: true}))
    (var-set total-verified-products (+ (var-get total-verified-products) u1))

    (print {event: "product-verified", product-id: product-id})
    (ok true)
  )
)

(define-read-only (get-product (product-id uint))
  (map-get? products product-id)
)

(define-read-only (get-checkpoint (checkpoint-id uint))
  (map-get? checkpoints checkpoint-id)
)

(define-read-only (get-product-history (product-id uint))
  (ok (default-to (list) (map-get? product-checkpoints product-id)))
)

(define-public (update-product-status (product-id uint) (new-status (string-ascii 32)))
  (let ((product (unwrap! (map-get? products product-id) err-not-found)))
    (asserts! (is-eq tx-sender (get current-holder product)) err-unauthorized)

    (map-set products product-id (merge product {status: new-status}))

    (print {event: "product-status-updated", product-id: product-id, status: new-status})
    (ok true)
  )
)

(define-public (report-quality-issue (product-id uint) (issue-description (string-ascii 256)))
  (let (
    (product (unwrap! (map-get? products product-id) err-not-found))
    (checkpoint-id (var-get next-checkpoint-id))
  )
    (map-set checkpoints checkpoint-id {
      product-id: product-id,
      location: "Quality Control",
      handler: tx-sender,
      checkpoint-type: "quality-issue",
      temperature: none,
      notes: issue-description,
      timestamp: block-height
    })

    (var-set next-checkpoint-id (+ checkpoint-id u1))

    (print {event: "quality-issue-reported", product-id: product-id, checkpoint-id: checkpoint-id})
    (ok checkpoint-id)
  )
)

(define-public (recall-product (product-id uint) (reason (string-ascii 256)))
  (let ((product (unwrap! (map-get? products product-id) err-not-found)))
    (asserts! (is-eq tx-sender (get manufacturer product)) err-unauthorized)

    (map-set products product-id (merge product {status: "recalled"}))

    (print {event: "product-recalled", product-id: product-id, reason: reason})
    (ok true)
  )
)

(define-public (certify-product (product-id uint) (certification (string-ascii 64)))
  (let (
    (product (unwrap! (map-get? products product-id) err-not-found))
    (checkpoint-id (var-get next-checkpoint-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set checkpoints checkpoint-id {
      product-id: product-id,
      location: "Certification Authority",
      handler: tx-sender,
      checkpoint-type: "certification",
      temperature: none,
      notes: certification,
      timestamp: block-height
    })

    (var-set next-checkpoint-id (+ checkpoint-id u1))

    (print {event: "product-certified", product-id: product-id, certification: certification})
    (ok checkpoint-id)
  )
)

(define-read-only (get-product-status (product-id uint))
  (match (map-get? products product-id)
    product (ok (get status product))
    err-not-found
  )
)

(define-read-only (is-product-expired (product-id uint))
  (match (map-get? products product-id)
    product (ok (> block-height (get expiry-date product)))
    err-not-found
  )
)

(define-read-only (get-manufacturer-products (manufacturer principal))
  (ok {
    verified-count: (var-get total-verified-products)
  })
)
