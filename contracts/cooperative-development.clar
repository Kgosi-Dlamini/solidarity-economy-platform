;; Cooperative Development Contract
;; Manages cooperative business development, resource sharing, and mutual aid coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var cooperative-count uint u0)
(define-data-var resource-pool-count uint u0)
(define-data-var mutual-aid-request-count uint u0)
(define-data-var education-resource-count uint u0)
(define-data-var time-bank-transaction-count uint u0)

;; Data Maps
(define-map cooperatives
  uint
  {
    name: (string-ascii 100),
    founder: principal,
    member-count: uint,
    created-at: uint,
    status: (string-ascii 20),
    total-resources: uint
  }
)

(define-map cooperative-members
  { coop-id: uint, member: principal }
  {
    joined-at: uint,
    contribution: uint,
    role: (string-ascii 50)
  }
)

(define-map resource-pools
  uint
  {
    coop-id: uint,
    resource-type: (string-ascii 50),
    total-amount: uint,
    available-amount: uint,
    created-by: principal,
    created-at: uint
  }
)

(define-map mutual-aid-requests
  uint
  {
    requester: principal,
    coop-id: uint,
    request-type: (string-ascii 50),
    amount-needed: uint,
    description: (string-ascii 200),
    status: (string-ascii 20),
    created-at: uint,
    fulfilled-by: (optional principal),
    fulfilled-at: (optional uint)
  }
)

(define-map education-resources
  uint
  {
    title: (string-ascii 100),
    resource-type: (string-ascii 50),
    provider: principal,
    coop-id: uint,
    participants: uint,
    created-at: uint
  }
)

(define-map time-bank-balances
  { coop-id: uint, member: principal }
  uint
)

(define-map time-bank-transactions
  uint
  {
    coop-id: uint,
    from-member: principal,
    to-member: principal,
    hours: uint,
    service-type: (string-ascii 100),
    completed-at: uint
  }
)

;; Private Functions
(define-private (is-cooperative-member (coop-id uint) (member principal))
  (is-some (map-get? cooperative-members { coop-id: coop-id, member: member }))
)

;; Public Functions

;; Register a new cooperative
(define-public (register-cooperative (name (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get cooperative-count) u1))
    )
    (map-set cooperatives new-id
      {
        name: name,
        founder: tx-sender,
        member-count: u1,
        created-at: stacks-block-height,
        status: "active",
        total-resources: u0
      }
    )
    (map-set cooperative-members { coop-id: new-id, member: tx-sender }
      {
        joined-at: stacks-block-height,
        contribution: u0,
        role: "founder"
      }
    )
    (var-set cooperative-count new-id)
    (ok new-id)
  )
)

;; Add member to cooperative
(define-public (add-member (coop-id uint) (new-member principal) (role (string-ascii 50)))
  (let
    (
      (coop (unwrap! (map-get? cooperatives coop-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get founder coop)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (not (is-cooperative-member coop-id new-member)) err-already-exists)
    (map-set cooperative-members { coop-id: coop-id, member: new-member }
      {
        joined-at: stacks-block-height,
        contribution: u0,
        role: role
      }
    )
    (map-set cooperatives coop-id
      (merge coop { member-count: (+ (get member-count coop) u1) })
    )
    (ok true)
  )
)

;; Create resource pool
(define-public (create-resource-pool (coop-id uint) (resource-type (string-ascii 50)) (initial-amount uint))
  (let
    (
      (new-pool-id (+ (var-get resource-pool-count) u1))
    )
    (asserts! (is-cooperative-member coop-id tx-sender) err-unauthorized)
    (asserts! (> initial-amount u0) err-invalid-amount)
    (map-set resource-pools new-pool-id
      {
        coop-id: coop-id,
        resource-type: resource-type,
        total-amount: initial-amount,
        available-amount: initial-amount,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    (var-set resource-pool-count new-pool-id)
    (ok new-pool-id)
  )
)

;; Submit mutual aid request
(define-public (submit-mutual-aid-request
    (coop-id uint)
    (request-type (string-ascii 50))
    (amount-needed uint)
    (description (string-ascii 200))
  )
  (let
    (
      (new-request-id (+ (var-get mutual-aid-request-count) u1))
    )
    (asserts! (is-cooperative-member coop-id tx-sender) err-unauthorized)
    (asserts! (> amount-needed u0) err-invalid-amount)
    (map-set mutual-aid-requests new-request-id
      {
        requester: tx-sender,
        coop-id: coop-id,
        request-type: request-type,
        amount-needed: amount-needed,
        description: description,
        status: "pending",
        created-at: stacks-block-height,
        fulfilled-by: none,
        fulfilled-at: none
      }
    )
    (var-set mutual-aid-request-count new-request-id)
    (ok new-request-id)
  )
)

;; Fulfill mutual aid request
(define-public (fulfill-mutual-aid-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? mutual-aid-requests request-id) err-not-found))
    )
    (asserts! (is-cooperative-member (get coop-id request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status request) "pending") err-invalid-status)
    (map-set mutual-aid-requests request-id
      (merge request
        {
          status: "fulfilled",
          fulfilled-by: (some tx-sender),
          fulfilled-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

;; Add education resource
(define-public (add-education-resource
    (title (string-ascii 100))
    (resource-type (string-ascii 50))
    (coop-id uint)
  )
  (let
    (
      (new-resource-id (+ (var-get education-resource-count) u1))
    )
    (asserts! (is-cooperative-member coop-id tx-sender) err-unauthorized)
    (map-set education-resources new-resource-id
      {
        title: title,
        resource-type: resource-type,
        provider: tx-sender,
        coop-id: coop-id,
        participants: u0,
        created-at: stacks-block-height
      }
    )
    (var-set education-resource-count new-resource-id)
    (ok new-resource-id)
  )
)

;; Record time bank transaction
(define-public (record-time-bank-transaction
    (coop-id uint)
    (to-member principal)
    (hours uint)
    (service-type (string-ascii 100))
  )
  (let
    (
      (new-transaction-id (+ (var-get time-bank-transaction-count) u1))
      (from-balance (default-to u0 (map-get? time-bank-balances { coop-id: coop-id, member: tx-sender })))
      (to-balance (default-to u0 (map-get? time-bank-balances { coop-id: coop-id, member: to-member })))
    )
    (asserts! (is-cooperative-member coop-id tx-sender) err-unauthorized)
    (asserts! (is-cooperative-member coop-id to-member) err-unauthorized)
    (asserts! (> hours u0) err-invalid-amount)
    (map-set time-bank-transactions new-transaction-id
      {
        coop-id: coop-id,
        from-member: tx-sender,
        to-member: to-member,
        hours: hours,
        service-type: service-type,
        completed-at: stacks-block-height
      }
    )
    (map-set time-bank-balances { coop-id: coop-id, member: tx-sender }
      (+ from-balance hours)
    )
    (map-set time-bank-balances { coop-id: coop-id, member: to-member }
      (if (>= to-balance hours) (- to-balance hours) u0)
    )
    (var-set time-bank-transaction-count new-transaction-id)
    (ok new-transaction-id)
  )
)

;; Read-only Functions

(define-read-only (get-cooperative (coop-id uint))
  (map-get? cooperatives coop-id)
)

(define-read-only (get-cooperative-member (coop-id uint) (member principal))
  (map-get? cooperative-members { coop-id: coop-id, member: member })
)

(define-read-only (get-resource-pool (pool-id uint))
  (map-get? resource-pools pool-id)
)

(define-read-only (get-mutual-aid-request (request-id uint))
  (map-get? mutual-aid-requests request-id)
)

(define-read-only (get-education-resource (resource-id uint))
  (map-get? education-resources resource-id)
)

(define-read-only (get-time-bank-balance (coop-id uint) (member principal))
  (ok (default-to u0 (map-get? time-bank-balances { coop-id: coop-id, member: member })))
)

(define-read-only (get-cooperative-count)
  (ok (var-get cooperative-count))
)

(define-read-only (get-mutual-aid-request-count)
  (ok (var-get mutual-aid-request-count))
)

;; title: cooperative-development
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

