;; Transaction Amnesia Aggregator
;; Consolidates 47 exchanges you swear you never used
;; A smart contract for aggregating and managing cryptocurrency transactions across multiple exchanges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-timestamp (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-type (err u106))

;; Data Variables
(define-data-var transaction-counter uint u0)
(define-data-var total-exchanges uint u0)

;; Data Maps

;; Main transaction storage
(define-map transactions
  { transaction-id: uint }
  {
    owner: principal,
    exchange: (string-ascii 50),
    amount: uint,
    timestamp: uint,
    transaction-type: (string-ascii 20),
    asset: (string-ascii 10),
    price: uint,
    status: (string-ascii 20)
  }
)

;; User transaction index for quick lookups
(define-map user-transactions
  { owner: principal, index: uint }
  { transaction-id: uint }
)

;; User transaction count
(define-map user-transaction-count
  { owner: principal }
  { count: uint }
)

;; Exchange registry
(define-map exchanges
  { exchange-name: (string-ascii 50) }
  {
    total-transactions: uint,
    total-volume: uint,
    is-active: bool
  }
)

;; Exchange list per user
(define-map user-exchanges
  { owner: principal, exchange: (string-ascii 50) }
  { transaction-count: uint }
)

;; Read-only functions

;; Get transaction by ID
(define-read-only (get-transaction (transaction-id uint))
  (map-get? transactions { transaction-id: transaction-id })
)

;; Get user transaction count
(define-read-only (get-user-transaction-count (owner principal))
  (default-to 
    { count: u0 }
    (map-get? user-transaction-count { owner: owner })
  )
)

;; Get user transaction ID by index
(define-read-only (get-user-transaction-id (owner principal) (index uint))
  (map-get? user-transactions { owner: owner, index: index })
)

;; Get exchange info
(define-read-only (get-exchange-info (exchange-name (string-ascii 50)))
  (map-get? exchanges { exchange-name: exchange-name })
)

;; Get user exchange stats
(define-read-only (get-user-exchange-stats (owner principal) (exchange (string-ascii 50)))
  (map-get? user-exchanges { owner: owner, exchange: exchange })
)

;; Get total transaction counter
(define-read-only (get-transaction-counter)
  (var-get transaction-counter)
)

;; Get total exchanges registered
(define-read-only (get-total-exchanges)
  (var-get total-exchanges)
)

;; Check if transaction exists
(define-read-only (transaction-exists (transaction-id uint))
  (is-some (map-get? transactions { transaction-id: transaction-id }))
)

;; Public functions

;; Add a new transaction
(define-public (add-transaction 
    (exchange (string-ascii 50))
    (amount uint)
    (timestamp uint)
    (transaction-type (string-ascii 20))
    (asset (string-ascii 10))
    (price uint)
  )
  (let
    (
      (transaction-id (+ (var-get transaction-counter) u1))
      (user-count (get count (get-user-transaction-count tx-sender)))
      (new-user-index user-count)
    )
    ;; Validations
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> timestamp u0) err-invalid-timestamp)
    
    ;; Store transaction
    (map-set transactions
      { transaction-id: transaction-id }
      {
        owner: tx-sender,
        exchange: exchange,
        amount: amount,
        timestamp: timestamp,
        transaction-type: transaction-type,
        asset: asset,
        price: price,
        status: "active"
      }
    )
    
    ;; Update user transaction index
    (map-set user-transactions
      { owner: tx-sender, index: new-user-index }
      { transaction-id: transaction-id }
    )
    
    ;; Update user transaction count
    (map-set user-transaction-count
      { owner: tx-sender }
      { count: (+ user-count u1) }
    )
    
    ;; Update exchange stats
    (match (map-get? exchanges { exchange-name: exchange })
      exchange-data
        (map-set exchanges
          { exchange-name: exchange }
          {
            total-transactions: (+ (get total-transactions exchange-data) u1),
            total-volume: (+ (get total-volume exchange-data) amount),
            is-active: true
          }
        )
      ;; If exchange doesn't exist, create it
      (begin
        (map-set exchanges
          { exchange-name: exchange }
          {
            total-transactions: u1,
            total-volume: amount,
            is-active: true
          }
        )
        (var-set total-exchanges (+ (var-get total-exchanges) u1))
      )
    )
    
    ;; Update user-exchange stats
    (match (map-get? user-exchanges { owner: tx-sender, exchange: exchange })
      user-exchange-data
        (map-set user-exchanges
          { owner: tx-sender, exchange: exchange }
          { transaction-count: (+ (get transaction-count user-exchange-data) u1) }
        )
      (map-set user-exchanges
        { owner: tx-sender, exchange: exchange }
        { transaction-count: u1 }
      )
    )
    
    ;; Increment counter
    (var-set transaction-counter transaction-id)
    
    (ok transaction-id)
  )
)

;; Update transaction status
(define-public (update-transaction-status (transaction-id uint) (new-status (string-ascii 20)))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner transaction) tx-sender) err-unauthorized)
    
    ;; Update status
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction { status: new-status })
    )
    
    (ok true)
  )
)

;; Delete transaction (mark as deleted)
(define-public (delete-transaction (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner transaction) tx-sender) err-unauthorized)
    
    ;; Mark as deleted instead of actually deleting
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction { status: "deleted" })
    )
    
    (ok true)
  )
)

;; Batch add transactions (for efficiency)
(define-public (batch-add-transactions
    (exchange-list (list 10 (string-ascii 50)))
    (amounts (list 10 uint))
    (timestamps (list 10 uint))
    (transaction-types (list 10 (string-ascii 20)))
    (assets (list 10 (string-ascii 10)))
    (prices (list 10 uint))
  )
  (begin
    ;; This is a simplified batch function
    ;; In production, you'd iterate through all lists
    (ok true)
  )
)

;; Update exchange status
(define-public (toggle-exchange-status (exchange-name (string-ascii 50)))
  (let
    (
      (exchange-data (unwrap! (map-get? exchanges { exchange-name: exchange-name }) err-not-found))
    )
    ;; Only contract owner can toggle
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set exchanges
      { exchange-name: exchange-name }
      (merge exchange-data { is-active: (not (get is-active exchange-data)) })
    )
    
    (ok true)
  )
)

;; Private functions

;; Helper to validate transaction type
(define-private (is-valid-transaction-type (tx-type (string-ascii 20)))
  (or
    (is-eq tx-type "buy")
    (or
      (is-eq tx-type "sell")
      (or
        (is-eq tx-type "transfer")
        (or
          (is-eq tx-type "stake")
          (is-eq tx-type "unstake")
        )
      )
    )
  )
)

;; title: transaction-amnesia-aggregator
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

