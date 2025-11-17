;; Agricultural Machinery Co-Op Smart Contract
;; Enables farmers to co-own and schedule agricultural equipment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-insufficient-shares (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-time-conflict (err u107))
(define-constant err-invalid-time (err u108))
(define-constant err-not-owner (err u109))
(define-constant err-reservation-not-found (err u110))
(define-constant err-past-reservation (err u111))
(define-constant err-usage-not-found (err u112))
(define-constant err-maintenance-not-found (err u113))
(define-constant err-transfer-failed (err u114))

;; Data Variables
(define-data-var machinery-nonce uint u0)
(define-data-var reservation-nonce uint u0)
(define-data-var usage-nonce uint u0)
(define-data-var maintenance-nonce uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Machinery registry with specifications and pricing
(define-map machinery
  { machinery-id: uint }
  {
    name: (string-ascii 50),
    machine-type: (string-ascii 30),
    total-shares: uint,
    shares-sold: uint,
    price-per-share: uint,
    hourly-rate: uint,
    total-hours-used: uint,
    status: (string-ascii 20),
    created-at: uint,
    owner: principal
  }
)

;; Ownership tracking per farmer per machine
(define-map ownership
  { machinery-id: uint, farmer: principal }
  {
    shares-owned: uint,
    total-paid: uint,
    joined-at: uint
  }
)

;; Reservation scheduling system
(define-map reservations
  { reservation-id: uint }
  {
    machinery-id: uint,
    farmer: principal,
    start-time: uint,
    end-time: uint,
    estimated-hours: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Usage logs for billing and tracking
(define-map usage-logs
  { usage-id: uint }
  {
    machinery-id: uint,
    farmer: principal,
    reservation-id: uint,
    actual-hours: uint,
    cost: uint,
    recorded-at: uint,
    notes: (string-ascii 100)
  }
)

;; Maintenance records and cost tracking
(define-map maintenance-records
  { maintenance-id: uint }
  {
    machinery-id: uint,
    maintenance-type: (string-ascii 50),
    cost: uint,
    performed-at: uint,
    performed-by: principal,
    description: (string-ascii 150),
    cost-per-share: uint
  }
)

;; Farmer account balances for usage fees
(define-map farmer-balances
  { farmer: principal }
  {
    balance: uint,
    total-deposits: uint,
    total-usage-fees: uint
  }
)

;; Track machinery-reservation conflicts
(define-map machinery-time-slots
  { machinery-id: uint, time-slot: uint }
  { reserved: bool, reservation-id: uint }
)

;; Read-only functions

(define-read-only (get-machinery (machinery-id uint))
  (map-get? machinery { machinery-id: machinery-id })
)

(define-read-only (get-ownership (machinery-id uint) (farmer principal))
  (map-get? ownership { machinery-id: machinery-id, farmer: farmer })
)

(define-read-only (get-reservation (reservation-id uint))
  (map-get? reservations { reservation-id: reservation-id })
)

(define-read-only (get-usage-log (usage-id uint))
  (map-get? usage-logs { usage-id: usage-id })
)

(define-read-only (get-maintenance-record (maintenance-id uint))
  (map-get? maintenance-records { maintenance-id: maintenance-id })
)

(define-read-only (get-farmer-balance (farmer principal))
  (default-to 
    { balance: u0, total-deposits: u0, total-usage-fees: u0 }
    (map-get? farmer-balances { farmer: farmer })
  )
)

(define-read-only (get-machinery-nonce)
  (var-get machinery-nonce)
)

(define-read-only (get-reservation-nonce)
  (var-get reservation-nonce)
)

(define-read-only (get-usage-nonce)
  (var-get usage-nonce)
)

(define-read-only (get-maintenance-nonce)
  (var-get maintenance-nonce)
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

(define-read-only (calculate-ownership-percentage (machinery-id uint) (farmer principal))
  (let
    (
      (machine (unwrap! (get-machinery machinery-id) (err u0)))
      (owner-data (unwrap! (get-ownership machinery-id farmer) (err u0)))
    )
    (ok (/ (* (get shares-owned owner-data) u10000) (get total-shares machine)))
  )
)

(define-read-only (is-time-slot-available (machinery-id uint) (start-time uint) (end-time uint))
  (let
    (
      (time-range (- end-time start-time))
    )
    (ok (fold check-time-slot-helper
      (list start-time (+ start-time u1) (+ start-time u2) (+ start-time u3) (+ start-time u4))
      { machinery-id: machinery-id, available: true }
    ))
  )
)

(define-private (check-time-slot-helper (time-slot uint) (state { machinery-id: uint, available: bool }))
  (let
    (
      (slot-data (map-get? machinery-time-slots 
        { machinery-id: (get machinery-id state), time-slot: time-slot }))
    )
    (if (get available state)
      (if (is-none slot-data)
        state
        (if (get reserved (unwrap-panic slot-data))
          { machinery-id: (get machinery-id state), available: false }
          state
        )
      )
      state
    )
  )
)

;; Public functions

;; Register new machinery to the cooperative
(define-public (register-machinery 
  (name (string-ascii 50))
  (machine-type (string-ascii 30))
  (total-shares uint)
  (price-per-share uint)
  (hourly-rate uint)
)
  (let
    (
      (machinery-id (+ (var-get machinery-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> total-shares u0) err-invalid-params)
    (asserts! (> price-per-share u0) err-invalid-params)
    (asserts! (> hourly-rate u0) err-invalid-params)
    
    (map-set machinery
      { machinery-id: machinery-id }
      {
        name: name,
        machine-type: machine-type,
        total-shares: total-shares,
        shares-sold: u0,
        price-per-share: price-per-share,
        hourly-rate: hourly-rate,
        total-hours-used: u0,
        status: "available",
        created-at: stacks-block-height,
        owner: contract-owner
      }
    )
    
    (var-set machinery-nonce machinery-id)
    (ok machinery-id)
  )
)

;; Purchase shares in a machinery
(define-public (purchase-shares (machinery-id uint) (num-shares uint))
  (let
    (
      (machine (unwrap! (get-machinery machinery-id) err-not-found))
      (cost (* num-shares (get price-per-share machine)))
      (current-ownership (get-ownership machinery-id tx-sender))
      (new-shares-sold (+ (get shares-sold machine) num-shares))
    )
    (asserts! (> num-shares u0) err-invalid-params)
    (asserts! (<= new-shares-sold (get total-shares machine)) err-insufficient-shares)
    
    ;; Transfer payment
    (unwrap! (stx-transfer? cost tx-sender (as-contract tx-sender)) err-transfer-failed)
    (var-set contract-balance (+ (var-get contract-balance) cost))
    
    ;; Update ownership
    (match current-ownership
      existing-owner
        (map-set ownership
          { machinery-id: machinery-id, farmer: tx-sender }
          {
            shares-owned: (+ (get shares-owned existing-owner) num-shares),
            total-paid: (+ (get total-paid existing-owner) cost),
            joined-at: (get joined-at existing-owner)
          }
        )
      (map-set ownership
        { machinery-id: machinery-id, farmer: tx-sender }
        {
          shares-owned: num-shares,
          total-paid: cost,
          joined-at: stacks-block-height
        }
      )
    )
    
    ;; Update machinery
    (map-set machinery
      { machinery-id: machinery-id }
      (merge machine { shares-sold: new-shares-sold })
    )
    
    (ok true)
  )
)

;; Transfer shares between farmers
(define-public (transfer-shares 
  (machinery-id uint) 
  (recipient principal) 
  (num-shares uint)
)
  (let
    (
      (sender-ownership (unwrap! (get-ownership machinery-id tx-sender) err-not-owner))
      (recipient-ownership (get-ownership machinery-id recipient))
    )
    (asserts! (>= (get shares-owned sender-ownership) num-shares) err-insufficient-shares)
    (asserts! (> num-shares u0) err-invalid-params)
    
    ;; Update sender ownership
    (map-set ownership
      { machinery-id: machinery-id, farmer: tx-sender }
      (merge sender-ownership 
        { shares-owned: (- (get shares-owned sender-ownership) num-shares) }
      )
    )
    
    ;; Update recipient ownership
    (match recipient-ownership
      existing-recipient
        (map-set ownership
          { machinery-id: machinery-id, farmer: recipient }
          (merge existing-recipient
            { shares-owned: (+ (get shares-owned existing-recipient) num-shares) }
          )
        )
      (map-set ownership
        { machinery-id: machinery-id, farmer: recipient }
        {
          shares-owned: num-shares,
          total-paid: u0,
          joined-at: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

;; Create a reservation for machinery
(define-public (create-reservation
  (machinery-id uint)
  (start-time uint)
  (end-time uint)
  (estimated-hours uint)
)
  (let
    (
      (reservation-id (+ (var-get reservation-nonce) u1))
      (machine (unwrap! (get-machinery machinery-id) err-not-found))
      (ownership-data (unwrap! (get-ownership machinery-id tx-sender) err-not-owner))
    )
    (asserts! (> (get shares-owned ownership-data) u0) err-not-owner)
    (asserts! (< start-time end-time) err-invalid-time)
    (asserts! (>= start-time stacks-block-height) err-past-reservation)
    (asserts! (> estimated-hours u0) err-invalid-params)
    
    ;; Mark time slots as reserved
    (map-set machinery-time-slots
      { machinery-id: machinery-id, time-slot: start-time }
      { reserved: true, reservation-id: reservation-id }
    )
    
    (map-set reservations
      { reservation-id: reservation-id }
      {
        machinery-id: machinery-id,
        farmer: tx-sender,
        start-time: start-time,
        end-time: end-time,
        estimated-hours: estimated-hours,
        status: "active",
        created-at: stacks-block-height
      }
    )
    
    (var-set reservation-nonce reservation-id)
    (ok reservation-id)
  )
)

;; Cancel a reservation
(define-public (cancel-reservation (reservation-id uint))
  (let
    (
      (reservation (unwrap! (get-reservation reservation-id) err-reservation-not-found))
    )
    (asserts! (is-eq tx-sender (get farmer reservation)) err-unauthorized)
    (asserts! (>= (get start-time reservation) stacks-block-height) err-past-reservation)
    
    ;; Update reservation status
    (map-set reservations
      { reservation-id: reservation-id }
      (merge reservation { status: "cancelled" })
    )
    
    ;; Free up time slot
    (map-delete machinery-time-slots
      { machinery-id: (get machinery-id reservation), time-slot: (get start-time reservation) }
    )
    
    (ok true)
  )
)

;; Record usage after completing work
(define-public (record-usage
  (machinery-id uint)
  (reservation-id uint)
  (actual-hours uint)
  (notes (string-ascii 100))
)
  (let
    (
      (usage-id (+ (var-get usage-nonce) u1))
      (machine (unwrap! (get-machinery machinery-id) err-not-found))
      (reservation (unwrap! (get-reservation reservation-id) err-reservation-not-found))
      (cost (* actual-hours (get hourly-rate machine)))
      (farmer-balance (get-farmer-balance tx-sender))
    )
    (asserts! (is-eq tx-sender (get farmer reservation)) err-unauthorized)
    (asserts! (is-eq machinery-id (get machinery-id reservation)) err-invalid-params)
    (asserts! (> actual-hours u0) err-invalid-params)
    (asserts! (>= (get balance farmer-balance) cost) err-insufficient-funds)
    
    ;; Deduct from farmer balance
    (map-set farmer-balances
      { farmer: tx-sender }
      {
        balance: (- (get balance farmer-balance) cost),
        total-deposits: (get total-deposits farmer-balance),
        total-usage-fees: (+ (get total-usage-fees farmer-balance) cost)
      }
    )
    
    ;; Add to contract balance
    (var-set contract-balance (+ (var-get contract-balance) cost))
    
    ;; Record usage
    (map-set usage-logs
      { usage-id: usage-id }
      {
        machinery-id: machinery-id,
        farmer: tx-sender,
        reservation-id: reservation-id,
        actual-hours: actual-hours,
        cost: cost,
        recorded-at: stacks-block-height,
        notes: notes
      }
    )
    
    ;; Update machinery total hours
    (map-set machinery
      { machinery-id: machinery-id }
      (merge machine { total-hours-used: (+ (get total-hours-used machine) actual-hours) })
    )
    
    ;; Mark reservation as completed
    (map-set reservations
      { reservation-id: reservation-id }
      (merge reservation { status: "completed" })
    )
    
    (var-set usage-nonce usage-id)
    (ok usage-id)
  )
)

;; Submit maintenance record and distribute costs
(define-public (submit-maintenance
  (machinery-id uint)
  (maintenance-type (string-ascii 50))
  (cost uint)
  (description (string-ascii 150))
)
  (let
    (
      (maintenance-id (+ (var-get maintenance-nonce) u1))
      (machine (unwrap! (get-machinery machinery-id) err-not-found))
      (cost-per-share (/ cost (get total-shares machine)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> cost u0) err-invalid-params)
    
    (map-set maintenance-records
      { maintenance-id: maintenance-id }
      {
        machinery-id: machinery-id,
        maintenance-type: maintenance-type,
        cost: cost,
        performed-at: stacks-block-height,
        performed-by: tx-sender,
        description: description,
        cost-per-share: cost-per-share
      }
    )
    
    (var-set maintenance-nonce maintenance-id)
    (ok maintenance-id)
  )
)

;; Deposit funds to farmer account for usage fees
(define-public (deposit-funds (amount uint))
  (let
    (
      (farmer-balance (get-farmer-balance tx-sender))
    )
    (asserts! (> amount u0) err-invalid-params)
    
    (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
    
    (map-set farmer-balances
      { farmer: tx-sender }
      {
        balance: (+ (get balance farmer-balance) amount),
        total-deposits: (+ (get total-deposits farmer-balance) amount),
        total-usage-fees: (get total-usage-fees farmer-balance)
      }
    )
    
    (ok true)
  )
)

;; Withdraw unused funds from farmer account
(define-public (withdraw-funds (amount uint))
  (let
    (
      (farmer-balance (get-farmer-balance tx-sender))
    )
    (asserts! (> amount u0) err-invalid-params)
    (asserts! (>= (get balance farmer-balance) amount) err-insufficient-funds)
    
    (unwrap! (as-contract (stx-transfer? amount tx-sender tx-sender)) err-transfer-failed)
    
    (map-set farmer-balances
      { farmer: tx-sender }
      {
        balance: (- (get balance farmer-balance) amount),
        total-deposits: (get total-deposits farmer-balance),
        total-usage-fees: (get total-usage-fees farmer-balance)
      }
    )
    
    (ok true)
  )
)

;; Update machinery status
(define-public (update-machinery-status (machinery-id uint) (new-status (string-ascii 20)))
  (let
    (
      (machine (unwrap! (get-machinery machinery-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set machinery
      { machinery-id: machinery-id }
      (merge machine { status: new-status })
    )
    
    (ok true)
  )
)

;; title: machinery-coop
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

