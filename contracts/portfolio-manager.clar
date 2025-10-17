(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ASSET_NOT_FOUND (err u101))
(define-constant ERR_INVALID_DATA (err u102))
(define-constant ERR_PORTFOLIO_NOT_FOUND (err u103))

(define-map portfolios
  { portfolio-id: uint }
  {
    name: (string-ascii 100),
    manager: principal,
    total-value: uint,
    asset-count: uint,
    creation-date: uint,
    performance-score: uint
  }
)

(define-map portfolio-assets
  { portfolio-id: uint, asset-id: uint }
  {
    property-address: (string-ascii 100),
    asset-type: (string-ascii 30),
    purchase-price: uint,
    current-value: uint,
    rental-income: uint,
    acquisition-date: uint
  }
)

(define-map lease-agreements
  { portfolio-id: uint, asset-id: uint }
  {
    tenant-id: (string-ascii 50),
    monthly-rent: uint,
    lease-start: uint,
    lease-end: uint,
    deposit: uint
  }
)

(define-data-var next-portfolio-id uint u1)
(define-data-var next-asset-id uint u1)

(define-public (create-portfolio
  (name (string-ascii 100))
  (initial-value uint))
  (let ((portfolio-id (var-get next-portfolio-id)))
    (asserts! (> initial-value u0) ERR_INVALID_DATA)
    (map-set portfolios
      { portfolio-id: portfolio-id }
      {
        name: name,
        manager: tx-sender,
        total-value: initial-value,
        asset-count: u0,
        creation-date: stacks-block-height,
        performance-score: u100
      })
    (var-set next-portfolio-id (+ portfolio-id u1))
    (ok portfolio-id)))

(define-public (add-asset-to-portfolio
  (portfolio-id uint)
  (asset-data { property-address: (string-ascii 100), purchase-price: uint, current-value: uint }))
  (let 
    ((portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR_PORTFOLIO_NOT_FOUND))
     (asset-id (var-get next-asset-id)))
    (asserts! (is-eq (get manager portfolio) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> (get purchase-price asset-data) u0) ERR_INVALID_DATA)
    (map-set portfolio-assets
      { portfolio-id: portfolio-id, asset-id: asset-id }
      {
        property-address: (get property-address asset-data),
        asset-type: "residential",
        purchase-price: (get purchase-price asset-data),
        current-value: (get current-value asset-data),
        rental-income: u0,
        acquisition-date: stacks-block-height
      })
    (map-set portfolios
      { portfolio-id: portfolio-id }
      (merge portfolio {
        total-value: (+ (get total-value portfolio) (get current-value asset-data)),
        asset-count: (+ (get asset-count portfolio) u1)
      }))
    (var-set next-asset-id (+ asset-id u1))
    (ok asset-id)))

(define-read-only (get-portfolio (portfolio-id uint))
  (map-get? portfolios { portfolio-id: portfolio-id }))

(define-read-only (get-portfolio-asset (portfolio-id uint) (asset-id uint))
  (map-get? portfolio-assets { portfolio-id: portfolio-id, asset-id: asset-id }))

(define-read-only (get-portfolio-performance (portfolio-id uint))
  (match (map-get? portfolios { portfolio-id: portfolio-id })
    portfolio (ok (get performance-score portfolio))
    (err ERR_PORTFOLIO_NOT_FOUND)))

(define-read-only (get-next-portfolio-id)
  (var-get next-portfolio-id))
