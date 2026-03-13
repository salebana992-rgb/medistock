;; MediStock - Hospital Supply Management System
;; A comprehensive blockchain-based solution for tracking medical supplies

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-SUPPLY-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-STOCK (err u102))
(define-constant ERR-INVALID-QUANTITY (err u103))
(define-constant ERR-SUPPLY-EXISTS (err u104))
(define-constant ERR-INVALID-THRESHOLD (err u105))
(define-constant ERR-USER-NOT-AUTHORIZED (err u106))
(define-constant ERR-EXPIRED-SUPPLY (err u107))
(define-constant ERR-INVALID-DATE (err u108))

;; Data Variables
(define-data-var supply-counter uint u0)
(define-data-var usage-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Supply inventory tracking
(define-map supplies
  { supply-id: uint }
  {
    name: (string-ascii 50),
    category: (string-ascii 20),
    current-quantity: uint,
    min-threshold: uint,
    unit-cost: uint,
    expiration-date: uint,
    supplier: (string-ascii 30),
    location: (string-ascii 30),
    last-updated: uint,
    is-active: bool
  }
)

;; Usage history tracking
(define-map usage-records
  { usage-id: uint }
  {
    supply-id: uint,
    quantity-used: uint,
    used-by: principal,
    timestamp: uint,
    reason: (string-ascii 100),
    approved-by: principal
  }
)

;; Authorized users for supply management
(define-map authorized-users
  { user: principal }
  {
    role: (string-ascii 20),
    department: (string-ascii 30),
    authorized-at: uint,
    is-active: bool
  }
)

;; Emergency alerts for low stock
(define-map emergency-alerts
  { supply-id: uint }
  {
    alert-level: (string-ascii 10),
    triggered-at: uint,
    resolved: bool,
    notified-users: (list 10 principal)
  }
)

;; Supply categories for organization
(define-map supply-categories
  { category: (string-ascii 20) }
  {
    description: (string-ascii 100),
    requires-approval: bool,
    max-consumption: uint
  }
)

;; Restock history
(define-map restock-records
  { restock-id: uint }
  {
    supply-id: uint,
    quantity-added: uint,
    restocked-by: principal,
    timestamp: uint,
    batch-number: (string-ascii 20),
    notes: (string-ascii 100)
  }
)

(define-data-var restock-counter uint u0)

;; Administrative Functions

;; Initialize supply categories
(define-public (initialize-categories)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set supply-categories { category: "PPE" } 
      { description: "Personal Protective Equipment", requires-approval: false, max-consumption: u1000 })
    (map-set supply-categories { category: "Medications" } 
      { description: "Pharmaceutical supplies", requires-approval: true, max-consumption: u100 })
    (map-set supply-categories { category: "Surgical" } 
      { description: "Surgical instruments and supplies", requires-approval: true, max-consumption: u500 })
    (map-set supply-categories { category: "Diagnostic" } 
      { description: "Diagnostic tools and test kits", requires-approval: false, max-consumption: u200 })
    (ok true)
  )
)

;; Authorize a user for supply management
(define-public (authorize-user (user principal) (role (string-ascii 20)) (department (string-ascii 30)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (map-set authorized-users
      { user: user }
      {
        role: role,
        department: department,
        authorized-at: burn-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Check if user is authorized
(define-private (is-authorized (user principal))
  (match (map-get? authorized-users { user: user })
    user-data (get is-active user-data)
    false
  )
)

;; Supply Management Functions

;; Register a new supply in the inventory
(define-public (register-supply 
    (name (string-ascii 50))
    (category (string-ascii 20))
    (initial-quantity uint)
    (min-threshold uint)
    (unit-cost uint)
    (expiration-date uint)
    (supplier (string-ascii 30))
    (location (string-ascii 30))
  )
  (let
    (
      (supply-id (+ (var-get supply-counter) u1))
      (current-time burn-block-height)
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> initial-quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (> expiration-date current-time) ERR-INVALID-DATE)
    (asserts! (> min-threshold u0) ERR-INVALID-THRESHOLD)
    
    (map-set supplies
      { supply-id: supply-id }
      {
        name: name,
        category: category,
        current-quantity: initial-quantity,
        min-threshold: min-threshold,
        unit-cost: unit-cost,
        expiration-date: expiration-date,
        supplier: supplier,
        location: location,
        last-updated: current-time,
        is-active: true
      }
    )
    
    (var-set supply-counter supply-id)
    (ok supply-id)
  )
)

;; Consume supplies with usage tracking
(define-public (consume-supply (supply-id uint) (quantity uint) (reason (string-ascii 100)))
  (let
    (
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) ERR-SUPPLY-NOT-FOUND))
      (usage-id (+ (var-get usage-counter) u1))
      (current-time burn-block-height)
      (current-quantity (get current-quantity supply-data))
      (new-quantity (- current-quantity quantity))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (get is-active supply-data) ERR-SUPPLY-NOT-FOUND)
    (asserts! (>= current-quantity quantity) ERR-INSUFFICIENT-STOCK)
    (asserts! (> (get expiration-date supply-data) current-time) ERR-EXPIRED-SUPPLY)
    
    ;; Update supply quantity
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data {
        current-quantity: new-quantity,
        last-updated: current-time
      })
    )
    
    ;; Record usage
    (map-set usage-records
      { usage-id: usage-id }
      {
        supply-id: supply-id,
        quantity-used: quantity,
        used-by: tx-sender,
        timestamp: current-time,
        reason: reason,
        approved-by: tx-sender
      }
    )
    
    (var-set usage-counter usage-id)
    
    ;; Check for low stock alert
    (if (<= new-quantity (get min-threshold supply-data))
      (unwrap-panic (trigger-emergency-alert supply-id "LOW"))
      true
    )
    
    (ok { usage-id: usage-id, remaining-quantity: new-quantity })
  )
)

;; Restock supplies
(define-public (restock-supply (supply-id uint) (quantity uint) (batch-number (string-ascii 20)) (notes (string-ascii 100)))
  (let
    (
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) ERR-SUPPLY-NOT-FOUND))
      (restock-id (+ (var-get restock-counter) u1))
      (current-time burn-block-height)
      (current-quantity (get current-quantity supply-data))
      (new-quantity (+ current-quantity quantity))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (asserts! (get is-active supply-data) ERR-SUPPLY-NOT-FOUND)
    
    ;; Update supply quantity
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data {
        current-quantity: new-quantity,
        last-updated: current-time
      })
    )
    
    ;; Record restock
    (map-set restock-records
      { restock-id: restock-id }
      {
        supply-id: supply-id,
        quantity-added: quantity,
        restocked-by: tx-sender,
        timestamp: current-time,
        batch-number: batch-number,
        notes: notes
      }
    )
    
    (var-set restock-counter restock-id)
    
    ;; Resolve emergency alert if stock is above threshold
    (if (> new-quantity (get min-threshold supply-data))
      (unwrap-panic (resolve-emergency-alert supply-id))
      true
    )
    
    (ok { restock-id: restock-id, new-quantity: new-quantity })
  )
)

;; Emergency Management Functions

;; Trigger emergency alert for low stock
(define-private (trigger-emergency-alert (supply-id uint) (level (string-ascii 10)))
  (begin
    (map-set emergency-alerts
      { supply-id: supply-id }
      {
        alert-level: level,
        triggered-at: burn-block-height,
        resolved: false,
        notified-users: (list tx-sender)
      }
    )
    (ok true)
  )
)

;; Resolve emergency alert
(define-private (resolve-emergency-alert (supply-id uint))
  (match (map-get? emergency-alerts { supply-id: supply-id })
    alert-data 
    (begin
      (map-set emergency-alerts
        { supply-id: supply-id }
        (merge alert-data { resolved: true })
      )
      (ok true)
    )
    (ok false)
  )
)

;; Update supply threshold
(define-public (update-threshold (supply-id uint) (new-threshold uint))
  (let
    (
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) ERR-SUPPLY-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (> new-threshold u0) ERR-INVALID-THRESHOLD)
    
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data {
        min-threshold: new-threshold,
        last-updated: burn-block-height
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get supply details
(define-read-only (get-supply-details (supply-id uint))
  (map-get? supplies { supply-id: supply-id })
)

;; Get usage record
(define-read-only (get-usage-record (usage-id uint))
  (map-get? usage-records { usage-id: usage-id })
)

;; Check if supply is low stock
(define-read-only (is-low-stock (supply-id uint))
  (match (map-get? supplies { supply-id: supply-id })
    supply-data 
    (<= (get current-quantity supply-data) (get min-threshold supply-data))
    false
  )
)

;; Get emergency alert status
(define-read-only (get-emergency-alert (supply-id uint))
  (map-get? emergency-alerts { supply-id: supply-id })
)

;; Check if supply is expired
(define-read-only (is-expired (supply-id uint))
  (match (map-get? supplies { supply-id: supply-id })
    supply-data 
    (< (get expiration-date supply-data) burn-block-height)
    false
  )
)

;; Get user authorization status
(define-read-only (get-user-auth (user principal))
  (map-get? authorized-users { user: user })
)

;; Get supply category info
(define-read-only (get-category-info (category (string-ascii 20)))
  (map-get? supply-categories { category: category })
)

;; Get total supplies count
(define-read-only (get-total-supplies)
  (var-get supply-counter)
)

;; Get total usage records
(define-read-only (get-total-usage-records)
  (var-get usage-counter)
)

;; Get restock record
(define-read-only (get-restock-record (restock-id uint))
  (map-get? restock-records { restock-id: restock-id })
)

;; Administrative Controls

;; Pause contract operations
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Resume contract operations
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Deactivate a supply
(define-public (deactivate-supply (supply-id uint))
  (let
    (
      (supply-data (unwrap! (map-get? supplies { supply-id: supply-id }) ERR-SUPPLY-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (map-set supplies
      { supply-id: supply-id }
      (merge supply-data {
        is-active: false,
        last-updated: burn-block-height
      })
    )
    
    (ok true)
  )
)

;; Get contract status
(define-read-only (get-contract-status)
  {
    owner: CONTRACT-OWNER,
    paused: (var-get contract-paused),
    total-supplies: (var-get supply-counter),
    total-usage-records: (var-get usage-counter),
    total-restock-records: (var-get restock-counter)
  }
)

;; title: medistock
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

