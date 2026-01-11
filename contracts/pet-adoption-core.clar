;; Pet Adoption and Care Responsibility Tracker
;; A smart contract for managing pet adoptions, ownership transfers, and vaccination obligations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-pet-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-transfer (err u103))
(define-constant err-vaccination-not-found (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-adoption-failed (err u106))
(define-constant err-obligation-not-found (err u107))
(define-constant err-invalid-date (err u108))
(define-constant err-pet-not-available (err u109))
(define-constant err-insufficient-payment (err u110))

;; Data Variables
(define-data-var pet-id-nonce uint u0)
(define-data-var vaccination-id-nonce uint u0)
(define-data-var adoption-id-nonce uint u0)
(define-data-var obligation-id-nonce uint u0)

;; Data Maps

;; Pet records with comprehensive information
(define-map pets
    { pet-id: uint }
    {
        name: (string-ascii 50),
        species: (string-ascii 30),
        breed: (string-ascii 50),
        birth-date: uint,
        owner: principal,
        registration-date: uint,
        health-status: (string-ascii 20),
        microchip-id: (string-ascii 30),
        is-available: bool,
        adoption-fee: uint,
        is-lost: bool
    }
)

;; Vaccination records for each pet
(define-map vaccinations
    { vaccination-id: uint }
    {
        pet-id: uint,
        vaccine-type: (string-ascii 50),
        administration-date: uint,
        due-date: uint,
        veterinarian: principal,
        batch-number: (string-ascii 30),
        is-completed: bool
    }
)

;; Adoption history tracking
(define-map adoptions
    { adoption-id: uint }
    {
        pet-id: uint,
        previous-owner: principal,
        new-owner: principal,
        adoption-date: uint,
        adoption-fee-paid: uint,
        terms-hash: (string-ascii 64)
    }
)

;; Care obligations for pet owners
(define-map care-obligations
    { obligation-id: uint }
    {
        pet-id: uint,
        obligation-type: (string-ascii 50),
        due-date: uint,
        is-completed: bool,
        completion-date: uint,
        assigned-to: principal,
        notes: (string-ascii 100)
    }
)

;; Pet vaccination tracking by pet
(define-map pet-vaccination-list
    { pet-id: uint }
    { vaccination-ids: (list 50 uint) }
)

;; Pet adoption history by pet
(define-map pet-adoption-history
    { pet-id: uint }
    { adoption-ids: (list 20 uint) }
)

;; Pet care obligations by pet
(define-map pet-obligations-list
    { pet-id: uint }
    { obligation-ids: (list 30 uint) }
)

;; Owner to pets mapping
(define-map owner-pets
    { owner: principal }
    { pet-ids: (list 100 uint) }
)

;; Authorized registrars (shelters, vets)
(define-map authorized-registrars
    { registrar: principal }
    { is-authorized: bool }
)

;; Private Functions

(define-private (is-authorized-registrar (address principal))
    (default-to false (get is-authorized (map-get? authorized-registrars { registrar: address })))
)

(define-private (is-pet-owner (pet-id uint) (caller principal))
    (match (map-get? pets { pet-id: pet-id })
        pet-data (is-eq (get owner pet-data) caller)
        false
    )
)

(define-private (add-vaccination-to-pet (pet-id uint) (vaccination-id uint))
    (let
        (
            (current-list (default-to { vaccination-ids: (list) } 
                (map-get? pet-vaccination-list { pet-id: pet-id })))
        )
        (map-set pet-vaccination-list
            { pet-id: pet-id }
            { vaccination-ids: (unwrap-panic (as-max-len? 
                (append (get vaccination-ids current-list) vaccination-id) u50)) }
        )
    )
)

(define-private (add-adoption-to-history (pet-id uint) (adoption-id uint))
    (let
        (
            (current-history (default-to { adoption-ids: (list) } 
                (map-get? pet-adoption-history { pet-id: pet-id })))
        )
        (map-set pet-adoption-history
            { pet-id: pet-id }
            { adoption-ids: (unwrap-panic (as-max-len? 
                (append (get adoption-ids current-history) adoption-id) u20)) }
        )
    )
)

(define-private (add-obligation-to-pet (pet-id uint) (obligation-id uint))
    (let
        (
            (current-obligations (default-to { obligation-ids: (list) } 
                (map-get? pet-obligations-list { pet-id: pet-id })))
        )
        (map-set pet-obligations-list
            { pet-id: pet-id }
            { obligation-ids: (unwrap-panic (as-max-len? 
                (append (get obligation-ids current-obligations) obligation-id) u30)) }
        )
    )
)

(define-private (add-pet-to-owner (owner principal) (pet-id uint))
    (let
        (
            (current-pets (default-to { pet-ids: (list) } 
                (map-get? owner-pets { owner: owner })))
        )
        (map-set owner-pets
            { owner: owner }
            { pet-ids: (unwrap-panic (as-max-len? 
                (append (get pet-ids current-pets) pet-id) u100)) }
        )
    )
)

;; Public Functions

;; Register a new pet in the system
(define-public (register-pet 
    (name (string-ascii 50))
    (species (string-ascii 30))
    (breed (string-ascii 50))
    (birth-date uint)
    (health-status (string-ascii 20))
    (microchip-id (string-ascii 30))
    (adoption-fee uint)
)
    (let
        (
            (new-pet-id (+ (var-get pet-id-nonce) u1))
            (registration-time stacks-block-height)
        )
        (asserts! (or (is-eq tx-sender contract-owner) 
                     (is-authorized-registrar tx-sender)) err-not-authorized)
        (map-set pets
            { pet-id: new-pet-id }
            {
                name: name,
                species: species,
                breed: breed,
                birth-date: birth-date,
                owner: tx-sender,
                registration-date: registration-time,
                health-status: health-status,
                microchip-id: microchip-id,
                is-available: true,
                adoption-fee: adoption-fee,
                is-lost: false
            }
        )
        (var-set pet-id-nonce new-pet-id)
        (add-pet-to-owner tx-sender new-pet-id)
        (ok new-pet-id)
    )
)

;; Transfer pet ownership
(define-public (transfer-ownership (pet-id uint) (new-owner principal))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
            (current-owner (get owner pet-data))
        )
        (asserts! (is-eq tx-sender current-owner) err-not-authorized)
        (asserts! (not (is-eq current-owner new-owner)) err-invalid-transfer)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { 
                owner: new-owner,
                is-available: false
            })
        )
        (add-pet-to-owner new-owner pet-id)
        (ok true)
    )
)

;; Log a vaccination record
(define-public (log-vaccination
    (pet-id uint)
    (vaccine-type (string-ascii 50))
    (administration-date uint)
    (due-date uint)
    (batch-number (string-ascii 30))
)
    (let
        (
            (new-vaccination-id (+ (var-get vaccination-id-nonce) u1))
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (or (is-pet-owner pet-id tx-sender) 
                     (is-authorized-registrar tx-sender)) err-not-authorized)
        (asserts! (<= administration-date stacks-block-height) err-invalid-date)
        (map-set vaccinations
            { vaccination-id: new-vaccination-id }
            {
                pet-id: pet-id,
                vaccine-type: vaccine-type,
                administration-date: administration-date,
                due-date: due-date,
                veterinarian: tx-sender,
                batch-number: batch-number,
                is-completed: true
            }
        )
        (var-set vaccination-id-nonce new-vaccination-id)
        (add-vaccination-to-pet pet-id new-vaccination-id)
        (ok new-vaccination-id)
    )
)

;; Update vaccination due date
(define-public (update-vaccination-due (vaccination-id uint) (new-due-date uint))
    (let
        (
            (vaccination-data (unwrap! (map-get? vaccinations { vaccination-id: vaccination-id }) 
                err-vaccination-not-found))
            (pet-id (get pet-id vaccination-data))
        )
        (asserts! (or (is-pet-owner pet-id tx-sender) 
                     (is-authorized-registrar tx-sender)) err-not-authorized)
        (map-set vaccinations
            { vaccination-id: vaccination-id }
            (merge vaccination-data { due-date: new-due-date })
        )
        (ok true)
    )
)

;; Record care milestone completion
(define-public (record-care-milestone
    (pet-id uint)
    (obligation-type (string-ascii 50))
    (due-date uint)
    (notes (string-ascii 100))
)
    (let
        (
            (new-obligation-id (+ (var-get obligation-id-nonce) u1))
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
        (map-set care-obligations
            { obligation-id: new-obligation-id }
            {
                pet-id: pet-id,
                obligation-type: obligation-type,
                due-date: due-date,
                is-completed: false,
                completion-date: u0,
                assigned-to: tx-sender,
                notes: notes
            }
        )
        (var-set obligation-id-nonce new-obligation-id)
        (add-obligation-to-pet pet-id new-obligation-id)
        (ok new-obligation-id)
    )
)

;; Complete a care obligation
(define-public (complete-care-obligation (obligation-id uint))
    (let
        (
            (obligation-data (unwrap! (map-get? care-obligations { obligation-id: obligation-id }) 
                err-obligation-not-found))
            (pet-id (get pet-id obligation-data))
        )
        (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
        (map-set care-obligations
            { obligation-id: obligation-id }
            (merge obligation-data { 
                is-completed: true,
                completion-date: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Update pet health status
(define-public (update-pet-status (pet-id uint) (new-status (string-ascii 20)))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (or (is-pet-owner pet-id tx-sender) 
                     (is-authorized-registrar tx-sender)) err-not-authorized)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { health-status: new-status })
        )
        (ok true)
    )
)

;; Set adoption fee for a pet
(define-public (set-adoption-fee (pet-id uint) (fee uint))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { adoption-fee: fee })
        )
        (ok true)
    )
)

;; Complete adoption process
(define-public (complete-adoption (pet-id uint) (terms-hash (string-ascii 64)))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
            (previous-owner (get owner pet-data))
            (fee (get adoption-fee pet-data))
            (new-adoption-id (+ (var-get adoption-id-nonce) u1))
        )
        (asserts! (get is-available pet-data) err-pet-not-available)
        (asserts! (not (is-eq tx-sender previous-owner)) err-invalid-transfer)
        (try! (stx-transfer? fee tx-sender previous-owner))
        (map-set adoptions
            { adoption-id: new-adoption-id }
            {
                pet-id: pet-id,
                previous-owner: previous-owner,
                new-owner: tx-sender,
                adoption-date: stacks-block-height,
                adoption-fee-paid: fee,
                terms-hash: terms-hash
            }
        )
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { 
                owner: tx-sender,
                is-available: false
            })
        )
        (var-set adoption-id-nonce new-adoption-id)
        (add-adoption-to-history pet-id new-adoption-id)
        (add-pet-to-owner tx-sender pet-id)
        (ok new-adoption-id)
    )
)

;; Mark pet as available for adoption
(define-public (set-availability (pet-id uint) (available bool))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { is-available: available })
        )
        (ok true)
    )
)

;; Report pet as lost
(define-public (report-lost-pet (pet-id uint))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { is-lost: true })
        )
        (ok true)
    )
)

;; Report lost pet as found
(define-public (report-found-pet (pet-id uint))
    (let
        (
            (pet-data (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
        )
        (asserts! (or (is-pet-owner pet-id tx-sender) 
                     (is-authorized-registrar tx-sender)) err-not-authorized)
        (map-set pets
            { pet-id: pet-id }
            (merge pet-data { is-lost: false })
        )
        (ok true)
    )
)

;; Authorize a registrar (shelter, vet)
(define-public (authorize-registrar (registrar principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
        (map-set authorized-registrars
            { registrar: registrar }
            { is-authorized: true }
        )
        (ok true)
    )
)

;; Revoke registrar authorization
(define-public (revoke-registrar (registrar principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
        (map-set authorized-registrars
            { registrar: registrar }
            { is-authorized: false }
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get comprehensive pet details
(define-read-only (get-pet-details (pet-id uint))
    (map-get? pets { pet-id: pet-id })
)

;; Get current owner information
(define-read-only (get-owner-info (pet-id uint))
    (match (map-get? pets { pet-id: pet-id })
        pet-data (some (get owner pet-data))
        none
    )
)

;; Get vaccination history for a pet
(define-read-only (get-vaccination-history (pet-id uint))
    (map-get? pet-vaccination-list { pet-id: pet-id })
)

;; Get specific vaccination details
(define-read-only (get-vaccination-details (vaccination-id uint))
    (map-get? vaccinations { vaccination-id: vaccination-id })
)

;; Check if vaccination is current
(define-read-only (check-vaccination-status (vaccination-id uint))
    (match (map-get? vaccinations { vaccination-id: vaccination-id })
        vaccination-data 
            (if (>= stacks-block-height (get due-date vaccination-data))
                (some false)
                (some true)
            )
        none
    )
)

;; Get adoption history for a pet
(define-read-only (get-adoption-history (pet-id uint))
    (map-get? pet-adoption-history { pet-id: pet-id })
)

;; Get specific adoption details
(define-read-only (get-adoption-details (adoption-id uint))
    (map-get? adoptions { adoption-id: adoption-id })
)

;; Get all care obligations for a pet
(define-read-only (get-care-obligations (pet-id uint))
    (map-get? pet-obligations-list { pet-id: pet-id })
)

;; Get specific care obligation details
(define-read-only (get-obligation-details (obligation-id uint))
    (map-get? care-obligations { obligation-id: obligation-id })
)

;; Verify ownership
(define-read-only (verify-ownership (pet-id uint) (potential-owner principal))
    (match (map-get? pets { pet-id: pet-id })
        pet-data (is-eq (get owner pet-data) potential-owner)
        false
    )
)

;; Get all pets owned by an address
(define-read-only (get-owner-pets (owner principal))
    (map-get? owner-pets { owner: owner })
)

;; Check if address is authorized registrar
(define-read-only (is-registrar-authorized (registrar principal))
    (is-authorized-registrar registrar)
)

;; Get current pet ID nonce
(define-read-only (get-pet-count)
    (ok (var-get pet-id-nonce))
)

;; Get current vaccination ID nonce
(define-read-only (get-vaccination-count)
    (ok (var-get vaccination-id-nonce))
)

;; Get current adoption ID nonce
(define-read-only (get-adoption-count)
    (ok (var-get adoption-id-nonce))
)

;; Get current obligation ID nonce
(define-read-only (get-obligation-count)
    (ok (var-get obligation-id-nonce))
)

;; title: pet-adoption-core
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

