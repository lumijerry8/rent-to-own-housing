;; Rent-to-Own Housing NFT Contract
;; A smart contract enabling renters to build equity toward property ownership through monthly payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-property-not-found (err u102))
(define-constant err-already-rented (err u103))
(define-constant err-not-tenant (err u104))
(define-constant err-invalid-payment (err u105))
(define-constant err-no-active-rental (err u106))
(define-constant err-insufficient-payment (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-already-owned (err u109))
(define-constant err-invalid-price (err u110))
(define-constant err-invalid-rent (err u111))
(define-constant err-property-exists (err u112))

;; Data Variables
(define-data-var property-id-nonce uint u0)
(define-data-var payment-id-nonce uint u0)

;; Data Maps

;; Property NFT storage
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    purchase-price: uint,
    monthly-rent: uint,
    property-address: (string-ascii 256),
    created-at: uint,
    is-active: bool
  }
)

;; Active rental agreements
(define-map rental-agreements
  { property-id: uint }
  {
    tenant: principal,
    total-equity-paid: uint,
    payment-count: uint,
    agreement-start: uint,
    last-payment-block: uint,
    is-active: bool
  }
)

;; Equity position tracking per tenant per property
(define-map equity-positions
  { property-id: uint, tenant: principal }
  {
    accumulated-equity: uint,
    total-payments: uint,
    first-payment-block: uint,
    last-payment-block: uint
  }
)

;; Payment history tracking
(define-map payment-records
  { payment-id: uint }
  {
    property-id: uint,
    tenant: principal,
    amount: uint,
    payment-block: uint,
    equity-after-payment: uint
  }
)

;; Property to payment IDs mapping for history
(define-map property-payment-history
  { property-id: uint, payment-index: uint }
  { payment-id: uint }
)

;; NFT definition
(define-non-fungible-token housing-property uint)

;; Private Functions

(define-private (get-next-property-id)
  (let ((current-id (var-get property-id-nonce)))
    (var-set property-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (get-next-payment-id)
  (let ((current-id (var-get payment-id-nonce)))
    (var-set payment-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (is-property-owner (property-id uint) (caller principal))
  (match (map-get? properties { property-id: property-id })
    property (is-eq (get owner property) caller)
    false
  )
)

(define-private (calculate-equity-percentage (equity uint) (purchase-price uint))
  (if (> purchase-price u0)
    (/ (* equity u100) purchase-price)
    u0
  )
)

;; Read-only Functions

(define-read-only (get-property-details (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-rental-agreement (property-id uint))
  (map-get? rental-agreements { property-id: property-id })
)

(define-read-only (get-equity-position (property-id uint) (tenant principal))
  (map-get? equity-positions { property-id: property-id, tenant: tenant })
)

(define-read-only (get-payment-record (payment-id uint))
  (map-get? payment-records { payment-id: payment-id })
)

(define-read-only (get-property-owner (property-id uint))
  (ok (nft-get-owner? housing-property property-id))
)

(define-read-only (get-total-properties)
  (ok (var-get property-id-nonce))
)

(define-read-only (get-total-payments)
  (ok (var-get payment-id-nonce))
)

(define-read-only (calculate-remaining-balance (property-id uint) (tenant principal))
  (match (map-get? properties { property-id: property-id })
    property
      (match (map-get? equity-positions { property-id: property-id, tenant: tenant })
        equity-pos
          (let ((remaining (- (get purchase-price property) (get accumulated-equity equity-pos))))
            (ok remaining)
          )
        (ok (get purchase-price property))
      )
    err-property-not-found
  )
)

(define-read-only (get-equity-percentage (property-id uint) (tenant principal))
  (match (map-get? properties { property-id: property-id })
    property
      (match (map-get? equity-positions { property-id: property-id, tenant: tenant })
        equity-pos
          (ok (calculate-equity-percentage (get accumulated-equity equity-pos) (get purchase-price property)))
        (ok u0)
      )
    err-property-not-found
  )
)

(define-read-only (get-payment-history-item (property-id uint) (payment-index uint))
  (match (map-get? property-payment-history { property-id: property-id, payment-index: payment-index })
    history-item
      (map-get? payment-records { payment-id: (get payment-id history-item) })
    none
  )
)

;; Public Functions

;; Mint a new property NFT
(define-public (mint-property (purchase-price uint) (monthly-rent uint) (property-address (string-ascii 256)))
  (let
    (
      (new-property-id (get-next-property-id))
      (minter tx-sender)
    )
    (asserts! (> purchase-price u0) err-invalid-price)
    (asserts! (> monthly-rent u0) err-invalid-rent)
    
    (try! (nft-mint? housing-property new-property-id minter))
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: minter,
        purchase-price: purchase-price,
        monthly-rent: monthly-rent,
        property-address: property-address,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    (ok new-property-id)
  )
)

;; Start a rental agreement for a property
(define-public (start-rental-agreement (property-id uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-property-not-found))
      (tenant tx-sender)
    )
    (asserts! (get is-active property-data) err-property-not-found)
    (asserts! (is-none (map-get? rental-agreements { property-id: property-id })) err-already-rented)
    (asserts! (not (is-eq tenant (get owner property-data))) err-owner-only)
    
    (map-set rental-agreements
      { property-id: property-id }
      {
        tenant: tenant,
        total-equity-paid: u0,
        payment-count: u0,
        agreement-start: stacks-block-height,
        last-payment-block: u0,
        is-active: true
      }
    )
    
    (ok true)
  )
)

;; Make a rental payment and accumulate equity
(define-public (make-rental-payment (property-id uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-property-not-found))
      (rental-agreement (unwrap! (map-get? rental-agreements { property-id: property-id }) err-no-active-rental))
      (tenant tx-sender)
      (monthly-rent (get monthly-rent property-data))
      (property-owner (get owner property-data))
      (current-equity (get total-equity-paid rental-agreement))
      (new-equity (+ current-equity monthly-rent))
      (payment-id (get-next-payment-id))
      (payment-count (get payment-count rental-agreement))
    )
    (asserts! (get is-active rental-agreement) err-no-active-rental)
    (asserts! (is-eq tenant (get tenant rental-agreement)) err-not-tenant)
    (asserts! (get is-active property-data) err-property-not-found)
    
    ;; Transfer payment to property owner
    (try! (stx-transfer? monthly-rent tenant property-owner))
    
    ;; Update rental agreement
    (map-set rental-agreements
      { property-id: property-id }
      (merge rental-agreement {
        total-equity-paid: new-equity,
        payment-count: (+ payment-count u1),
        last-payment-block: stacks-block-height
      })
    )
    
    ;; Update or create equity position
    (match (map-get? equity-positions { property-id: property-id, tenant: tenant })
      existing-equity
        (map-set equity-positions
          { property-id: property-id, tenant: tenant }
          {
            accumulated-equity: (+ (get accumulated-equity existing-equity) monthly-rent),
            total-payments: (+ (get total-payments existing-equity) u1),
            first-payment-block: (get first-payment-block existing-equity),
            last-payment-block: stacks-block-height
          }
        )
      (map-set equity-positions
        { property-id: property-id, tenant: tenant }
        {
          accumulated-equity: monthly-rent,
          total-payments: u1,
          first-payment-block: stacks-block-height,
          last-payment-block: stacks-block-height
        }
      )
    )
    
    ;; Record payment
    (map-set payment-records
      { payment-id: payment-id }
      {
        property-id: property-id,
        tenant: tenant,
        amount: monthly-rent,
        payment-block: stacks-block-height,
        equity-after-payment: new-equity
      }
    )
    
    ;; Add to payment history
    (map-set property-payment-history
      { property-id: property-id, payment-index: payment-count }
      { payment-id: payment-id }
    )
    
    ;; Check if tenant has reached full ownership
    (if (>= new-equity (get purchase-price property-data))
      (begin
        (try! (nft-transfer? housing-property property-id property-owner tenant))
        (map-set properties
          { property-id: property-id }
          (merge property-data { owner: tenant })
        )
        (map-set rental-agreements
          { property-id: property-id }
          (merge rental-agreement { is-active: false })
        )
        (ok { transferred: true, equity: new-equity })
      )
      (ok { transferred: false, equity: new-equity })
    )
  )
)

;; Execute early buyout - pay remaining balance to acquire ownership immediately
(define-public (execute-early-buyout (property-id uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-property-not-found))
      (rental-agreement (unwrap! (map-get? rental-agreements { property-id: property-id }) err-no-active-rental))
      (tenant tx-sender)
      (property-owner (get owner property-data))
      (total-equity (get total-equity-paid rental-agreement))
      (purchase-price (get purchase-price property-data))
      (remaining-balance (- purchase-price total-equity))
      (payment-id (get-next-payment-id))
      (payment-count (get payment-count rental-agreement))
    )
    (asserts! (get is-active rental-agreement) err-no-active-rental)
    (asserts! (is-eq tenant (get tenant rental-agreement)) err-not-tenant)
    (asserts! (> remaining-balance u0) err-already-owned)
    
    ;; Transfer remaining balance to property owner
    (try! (stx-transfer? remaining-balance tenant property-owner))
    
    ;; Update equity position
    (match (map-get? equity-positions { property-id: property-id, tenant: tenant })
      existing-equity
        (map-set equity-positions
          { property-id: property-id, tenant: tenant }
          {
            accumulated-equity: purchase-price,
            total-payments: (+ (get total-payments existing-equity) u1),
            first-payment-block: (get first-payment-block existing-equity),
            last-payment-block: stacks-block-height
          }
        )
      (map-set equity-positions
        { property-id: property-id, tenant: tenant }
        {
          accumulated-equity: purchase-price,
          total-payments: u1,
          first-payment-block: stacks-block-height,
          last-payment-block: stacks-block-height
        }
      )
    )
    
    ;; Record buyout payment
    (map-set payment-records
      { payment-id: payment-id }
      {
        property-id: property-id,
        tenant: tenant,
        amount: remaining-balance,
        payment-block: stacks-block-height,
        equity-after-payment: purchase-price
      }
    )
    
    ;; Add to payment history
    (map-set property-payment-history
      { property-id: property-id, payment-index: payment-count }
      { payment-id: payment-id }
    )
    
    ;; Transfer NFT ownership
    (try! (nft-transfer? housing-property property-id property-owner tenant))
    
    ;; Update property owner
    (map-set properties
      { property-id: property-id }
      (merge property-data { owner: tenant })
    )
    
    ;; Deactivate rental agreement
    (map-set rental-agreements
      { property-id: property-id }
      (merge rental-agreement {
        is-active: false,
        total-equity-paid: purchase-price,
        payment-count: (+ payment-count u1),
        last-payment-block: stacks-block-height
      })
    )
    
    (ok { buyout-amount: remaining-balance, total-paid: purchase-price })
  )
)

;; Cancel rental agreement (property owner only)
(define-public (cancel-rental-agreement (property-id uint))
  (let
    (
      (property-data (unwrap! (map-get? properties { property-id: property-id }) err-property-not-found))
      (rental-agreement (unwrap! (map-get? rental-agreements { property-id: property-id }) err-no-active-rental))
      (caller tx-sender)
    )
    (asserts! (is-property-owner property-id caller) err-not-token-owner)
    (asserts! (get is-active rental-agreement) err-no-active-rental)
    
    ;; Deactivate rental agreement
    (map-set rental-agreements
      { property-id: property-id }
      (merge rental-agreement { is-active: false })
    )
    
    (ok true)
  )
)

;; Tenant withdraws from rental agreement
(define-public (withdraw-from-rental (property-id uint))
  (let
    (
      (rental-agreement (unwrap! (map-get? rental-agreements { property-id: property-id }) err-no-active-rental))
      (tenant tx-sender)
    )
    (asserts! (is-eq tenant (get tenant rental-agreement)) err-not-tenant)
    (asserts! (get is-active rental-agreement) err-no-active-rental)
    
    ;; Deactivate rental agreement
    (map-set rental-agreements
      { property-id: property-id }
      (merge rental-agreement { is-active: false })
    )
    
    (ok true)
  )
)

;; Transfer property NFT (standard NFT transfer)
(define-public (transfer-property (property-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (try! (nft-transfer? housing-property property-id sender recipient))
    
    ;; Update property owner in map
    (match (map-get? properties { property-id: property-id })
      property-data
        (begin
          (map-set properties
            { property-id: property-id }
            (merge property-data { owner: recipient })
          )
          (ok true)
        )
      err-property-not-found
    )
  )
)

;; title: housing-nft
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

