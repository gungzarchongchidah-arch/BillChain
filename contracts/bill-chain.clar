;; BillChain - Decentralized Utility Payment System
;; A blockchain-based smart contract for managing utility bills and payments
;; Supports multiple utility types with automated payment tracking and management

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_BILL_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u102))
(define-constant ERR_BILL_ALREADY_PAID (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_INVALID_DUE_DATE (err u105))
(define-constant ERR_UTILITY_PROVIDER_NOT_FOUND (err u106))
(define-constant ERR_CUSTOMER_NOT_FOUND (err u107))
(define-constant ERR_PAYMENT_FAILED (err u108))
(define-constant ERR_INVALID_UTILITY_TYPE (err u109))
(define-constant ERR_BILL_OVERDUE (err u110))

;; Utility Types
(define-constant ELECTRICITY u1)
(define-constant WATER u2)
(define-constant GAS u3)
(define-constant INTERNET u4)
(define-constant PHONE u5)
(define-constant WASTE_MANAGEMENT u6)

;; Data Variables
(define-data-var bill-counter uint u0)
(define-data-var provider-counter uint u0)
(define-data-var customer-counter uint u0)
(define-data-var total-payments-processed uint u0)
(define-data-var total-revenue uint u0)

;; Data Maps

;; Utility Providers Map
(define-map utility-providers
  { provider-id: uint }
  {
    name: (string-ascii 50),
    utility-type: uint,
    contact-info: (string-ascii 100),
    rate-per-unit: uint,
    is-active: bool,
    total-bills-issued: uint,
    total-revenue-collected: uint
  }
)

;; Customers Map
(define-map customers
  { customer-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    contact-info: (string-ascii 100),
    total-bills: uint,
    total-paid: uint,
    registration-block: uint,
    is-active: bool
  }
)

;; Bills Map
(define-map bills
  { bill-id: uint }
  {
    provider-id: uint,
    customer-id: uint,
    utility-type: uint,
    amount-due: uint,
    units-consumed: uint,
    issue-date: uint,
    due-date: uint,
    is-paid: bool,
    payment-date: (optional uint),
    payment-amount: uint,
    late-fee: uint,
    bill-period: (string-ascii 20)
  }
)

;; Payment History Map
(define-map payment-history
  { payment-id: uint }
  {
    bill-id: uint,
    customer-id: uint,
    provider-id: uint,
    amount-paid: uint,
    payment-date: uint,
    payment-method: (string-ascii 20),
    transaction-hash: (buff 32)
  }
)

;; Customer Bills Index Map
(define-map customer-bills-index
  { customer-id: uint, bill-index: uint }
  { bill-id: uint }
)

;; Provider Bills Index Map
(define-map provider-bills-index
  { provider-id: uint, bill-index: uint }
  { bill-id: uint }
)

;; Principal to Customer ID Map
(define-map principal-to-customer
  { address: principal }
  { customer-id: uint }
)

;; Private Functions

;; Calculate late fee based on days overdue
(define-private (calculate-late-fee (amount-due uint) (due-date uint))
  (let
    (
      (current-block stacks-block-height)
      (blocks-overdue (if (> current-block due-date) (- current-block due-date) u0))
      (days-overdue (/ blocks-overdue u144)) ;; Assuming ~144 blocks per day
    )
    (if (> days-overdue u0)
      (/ (* amount-due (* days-overdue u5)) u100) ;; 5% per day late fee
      u0
    )
  )
)

;; Validate utility type
(define-private (is-valid-utility-type (utility-type uint))
  (or
    (is-eq utility-type ELECTRICITY)
    (or
      (is-eq utility-type WATER)
      (or
        (is-eq utility-type GAS)
        (or
          (is-eq utility-type INTERNET)
          (or
            (is-eq utility-type PHONE)
            (is-eq utility-type WASTE_MANAGEMENT)
          )
        )
      )
    )
  )
)

;; Get next bill ID
(define-private (get-next-bill-id)
  (let ((current-id (var-get bill-counter)))
    (var-set bill-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Get next provider ID
(define-private (get-next-provider-id)
  (let ((current-id (var-get provider-counter)))
    (var-set provider-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Get next customer ID
(define-private (get-next-customer-id)
  (let ((current-id (var-get customer-counter)))
    (var-set customer-counter (+ current-id u1))
    (+ current-id u1)
  )
)

;; Public Functions

;; Register Utility Provider
(define-public (register-provider 
    (name (string-ascii 50))
    (utility-type uint)
    (contact-info (string-ascii 100))
    (rate-per-unit uint)
  )
  (begin
    (asserts! (is-valid-utility-type utility-type) ERR_INVALID_UTILITY_TYPE)
    (asserts! (> rate-per-unit u0) ERR_INVALID_AMOUNT)
    (let ((provider-id (get-next-provider-id)))
      (map-set utility-providers
        { provider-id: provider-id }
        {
          name: name,
          utility-type: utility-type,
          contact-info: contact-info,
          rate-per-unit: rate-per-unit,
          is-active: true,
          total-bills-issued: u0,
          total-revenue-collected: u0
        }
      )
      (ok provider-id)
    )
  )
)

;; Register Customer
(define-public (register-customer 
    (name (string-ascii 50))
    (contact-info (string-ascii 100))
  )
  (let ((customer-id (get-next-customer-id)))
    (map-set customers
      { customer-id: customer-id }
      {
        address: tx-sender,
        name: name,
        contact-info: contact-info,
        total-bills: u0,
        total-paid: u0,
        registration-block: stacks-block-height,
        is-active: true
      }
    )
    (map-set principal-to-customer
      { address: tx-sender }
      { customer-id: customer-id }
    )
    (ok customer-id)
  )
)

;; Issue Bill (Only by registered providers)
(define-public (issue-bill
    (provider-id uint)
    (customer-id uint)
    (units-consumed uint)
    (due-date uint)
    (bill-period (string-ascii 20))
  )
  (let
    (
      (provider-data (unwrap! (map-get? utility-providers { provider-id: provider-id }) ERR_UTILITY_PROVIDER_NOT_FOUND))
      (customer-data (unwrap! (map-get? customers { customer-id: customer-id }) ERR_CUSTOMER_NOT_FOUND))
      (bill-id (get-next-bill-id))
      (rate (get rate-per-unit provider-data))
      (amount-due (* units-consumed rate))
      (utility-type (get utility-type provider-data))
    )
    (asserts! (> due-date stacks-block-height) ERR_INVALID_DUE_DATE)
    (asserts! (> units-consumed u0) ERR_INVALID_AMOUNT)
    (asserts! (get is-active provider-data) ERR_NOT_AUTHORIZED)
    (asserts! (get is-active customer-data) ERR_CUSTOMER_NOT_FOUND)
    
    ;; Create the bill
    (map-set bills
      { bill-id: bill-id }
      {
        provider-id: provider-id,
        customer-id: customer-id,
        utility-type: utility-type,
        amount-due: amount-due,
        units-consumed: units-consumed,
        issue-date: stacks-block-height,
        due-date: due-date,
        is-paid: false,
        payment-date: none,
        payment-amount: u0,
        late-fee: u0,
        bill-period: bill-period
      }
    )
    
    ;; Update provider statistics
    (map-set utility-providers
      { provider-id: provider-id }
      (merge provider-data { total-bills-issued: (+ (get total-bills-issued provider-data) u1) })
    )
    
    ;; Update customer statistics
    (map-set customers
      { customer-id: customer-id }
      (merge customer-data { total-bills: (+ (get total-bills customer-data) u1) })
    )
    
    ;; Index bill for customer and provider
    (map-set customer-bills-index
      { customer-id: customer-id, bill-index: (get total-bills customer-data) }
      { bill-id: bill-id }
    )
    (map-set provider-bills-index
      { provider-id: provider-id, bill-index: (get total-bills-issued provider-data) }
      { bill-id: bill-id }
    )
    
    (ok bill-id)
  )
)

;; Pay Bill
(define-public (pay-bill (bill-id uint) (payment-amount uint))
  (let
    (
      (bill-data (unwrap! (map-get? bills { bill-id: bill-id }) ERR_BILL_NOT_FOUND))
      (customer-data (unwrap! (map-get? customers { customer-id: (get customer-id bill-data) }) ERR_CUSTOMER_NOT_FOUND))
      (provider-data (unwrap! (map-get? utility-providers { provider-id: (get provider-id bill-data) }) ERR_UTILITY_PROVIDER_NOT_FOUND))
      (late-fee (calculate-late-fee (get amount-due bill-data) (get due-date bill-data)))
      (total-amount-due (+ (get amount-due bill-data) late-fee))
    )
    (asserts! (not (get is-paid bill-data)) ERR_BILL_ALREADY_PAID)
    (asserts! (>= payment-amount total-amount-due) ERR_INSUFFICIENT_PAYMENT)
    (asserts! (is-eq (get address customer-data) tx-sender) ERR_NOT_AUTHORIZED)
    
    ;; Update bill as paid
    (map-set bills
      { bill-id: bill-id }
      (merge bill-data {
        is-paid: true,
        payment-date: (some stacks-block-height),
        payment-amount: payment-amount,
        late-fee: late-fee
      })
    )
    
    ;; Update customer statistics
    (map-set customers
      { customer-id: (get customer-id bill-data) }
      (merge customer-data { total-paid: (+ (get total-paid customer-data) payment-amount) })
    )
    
    ;; Update provider statistics
    (map-set utility-providers
      { provider-id: (get provider-id bill-data) }
      (merge provider-data { 
        total-revenue-collected: (+ (get total-revenue-collected provider-data) payment-amount)
      })
    )
    
    ;; Update global statistics
    (var-set total-payments-processed (+ (var-get total-payments-processed) u1))
    (var-set total-revenue (+ (var-get total-revenue) payment-amount))
    
    (ok {
      bill-id: bill-id,
      amount-paid: payment-amount,
      late-fee: late-fee,
      payment-date: stacks-block-height
    })
  )
)

;; Read-only Functions

;; Get Bill Details
(define-read-only (get-bill (bill-id uint))
  (map-get? bills { bill-id: bill-id })
)

;; Get Customer Details
(define-read-only (get-customer (customer-id uint))
  (map-get? customers { customer-id: customer-id })
)

;; Get Provider Details
(define-read-only (get-provider (provider-id uint))
  (map-get? utility-providers { provider-id: provider-id })
)

;; Get Customer ID by Principal
(define-read-only (get-customer-id-by-principal (address principal))
  (map-get? principal-to-customer { address: address })
)

;; Get Contract Statistics
(define-read-only (get-contract-stats)
  {
    total-bills: (var-get bill-counter),
    total-providers: (var-get provider-counter),
    total-customers: (var-get customer-counter),
    total-payments-processed: (var-get total-payments-processed),
    total-revenue: (var-get total-revenue)
  }
)

;; Check if bill is overdue
(define-read-only (is-bill-overdue (bill-id uint))
  (match (map-get? bills { bill-id: bill-id })
    bill-data 
    (and 
      (not (get is-paid bill-data))
      (> stacks-block-height (get due-date bill-data))
    )
    false
  )
)

;; Get customer's unpaid bills
(define-read-only (get-customer-unpaid-bills (customer-id uint))
  (let
    (
      (customer-data (unwrap! (map-get? customers { customer-id: customer-id }) ERR_CUSTOMER_NOT_FOUND))
      (total-bills (get total-bills customer-data))
    )
    (ok total-bills) ;; Simplified - in production would return list of unpaid bill IDs
  )
)

;; Get provider's total revenue
(define-read-only (get-provider-revenue (provider-id uint))
  (match (map-get? utility-providers { provider-id: provider-id })
    provider-data (ok (get total-revenue-collected provider-data))
    ERR_UTILITY_PROVIDER_NOT_FOUND
  )
)

;; Admin Functions (Contract Owner Only)

;; Deactivate Provider
(define-public (deactivate-provider (provider-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (match (map-get? utility-providers { provider-id: provider-id })
      provider-data
      (begin
        (map-set utility-providers
          { provider-id: provider-id }
          (merge provider-data { is-active: false })
        )
        (ok true)
      )
      ERR_UTILITY_PROVIDER_NOT_FOUND
    )
  )
)

;; Deactivate Customer
(define-public (deactivate-customer (customer-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (match (map-get? customers { customer-id: customer-id })
      customer-data
      (begin
        (map-set customers
          { customer-id: customer-id }
          (merge customer-data { is-active: false })
        )
        (ok true)
      )
      ERR_CUSTOMER_NOT_FOUND
    )
  )
)

