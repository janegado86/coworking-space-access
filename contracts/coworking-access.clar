;; Co-Working Space Access Management Contract
;; Manages NFT-based access passes for physical coworking spaces

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-location-not-found (err u102))
(define-constant err-pass-not-found (err u103))
(define-constant err-pass-expired (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-location-at-capacity (err u106))
(define-constant err-invalid-duration (err u107))
(define-constant err-location-inactive (err u108))
(define-constant err-pass-already-active (err u109))
(define-constant err-not-pass-owner (err u110))
(define-constant err-invalid-parameters (err u111))

;; Pass type constants
(define-constant pass-type-hourly u1)
(define-constant pass-type-daily u2)
(define-constant pass-type-weekly u3)
(define-constant pass-type-monthly u4)

;; Time duration constants (in blocks, ~10 minutes per block)
(define-constant blocks-per-hour u6)
(define-constant blocks-per-day u144)
(define-constant blocks-per-week u1008)
(define-constant blocks-per-month u4320)

;; Data Variables
(define-data-var next-pass-id uint u1)
(define-data-var next-location-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var contract-paused bool false)

;; Data Maps

;; Location registry: stores all coworking space locations
(define-map locations
  uint
  {
    operator: principal,
    name: (string-ascii 50),
    capacity: uint,
    current-occupancy: uint,
    hourly-rate: uint,
    daily-rate: uint,
    weekly-rate: uint,
    monthly-rate: uint,
    is-active: bool,
    total-revenue: uint,
    created-at: uint
  }
)

;; Access pass registry: stores all NFT passes
(define-map access-passes
  uint
  {
    owner: principal,
    location-id: uint,
    pass-type: uint,
    duration-blocks: uint,
    purchase-time: uint,
    expiration-time: uint,
    usage-count: uint,
    is-active: bool,
    amount-paid: uint
  }
)

;; Track passes owned by each user
(define-map user-passes
  { user: principal, pass-id: uint }
  bool
)

;; Track active passes at each location
(define-map location-active-passes
  { location-id: uint, pass-id: uint }
  bool
)

;; Operator authorization
(define-map authorized-operators
  principal
  bool
)

;; Access history log
(define-map access-log
  { pass-id: uint, entry-number: uint }
  {
    location-id: uint,
    access-time: uint,
    exit-time: (optional uint)
  }
)

;; NFT definition for access passes
(define-non-fungible-token access-pass uint)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-operator)
  (or 
    (is-contract-owner)
    (default-to false (map-get? authorized-operators tx-sender))
  )
)

(define-private (calculate-expiration-time (pass-type uint) (purchase-time uint))
  (let
    (
      (duration (if (is-eq pass-type pass-type-hourly)
                    blocks-per-hour
                    (if (is-eq pass-type pass-type-daily)
                        blocks-per-day
                        (if (is-eq pass-type pass-type-weekly)
                            blocks-per-week
                            blocks-per-month))))
    )
    (+ purchase-time duration)
  )
)

(define-private (get-pass-rate (location-id uint) (pass-type uint))
  (let
    (
      (location (unwrap! (map-get? locations location-id) u0))
    )
    (if (is-eq pass-type pass-type-hourly)
        (get hourly-rate location)
        (if (is-eq pass-type pass-type-daily)
            (get daily-rate location)
            (if (is-eq pass-type pass-type-weekly)
                (get weekly-rate location)
                (get monthly-rate location))))
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Read-Only Functions

(define-read-only (get-location (location-id uint))
  (map-get? locations location-id)
)

(define-read-only (get-pass (pass-id uint))
  (map-get? access-passes pass-id)
)

(define-read-only (get-pass-owner (pass-id uint))
  (ok (nft-get-owner? access-pass pass-id))
)

(define-read-only (is-pass-valid (pass-id uint))
  (match (map-get? access-passes pass-id)
    pass (ok (and 
      (get is-active pass)
      (< stacks-block-height (get expiration-time pass))
    ))
    (ok false)
  )
)

(define-read-only (get-location-occupancy (location-id uint))
  (let
    (
      (location (unwrap! (map-get? locations location-id) (ok u0)))
    )
    (ok (get current-occupancy location))
  )
)

(define-read-only (can-access-location (pass-id uint) (location-id uint))
  (match (map-get? access-passes pass-id)
    pass (match (map-get? locations location-id)
      location (ok (and
        (is-eq (get location-id pass) location-id)
        (get is-active pass)
        (get is-active location)
        (< stacks-block-height (get expiration-time pass))
        (< (get current-occupancy location) (get capacity location))
      ))
      (ok false)
    )
    (ok false)
  )
)

(define-read-only (get-platform-fee-rate)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Public Functions

;; Initialize a new coworking location
(define-public (register-location 
    (name (string-ascii 50))
    (capacity uint)
    (hourly-rate uint)
    (daily-rate uint)
    (weekly-rate uint)
    (monthly-rate uint)
  )
  (let
    (
      (location-id (var-get next-location-id))
    )
    (asserts! (is-authorized-operator) err-not-authorized)
    (asserts! (> capacity u0) err-invalid-parameters)
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    
    (map-set locations location-id
      {
        operator: tx-sender,
        name: name,
        capacity: capacity,
        current-occupancy: u0,
        hourly-rate: hourly-rate,
        daily-rate: daily-rate,
        weekly-rate: weekly-rate,
        monthly-rate: monthly-rate,
        is-active: true,
        total-revenue: u0,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-location-id (+ location-id u1))
    (ok location-id)
  )
)

;; Purchase an access pass
(define-public (purchase-pass (location-id uint) (pass-type uint))
  (let
    (
      (pass-id (var-get next-pass-id))
      (location (unwrap! (map-get? locations location-id) err-location-not-found))
      (rate (get-pass-rate location-id pass-type))
      (platform-fee (calculate-platform-fee rate))
      (operator-payment (- rate platform-fee))
      (purchase-time stacks-block-height)
      (expiration-time (calculate-expiration-time pass-type purchase-time))
    )
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (get is-active location) err-location-inactive)
    (asserts! (>= pass-type pass-type-hourly) err-invalid-duration)
    (asserts! (<= pass-type pass-type-monthly) err-invalid-duration)
    (asserts! (> rate u0) err-insufficient-payment)
    
    ;; Transfer payment
    (try! (stx-transfer? rate tx-sender (as-contract tx-sender)))
    (try! (as-contract (stx-transfer? operator-payment tx-sender (get operator location))))
    
    ;; Mint NFT pass
    (try! (nft-mint? access-pass pass-id tx-sender))
    
    ;; Store pass data
    (map-set access-passes pass-id
      {
        owner: tx-sender,
        location-id: location-id,
        pass-type: pass-type,
        duration-blocks: (- expiration-time purchase-time),
        purchase-time: purchase-time,
        expiration-time: expiration-time,
        usage-count: u0,
        is-active: true,
        amount-paid: rate
      }
    )
    
    ;; Track user ownership
    (map-set user-passes { user: tx-sender, pass-id: pass-id } true)
    
    ;; Update location revenue
    (map-set locations location-id
      (merge location { total-revenue: (+ (get total-revenue location) rate) })
    )
    
    (var-set next-pass-id (+ pass-id u1))
    (ok pass-id)
  )
)

;; Verify access and check into location
(define-public (check-in (pass-id uint))
  (let
    (
      (pass (unwrap! (map-get? access-passes pass-id) err-pass-not-found))
      (location (unwrap! (map-get? locations (get location-id pass)) err-location-not-found))
      (pass-owner (unwrap! (nft-get-owner? access-pass pass-id) err-pass-not-found))
    )
    (asserts! (is-eq tx-sender pass-owner) err-not-pass-owner)
    (asserts! (get is-active pass) err-pass-expired)
    (asserts! (get is-active location) err-location-inactive)
    (asserts! (< stacks-block-height (get expiration-time pass)) err-pass-expired)
    (asserts! (< (get current-occupancy location) (get capacity location)) err-location-at-capacity)
    
    ;; Update occupancy
    (map-set locations (get location-id pass)
      (merge location { current-occupancy: (+ (get current-occupancy location) u1) })
    )
    
    ;; Log access
    (map-set access-log 
      { pass-id: pass-id, entry-number: (get usage-count pass) }
      {
        location-id: (get location-id pass),
        access-time: stacks-block-height,
        exit-time: none
      }
    )
    
    ;; Update pass usage
    (map-set access-passes pass-id
      (merge pass { usage-count: (+ (get usage-count pass) u1) })
    )
    
    ;; Mark pass as active at location
    (map-set location-active-passes 
      { location-id: (get location-id pass), pass-id: pass-id }
      true
    )
    
    (ok true)
  )
)

;; Check out from location
(define-public (check-out (pass-id uint))
  (let
    (
      (pass (unwrap! (map-get? access-passes pass-id) err-pass-not-found))
      (location (unwrap! (map-get? locations (get location-id pass)) err-location-not-found))
      (pass-owner (unwrap! (nft-get-owner? access-pass pass-id) err-pass-not-found))
      (last-entry (- (get usage-count pass) u1))
    )
    (asserts! (is-eq tx-sender pass-owner) err-not-pass-owner)
    (asserts! (> (get current-occupancy location) u0) err-invalid-parameters)
    
    ;; Update occupancy
    (map-set locations (get location-id pass)
      (merge location { current-occupancy: (- (get current-occupancy location) u1) })
    )
    
    ;; Update access log with exit time
    (let
      (
      (log-entry (unwrap! (map-get? access-log { pass-id: pass-id, entry-number: last-entry }) err-pass-not-found))
      )
      (map-set access-log
        { pass-id: pass-id, entry-number: last-entry }
        (merge log-entry { exit-time: (some stacks-block-height) })
      )
    )
    
    ;; Remove active status
    (map-delete location-active-passes
      { location-id: (get location-id pass), pass-id: pass-id }
    )
    
    (ok true)
  )
)

;; Transfer pass to another user
(define-public (transfer-pass (pass-id uint) (recipient principal))
  (let
    (
      (pass (unwrap! (map-get? access-passes pass-id) err-pass-not-found))
      (pass-owner (unwrap! (nft-get-owner? access-pass pass-id) err-pass-not-found))
    )
    (asserts! (is-eq tx-sender pass-owner) err-not-pass-owner)
    (asserts! (get is-active pass) err-pass-expired)
    
    ;; Transfer NFT
    (try! (nft-transfer? access-pass pass-id tx-sender recipient))
    
    ;; Update pass owner
    (map-set access-passes pass-id
      (merge pass { owner: recipient })
    )
    
    ;; Update user tracking
    (map-delete user-passes { user: tx-sender, pass-id: pass-id })
    (map-set user-passes { user: recipient, pass-id: pass-id } true)
    
    (ok true)
  )
)

;; Update location pricing
(define-public (update-location-rates
    (location-id uint)
    (hourly-rate uint)
    (daily-rate uint)
    (weekly-rate uint)
    (monthly-rate uint)
  )
  (let
    (
      (location (unwrap! (map-get? locations location-id) err-location-not-found))
    )
    (asserts! (is-eq tx-sender (get operator location)) err-not-authorized)
    
    (map-set locations location-id
      (merge location {
        hourly-rate: hourly-rate,
        daily-rate: daily-rate,
        weekly-rate: weekly-rate,
        monthly-rate: monthly-rate
      })
    )
    (ok true)
  )
)

;; Update location capacity
(define-public (update-location-capacity (location-id uint) (new-capacity uint))
  (let
    (
      (location (unwrap! (map-get? locations location-id) err-location-not-found))
    )
    (asserts! (is-eq tx-sender (get operator location)) err-not-authorized)
    (asserts! (>= new-capacity (get current-occupancy location)) err-invalid-parameters)
    
    (map-set locations location-id
      (merge location { capacity: new-capacity })
    )
    (ok true)
  )
)

;; Toggle location active status
(define-public (toggle-location-status (location-id uint))
  (let
    (
      (location (unwrap! (map-get? locations location-id) err-location-not-found))
    )
    (asserts! (is-eq tx-sender (get operator location)) err-not-authorized)
    
    (map-set locations location-id
      (merge location { is-active: (not (get is-active location)) })
    )
    (ok true)
  )
)

;; Deactivate expired pass
(define-public (deactivate-pass (pass-id uint))
  (let
    (
      (pass (unwrap! (map-get? access-passes pass-id) err-pass-not-found))
    )
    (asserts! (>= stacks-block-height (get expiration-time pass)) err-not-authorized)
    
    (map-set access-passes pass-id
      (merge pass { is-active: false })
    )
    (ok true)
  )
)

;; Admin functions

(define-public (add-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorized-operators operator true)
    (ok true)
  )
)

(define-public (remove-operator (operator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-delete authorized-operators operator)
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-parameters) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: coworking-access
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

