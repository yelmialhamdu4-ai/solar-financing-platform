;; Community Solar Financing Platform
;; A decentralized platform for residents to co-fund local solar projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-project-not-found (err u101))
(define-constant err-invalid-status (err u102))
(define-constant err-funding-goal-not-met (err u103))
(define-constant err-contribution-too-low (err u104))
(define-constant err-project-expired (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-no-contribution (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-invalid-params (err u109))
(define-constant err-transfer-failed (err u110))

;; Platform configuration constants
(define-constant min-funding-goal u10000000000) ;; 10,000 STX in microSTX
(define-constant max-funding-goal u1000000000000) ;; 1,000,000 STX in microSTX
(define-constant min-contribution u100000000) ;; 100 STX in microSTX
(define-constant funding-deadline-blocks u12960) ;; Approximately 90 days

;; Data Variables
(define-data-var project-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-platform-fees uint u0)

;; Project status enumeration
(define-constant status-funding u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Maps

;; Projects map: stores all solar project information
(define-map projects
  { project-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    owner: principal,
    funding-goal: uint,
    amount-raised: uint,
    capacity-kw: uint,
    status: uint,
    created-at: uint,
    deadline: uint,
    total-energy-produced: uint,
    contributor-count: uint,
    approved-at: uint
  }
)

;; Contributions map: tracks individual contributions to projects
(define-map contributions
  { project-id: uint, contributor: principal }
  {
    amount: uint,
    share-percentage: uint,
    contributed-at: uint
  }
)

;; Energy production records: monthly energy production tracking
(define-map energy-production
  { project-id: uint, record-id: uint }
  {
    energy-kwh: uint,
    recorded-at: uint,
    recorded-by: principal
  }
)

;; Project production counter: tracks number of production records per project
(define-map project-production-count
  { project-id: uint }
  { count: uint }
)

;; Contributor rewards balance
(define-map contributor-balances
  { project-id: uint, contributor: principal }
  { balance: uint }
)

;; Project contributors list for iteration
(define-map project-contributors
  { project-id: uint, index: uint }
  { contributor: principal }
)

;; Read-only functions

(define-read-only (get-project-details (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-contribution (project-id uint) (contributor principal))
  (map-get? contributions { project-id: project-id, contributor: contributor })
)

(define-read-only (get-energy-production-record (project-id uint) (record-id uint))
  (map-get? energy-production { project-id: project-id, record-id: record-id })
)

(define-read-only (get-contributor-balance (project-id uint) (contributor principal))
  (default-to { balance: u0 }
    (map-get? contributor-balances { project-id: project-id, contributor: contributor })
  )
)

(define-read-only (get-contributor-share (project-id uint) (contributor principal))
  (match (map-get? contributions { project-id: project-id, contributor: contributor })
    contribution (ok (get share-percentage contribution))
    (ok u0)
  )
)

(define-read-only (get-total-energy-produced (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get total-energy-produced project))
    err-project-not-found
  )
)

(define-read-only (get-project-status (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get status project))
    err-project-not-found
  )
)

(define-read-only (get-platform-fees)
  (ok (var-get total-platform-fees))
)

(define-read-only (get-current-project-id)
  (ok (var-get project-id-nonce))
)

;; Public functions

(define-public (create-project 
  (name (string-ascii 100))
  (location (string-ascii 200))
  (funding-goal uint)
  (capacity-kw uint)
  )
  (let
    (
      (new-project-id (+ (var-get project-id-nonce) u1))
      (current-block stacks-block-height)
      (project-deadline (+ current-block funding-deadline-blocks))
    )
    (asserts! (and (>= funding-goal min-funding-goal) (<= funding-goal max-funding-goal)) err-invalid-params)
    (asserts! (> capacity-kw u0) err-invalid-params)
    (asserts! (> (len name) u0) err-invalid-params)
    (asserts! (> (len location) u0) err-invalid-params)
    
    (map-set projects
      { project-id: new-project-id }
      {
        name: name,
        location: location,
        owner: tx-sender,
        funding-goal: funding-goal,
        amount-raised: u0,
        capacity-kw: capacity-kw,
        status: status-funding,
        created-at: current-block,
        deadline: project-deadline,
        total-energy-produced: u0,
        contributor-count: u0,
        approved-at: u0
      }
    )
    
    (var-set project-id-nonce new-project-id)
    (ok new-project-id)
  )
)

(define-public (contribute-to-project (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (existing-contribution (map-get? contributions { project-id: project-id, contributor: tx-sender }))
      (current-contribution (match existing-contribution contrib (get amount contrib) u0))
      (new-total-contribution (+ current-contribution amount))
      (new-amount-raised (+ (get amount-raised project) amount))
      (contributor-index (get contributor-count project))
    )
    (asserts! (>= amount min-contribution) err-contribution-too-low)
    (asserts! (is-eq (get status project) status-funding) err-invalid-status)
    (asserts! (<= stacks-block-height (get deadline project)) err-project-expired)
    (asserts! (<= new-amount-raised (get funding-goal project)) err-invalid-amount)
    
    ;; Transfer STX from contributor to contract
    (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
    
    ;; Update or create contribution record
    (map-set contributions
      { project-id: project-id, contributor: tx-sender }
      {
        amount: new-total-contribution,
        share-percentage: u0, ;; Will be calculated when project is approved
        contributed-at: stacks-block-height
      }
    )
    
    ;; Add contributor to project contributors list if new
    (if (is-none existing-contribution)
      (begin
        (map-set project-contributors
          { project-id: project-id, index: contributor-index }
          { contributor: tx-sender }
        )
        (map-set projects
          { project-id: project-id }
          (merge project { 
            amount-raised: new-amount-raised,
            contributor-count: (+ contributor-index u1)
          })
        )
      )
      (map-set projects
        { project-id: project-id }
        (merge project { amount-raised: new-amount-raised })
      )
    )
    
    (ok new-total-contribution)
  )
)

(define-public (approve-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status project) status-funding) err-invalid-status)
    (asserts! (>= (get amount-raised project) (get funding-goal project)) err-funding-goal-not-met)
    
    ;; Update project status to active
    (map-set projects
      { project-id: project-id }
      (merge project { 
        status: status-active,
        approved-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (cancel-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get owner project))
      (is-eq tx-sender contract-owner)
    ) err-unauthorized)
    (asserts! (is-eq (get status project) status-funding) err-invalid-status)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: status-cancelled })
    )
    
    (ok true)
  )
)

(define-public (claim-refund (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (contribution (unwrap! (map-get? contributions { project-id: project-id, contributor: tx-sender }) err-no-contribution))
      (refund-amount (get amount contribution))
    )
    (asserts! (is-eq (get status project) status-cancelled) err-invalid-status)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    ;; Transfer refund from contract to contributor
    (unwrap! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)) err-transfer-failed)
    
    ;; Clear contribution record
    (map-delete contributions { project-id: project-id, contributor: tx-sender })
    
    (ok refund-amount)
  )
)

(define-public (record-energy-production (project-id uint) (energy-kwh uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (production-count-data (default-to { count: u0 } (map-get? project-production-count { project-id: project-id })))
      (current-count (get count production-count-data))
      (new-record-id (+ current-count u1))
      (new-total-energy (+ (get total-energy-produced project) energy-kwh))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (> energy-kwh u0) err-invalid-amount)
    
    ;; Record energy production
    (map-set energy-production
      { project-id: project-id, record-id: new-record-id }
      {
        energy-kwh: energy-kwh,
        recorded-at: stacks-block-height,
        recorded-by: tx-sender
      }
    )
    
    ;; Update production count
    (map-set project-production-count
      { project-id: project-id }
      { count: new-record-id }
    )
    
    ;; Update project total energy
    (map-set projects
      { project-id: project-id }
      (merge project { total-energy-produced: new-total-energy })
    )
    
    (ok new-record-id)
  )
)

(define-public (distribute-rewards (project-id uint) (reward-amount uint) (contributor-index uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (contributor-record (map-get? project-contributors { project-id: project-id, index: contributor-index }))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (> reward-amount u0) err-invalid-amount)
    
    ;; Distribute to specific contributor if they exist
    (match contributor-record
      record
      (let
        (
          (contributor-principal (get contributor record))
          (contribution (unwrap! (map-get? contributions { project-id: project-id, contributor: contributor-principal }) err-no-contribution))
          (contributor-reward (/ (* reward-amount (get share-percentage contribution)) u10000))
          (current-balance (get balance (default-to { balance: u0 } (map-get? contributor-balances { project-id: project-id, contributor: contributor-principal }))))
          (new-balance (+ current-balance contributor-reward))
        )
        ;; Update contributor balance
        (map-set contributor-balances
          { project-id: project-id, contributor: contributor-principal }
          { balance: new-balance }
        )
        (ok new-balance)
      )
      (ok u0)
    )
  )
)

(define-public (withdraw-rewards (project-id uint))
  (let
    (
      (balance-record (unwrap! (map-get? contributor-balances { project-id: project-id, contributor: tx-sender }) err-no-contribution))
      (withdrawal-amount (get balance balance-record))
    )
    (asserts! (> withdrawal-amount u0) err-insufficient-balance)
    
    ;; Transfer rewards from contract to contributor
    (unwrap! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)) err-transfer-failed)
    
    ;; Reset balance to zero
    (map-set contributor-balances
      { project-id: project-id, contributor: tx-sender }
      { balance: u0 }
    )
    
    (ok withdrawal-amount)
  )
)

(define-public (complete-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: status-completed })
    )
    
    (ok true)
  )
)

;; Public function to calculate shares for a specific contributor
(define-public (calculate-contributor-share (project-id uint) (contributor-index uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (contributor-record (unwrap! (map-get? project-contributors { project-id: project-id, index: contributor-index }) err-no-contribution))
      (contributor-principal (get contributor contributor-record))
      (contribution (unwrap! (map-get? contributions { project-id: project-id, contributor: contributor-principal }) err-no-contribution))
      (total-raised (get amount-raised project))
      (share-percentage (/ (* (get amount contribution) u10000) total-raised))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    
    ;; Update contribution with calculated share
    (map-set contributions
      { project-id: project-id, contributor: contributor-principal }
      (merge contribution { share-percentage: share-percentage })
    )
    
    (ok share-percentage)
  )
)

;; title: community-solar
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

