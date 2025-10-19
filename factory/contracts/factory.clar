;; FactorStack - Bitcoin Invoice Factoring Protocol
;; A decentralized platform for businesses to tokenize and sell Bitcoin-denominated invoices

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-funded (err u103))
(define-constant err-already-paid (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-invalid-discount (err u106))
(define-constant err-expired (err u107))
(define-constant err-not-expired (err u108))

;; Data Variables
(define-data-var invoice-nonce uint u0)
(define-data-var protocol-fee-bps uint u250) ;; 2.5% fee in basis points

;; Data Maps
(define-map invoices
  uint
  {
    issuer: principal,
    debtor: principal,
    amount: uint,
    discount-rate: uint, ;; in basis points (e.g., 500 = 5%)
    due-date: uint, ;; block height
    created-at: uint,
    funded-by: (optional principal),
    funded-amount: uint,
    status: (string-ascii 20), ;; "pending", "funded", "paid", "defaulted"
    repaid: bool
  }
)

(define-map user-invoices
  principal
  (list 100 uint)
)

(define-map investor-positions
  principal
  (list 100 uint)
)

;; Read-only functions

(define-read-only (get-invoice (invoice-id uint))
  (map-get? invoices invoice-id)
)

(define-read-only (get-user-invoices (user principal))
  (default-to (list) (map-get? user-invoices user))
)

(define-read-only (get-investor-positions (investor principal))
  (default-to (list) (map-get? investor-positions investor))
)

(define-read-only (calculate-discounted-amount (amount uint) (discount-bps uint))
  (let (
    (discount (/ (* amount discount-bps) u10000))
  )
    (- amount discount)
  )
)

(define-read-only (calculate-protocol-fee (amount uint))
  (/ (* amount (var-get protocol-fee-bps)) u10000)
)

(define-read-only (get-protocol-fee-bps)
  (ok (var-get protocol-fee-bps))
)

;; Public functions

;; Create a new invoice
(define-public (create-invoice (debtor principal) (amount uint) (discount-rate uint) (due-date uint))
  (let (
    (invoice-id (+ (var-get invoice-nonce) u1))
    (current-height block-height)
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= discount-rate u5000) err-invalid-discount) ;; Max 50% discount
    (asserts! (> due-date current-height) err-expired)
    
    ;; Create invoice
    (map-set invoices invoice-id {
      issuer: tx-sender,
      debtor: debtor,
      amount: amount,
      discount-rate: discount-rate,
      due-date: due-date,
      created-at: current-height,
      funded-by: none,
      funded-amount: u0,
      status: "pending",
      repaid: false
    })
    
    ;; Update user's invoice list
    (map-set user-invoices tx-sender 
      (unwrap-panic (as-max-len? 
        (append (get-user-invoices tx-sender) invoice-id) 
        u100
      ))
    )
    
    ;; Increment nonce
    (var-set invoice-nonce invoice-id)
    
    (ok invoice-id)
  )
)

;; Fund an invoice (investor buys the invoice at a discount)
(define-public (fund-invoice (invoice-id uint))
  (let (
    (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
    (discounted-amount (calculate-discounted-amount 
      (get amount invoice) 
      (get discount-rate invoice)
    ))
    (protocol-fee (calculate-protocol-fee discounted-amount))
    (issuer-receives (- discounted-amount protocol-fee))
  )
    ;; Validations
    (asserts! (is-eq (get status invoice) "pending") err-already-funded)
    (asserts! (< block-height (get due-date invoice)) err-expired)
    
    ;; Transfer STX from investor to issuer (minus protocol fee)
    (try! (stx-transfer? issuer-receives tx-sender (get issuer invoice)))
    
    ;; Transfer protocol fee to contract owner
    (try! (stx-transfer? protocol-fee tx-sender contract-owner))
    
    ;; Update invoice status
    (map-set invoices invoice-id (merge invoice {
      funded-by: (some tx-sender),
      funded-amount: discounted-amount,
      status: "funded"
    }))
    
    ;; Update investor's position list
    (map-set investor-positions tx-sender
      (unwrap-panic (as-max-len?
        (append (get-investor-positions tx-sender) invoice-id)
        u100
      ))
    )
    
    (ok true)
  )
)

;; Debtor pays the invoice
(define-public (pay-invoice (invoice-id uint))
  (let (
    (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
    (investor (unwrap! (get funded-by invoice) err-not-found))
  )
    ;; Validations
    (asserts! (is-eq tx-sender (get debtor invoice)) err-unauthorized)
    (asserts! (is-eq (get status invoice) "funded") err-already-paid)
    (asserts! (not (get repaid invoice)) err-already-paid)
    
    ;; Transfer full amount from debtor to investor
    (try! (stx-transfer? (get amount invoice) tx-sender investor))
    
    ;; Update invoice status
    (map-set invoices invoice-id (merge invoice {
      status: "paid",
      repaid: true
    }))
    
    (ok true)
  )
)

;; Mark invoice as defaulted (can only be called after due date)
(define-public (mark-defaulted (invoice-id uint))
  (let (
    (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
  )
    ;; Validations
    (asserts! (is-some (get funded-by invoice)) err-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic (get funded-by invoice))) err-unauthorized)
    (asserts! (>= block-height (get due-date invoice)) err-not-expired)
    (asserts! (not (get repaid invoice)) err-already-paid)
    
    ;; Update invoice status
    (map-set invoices invoice-id (merge invoice {
      status: "defaulted"
    }))
    
    (ok true)
  )
)

;; Admin function to update protocol fee
(define-public (set-protocol-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-bps u1000) err-invalid-amount) ;; Max 10% fee
    (var-set protocol-fee-bps new-fee-bps)
    (ok true)
  )
)