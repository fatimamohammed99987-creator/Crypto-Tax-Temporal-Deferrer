;; Cost Basis Existentializer
;; Explores whether cost basis can be a feeling
;; A smart contract for calculating cost basis and tax implications of cryptocurrency transactions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-method (err u202))
(define-constant err-insufficient-data (err u203))
(define-constant err-invalid-amount (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-calculation-error (err u206))

;; Cost basis calculation methods
(define-constant method-fifo "FIFO")
(define-constant method-lifo "LIFO")
(define-constant method-hifo "HIFO")

;; Data Variables
(define-data-var calculation-counter uint u0)
(define-data-var total-tax-reports uint u0)

;; Data Maps

;; Cost basis calculations storage
(define-map cost-basis-records
  { record-id: uint }
  {
    owner: principal,
    asset: (string-ascii 10),
    method: (string-ascii 10),
    total-cost-basis: uint,
    total-quantity: uint,
    average-price: uint,
    timestamp: uint,
    status: (string-ascii 20)
  }
)

;; Asset holdings per user
(define-map asset-holdings
  { owner: principal, asset: (string-ascii 10) }
  {
    total-quantity: uint,
    total-cost: uint,
    average-cost-basis: uint,
    first-purchase-timestamp: uint,
    last-update-timestamp: uint
  }
)

;; Tax lot tracking (for specific identification method)
(define-map tax-lots
  { owner: principal, asset: (string-ascii 10), lot-id: uint }
  {
    quantity: uint,
    cost-basis: uint,
    purchase-timestamp: uint,
    is-sold: bool
  }
)

;; Tax lot counter per user-asset
(define-map tax-lot-counter
  { owner: principal, asset: (string-ascii 10) }
  { count: uint }
)

;; Gains and losses records
(define-map gains-losses
  { record-id: uint }
  {
    owner: principal,
    asset: (string-ascii 10),
    quantity-sold: uint,
    cost-basis: uint,
    sale-price: uint,
    gain-loss: int,
    is-long-term: bool,
    sale-timestamp: uint
  }
)

;; Tax reports
(define-map tax-reports
  { report-id: uint }
  {
    owner: principal,
    tax-year: uint,
    total-gain-loss: int,
    short-term-gain-loss: int,
    long-term-gain-loss: int,
    timestamp: uint
  }
)

;; User calculation history
(define-map user-calculations
  { owner: principal, index: uint }
  { record-id: uint }
)

;; User calculation count
(define-map user-calculation-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions

;; Get cost basis record
(define-read-only (get-cost-basis-record (record-id uint))
  (map-get? cost-basis-records { record-id: record-id })
)

;; Get asset holdings for a user
(define-read-only (get-asset-holdings (owner principal) (asset (string-ascii 10)))
  (map-get? asset-holdings { owner: owner, asset: asset })
)

;; Get tax lot
(define-read-only (get-tax-lot (owner principal) (asset (string-ascii 10)) (lot-id uint))
  (map-get? tax-lots { owner: owner, asset: asset, lot-id: lot-id })
)

;; Get gains/losses record
(define-read-only (get-gains-losses (record-id uint))
  (map-get? gains-losses { record-id: record-id })
)

;; Get tax report
(define-read-only (get-tax-report (report-id uint))
  (map-get? tax-reports { report-id: report-id })
)

;; Get user calculation count
(define-read-only (get-user-calculation-count (owner principal))
  (default-to
    { count: u0 }
    (map-get? user-calculation-count { owner: owner })
  )
)

;; Get calculation counter
(define-read-only (get-calculation-counter)
  (var-get calculation-counter)
)

;; Calculate average cost basis
(define-read-only (calculate-average-cost (total-cost uint) (total-quantity uint))
  (if (> total-quantity u0)
    (ok (/ total-cost total-quantity))
    (err err-invalid-amount)
  )
)

;; Public functions

;; Record a purchase (add to holdings)
(define-public (record-purchase
    (asset (string-ascii 10))
    (quantity uint)
    (price uint)
    (timestamp uint)
  )
  (let
    (
      (total-cost (* quantity price))
      (current-holdings (map-get? asset-holdings { owner: tx-sender, asset: asset }))
      (lot-count (default-to { count: u0 } (map-get? tax-lot-counter { owner: tx-sender, asset: asset })))
      (new-lot-id (get count lot-count))
    )
    ;; Validations
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> price u0) err-invalid-amount)
    
    ;; Create tax lot
    (map-set tax-lots
      { owner: tx-sender, asset: asset, lot-id: new-lot-id }
      {
        quantity: quantity,
        cost-basis: price,
        purchase-timestamp: timestamp,
        is-sold: false
      }
    )
    
    ;; Update tax lot counter
    (map-set tax-lot-counter
      { owner: tx-sender, asset: asset }
      { count: (+ new-lot-id u1) }
    )
    
    ;; Update asset holdings
    (match current-holdings
      holdings
        (map-set asset-holdings
          { owner: tx-sender, asset: asset }
          {
            total-quantity: (+ (get total-quantity holdings) quantity),
            total-cost: (+ (get total-cost holdings) total-cost),
            average-cost-basis: (/ (+ (get total-cost holdings) total-cost) (+ (get total-quantity holdings) quantity)),
            first-purchase-timestamp: (get first-purchase-timestamp holdings),
            last-update-timestamp: timestamp
          }
        )
      ;; First purchase
      (map-set asset-holdings
        { owner: tx-sender, asset: asset }
        {
          total-quantity: quantity,
          total-cost: total-cost,
          average-cost-basis: price,
          first-purchase-timestamp: timestamp,
          last-update-timestamp: timestamp
        }
      )
    )
    
    (ok new-lot-id)
  )
)

;; Calculate cost basis using specified method
(define-public (calculate-cost-basis
    (asset (string-ascii 10))
    (method (string-ascii 10))
  )
  (let
    (
      (record-id (+ (var-get calculation-counter) u1))
      (holdings (unwrap! (map-get? asset-holdings { owner: tx-sender, asset: asset }) err-not-found))
      (user-calc-count (get count (get-user-calculation-count tx-sender)))
    )
    ;; Validate method
    (asserts! 
      (or 
        (is-eq method method-fifo)
        (or (is-eq method method-lifo) (is-eq method method-hifo))
      )
      err-invalid-method
    )
    
    ;; Create cost basis record
    (map-set cost-basis-records
      { record-id: record-id }
      {
        owner: tx-sender,
        asset: asset,
        method: method,
        total-cost-basis: (get total-cost holdings),
        total-quantity: (get total-quantity holdings),
        average-price: (get average-cost-basis holdings),
        timestamp: (get last-update-timestamp holdings),
        status: "calculated"
      }
    )
    
    ;; Update user calculation index
    (map-set user-calculations
      { owner: tx-sender, index: user-calc-count }
      { record-id: record-id }
    )
    
    ;; Update calculation count
    (map-set user-calculation-count
      { owner: tx-sender }
      { count: (+ user-calc-count u1) }
    )
    
    ;; Increment counter
    (var-set calculation-counter record-id)
    
    (ok record-id)
  )
)

;; Calculate gains/losses for a sale
(define-public (calculate-gain-loss
    (asset (string-ascii 10))
    (quantity-sold uint)
    (sale-price uint)
    (sale-timestamp uint)
  )
  (let
    (
      (record-id (+ (var-get calculation-counter) u1))
      (holdings (unwrap! (map-get? asset-holdings { owner: tx-sender, asset: asset }) err-not-found))
      (cost-basis (get average-cost-basis holdings))
      (total-cost (* quantity-sold cost-basis))
      (total-proceeds (* quantity-sold sale-price))
      ;; Calculate gain/loss as int
      (gain-loss (if (>= total-proceeds total-cost)
                   (to-int (- total-proceeds total-cost))
                   (- (to-int total-proceeds) (to-int total-cost))))
    )
    ;; Validations
    (asserts! (> quantity-sold u0) err-invalid-amount)
    (asserts! (> sale-price u0) err-invalid-amount)
    (asserts! (>= (get total-quantity holdings) quantity-sold) err-insufficient-data)
    
    ;; Record gain/loss
    (map-set gains-losses
      { record-id: record-id }
      {
        owner: tx-sender,
        asset: asset,
        quantity-sold: quantity-sold,
        cost-basis: cost-basis,
        sale-price: sale-price,
        gain-loss: gain-loss,
        is-long-term: (> (- sale-timestamp (get first-purchase-timestamp holdings)) u31536000), ;; 365 days
        sale-timestamp: sale-timestamp
      }
    )
    
    ;; Update holdings
    (map-set asset-holdings
      { owner: tx-sender, asset: asset }
      (merge holdings
        {
          total-quantity: (- (get total-quantity holdings) quantity-sold),
          total-cost: (- (get total-cost holdings) total-cost),
          last-update-timestamp: sale-timestamp
        }
      )
    )
    
    ;; Increment counter
    (var-set calculation-counter record-id)
    
    (ok { record-id: record-id, gain-loss: gain-loss })
  )
)

;; Generate tax report
(define-public (generate-tax-report (tax-year uint))
  (let
    (
      (report-id (+ (var-get total-tax-reports) u1))
    )
    ;; In a real implementation, this would aggregate all gains/losses for the year
    ;; For now, we create a placeholder
    (map-set tax-reports
      { report-id: report-id }
      {
        owner: tx-sender,
        tax-year: tax-year,
        total-gain-loss: 0,
        short-term-gain-loss: 0,
        long-term-gain-loss: 0,
        timestamp: tax-year
      }
    )
    
    (var-set total-tax-reports report-id)
    
    (ok report-id)
  )
)

;; Update cost basis record status
(define-public (update-record-status (record-id uint) (new-status (string-ascii 20)))
  (let
    (
      (record (unwrap! (map-get? cost-basis-records { record-id: record-id }) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner record) tx-sender) err-unauthorized)
    
    ;; Update status
    (map-set cost-basis-records
      { record-id: record-id }
      (merge record { status: new-status })
    )
    
    (ok true)
  )
)

;; Private functions

;; Helper to determine if holding period is long-term (>365 days)
(define-private (is-long-term-holding (purchase-timestamp uint) (sale-timestamp uint))
  (> (- sale-timestamp purchase-timestamp) u31536000)
)

;; Helper to calculate gain/loss percentage
(define-private (calculate-gain-loss-percentage (cost-basis uint) (sale-price uint))
  (if (> cost-basis u0)
    (/ (* (if (>= sale-price cost-basis)
            (- sale-price cost-basis)
            u0) u100) cost-basis)
    u0
  )
)

;; title: cost-basis-existentializer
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

