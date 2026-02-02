;; ZK Employment Verification Contract
;; Allows privacy-preserving employment verification without revealing sensitive details

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-employer-not-verified (err u105))
(define-constant err-employment-ended (err u106))
(define-constant err-proof-expired (err u107))
(define-constant err-invalid-range (err u108))

;; Salary range constants (annual amounts in microstacks)
(define-constant salary-range-1 u30000000000) ;; 0-30k
(define-constant salary-range-2 u60000000000) ;; 30k-60k
(define-constant salary-range-3 u100000000000) ;; 60k-100k
(define-constant salary-range-4 u150000000000) ;; 100k-150k
(define-constant salary-range-5 u250000000000) ;; 150k-250k
(define-constant salary-range-6 u999999999999) ;; 250k+

;; Position level constants
(define-constant position-entry u1)
(define-constant position-intermediate u2)
(define-constant position-senior u3)
(define-constant position-lead u4)
(define-constant position-executive u5)

;; Verification proof validity period (blocks)
(define-constant proof-validity-period u144) ;; ~24 hours

;; Data Variables
(define-data-var employer-nonce uint u0)
(define-data-var employment-nonce uint u0)
(define-data-var verification-nonce uint u0)
(define-data-var contract-admin principal contract-owner)

;; Data Maps

;; Employer registry
(define-map employers
  { employer-id: uint }
  {
    employer-address: principal,
    company-name-hash: (buff 32),
    registration-block: uint,
    is-verified: bool,
    is-active: bool,
    total-records: uint,
    reputation-score: uint
  }
)

;; Employer address to ID mapping
(define-map employer-address-to-id
  { address: principal }
  { employer-id: uint }
)

;; Employment records
(define-map employment-records
  { record-id: uint }
  {
    employer-id: uint,
    worker-address: principal,
    worker-identity-hash: (buff 32),
    start-date: uint,
    end-date: (optional uint),
    position-level: uint,
    salary-range: uint,
    is-active: bool,
    created-at: uint,
    last-updated: uint
  }
)

;; Worker employment tracking
(define-map worker-employment-ids
  { worker: principal, index: uint }
  { record-id: uint }
)

(define-map worker-employment-count
  { worker: principal }
  { count: uint }
)

;; Verification proofs
(define-map verification-proofs
  { proof-id: uint }
  {
    record-id: uint,
    verifier: principal,
    worker: principal,
    proof-type: (string-ascii 20),
    generated-at: uint,
    expires-at: uint,
    is-valid: bool,
    verification-data-hash: (buff 32)
  }
)

;; Verification requests
(define-map verification-requests
  { request-id: uint }
  {
    requester: principal,
    worker: principal,
    request-type: (string-ascii 20),
    requested-at: uint,
    status: (string-ascii 10)
  }
)

;; Private Functions

;; Calculate salary range bracket
(define-private (calculate-salary-range (salary uint))
  (if (<= salary salary-range-1)
    u1
    (if (<= salary salary-range-2)
      u2
      (if (<= salary salary-range-3)
        u3
        (if (<= salary salary-range-4)
          u4
          (if (<= salary salary-range-5)
            u5
            u6
          )
        )
      )
    )
  )
)

;; Validate position level
(define-private (is-valid-position-level (level uint))
  (and (>= level u1) (<= level u5))
)

;; Check if proof is still valid
(define-private (is-proof-valid (expires-at uint) (current-height uint))
  (< current-height expires-at)
)

;; Public Functions

;; Employer registration
(define-public (register-employer (company-name-hash (buff 32)))
  (let
    (
      (new-employer-id (+ (var-get employer-nonce) u1))
    )
    (asserts! (is-none (map-get? employer-address-to-id { address: tx-sender })) err-already-exists)
    
    (map-set employers
      { employer-id: new-employer-id }
      {
        employer-address: tx-sender,
        company-name-hash: company-name-hash,
        registration-block: stacks-block-height,
        is-verified: false,
        is-active: true,
        total-records: u0,
        reputation-score: u100
      }
    )
    
    (map-set employer-address-to-id
      { address: tx-sender }
      { employer-id: new-employer-id }
    )
    
    (var-set employer-nonce new-employer-id)
    (ok new-employer-id)
  )
)

;; Verify employer (admin only)
(define-public (verify-employer (employer-id uint))
  (let
    (
      (employer (unwrap! (map-get? employers { employer-id: employer-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    
    (map-set employers
      { employer-id: employer-id }
      (merge employer { is-verified: true, reputation-score: u150 })
    )
    (ok true)
  )
)

;; Update employer status
(define-public (update-employer-status (employer-id uint) (is-active bool))
  (let
    (
      (employer (unwrap! (map-get? employers { employer-id: employer-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get employer-address employer)) err-unauthorized)
    
    (map-set employers
      { employer-id: employer-id }
      (merge employer { is-active: is-active })
    )
    (ok true)
  )
)

;; Add employment record
(define-public (add-employment-record 
    (worker-address principal)
    (worker-identity-hash (buff 32))
    (start-date uint)
    (position-level uint)
    (salary uint)
  )
  (let
    (
      (employer-lookup (unwrap! (map-get? employer-address-to-id { address: tx-sender }) err-unauthorized))
      (employer-id (get employer-id employer-lookup))
      (employer (unwrap! (map-get? employers { employer-id: employer-id }) err-not-found))
      (new-record-id (+ (var-get employment-nonce) u1))
      (salary-range (calculate-salary-range salary))
      (current-count (default-to { count: u0 } (map-get? worker-employment-count { worker: worker-address })))
    )
    (asserts! (get is-active employer) err-unauthorized)
    (asserts! (is-valid-position-level position-level) err-invalid-params)
    (asserts! (> start-date u0) err-invalid-params)
    
    (map-set employment-records
      { record-id: new-record-id }
      {
        employer-id: employer-id,
        worker-address: worker-address,
        worker-identity-hash: worker-identity-hash,
        start-date: start-date,
        end-date: none,
        position-level: position-level,
        salary-range: salary-range,
        is-active: true,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update worker employment tracking
    (map-set worker-employment-ids
      { worker: worker-address, index: (get count current-count) }
      { record-id: new-record-id }
    )
    
    (map-set worker-employment-count
      { worker: worker-address }
      { count: (+ (get count current-count) u1) }
    )
    
    ;; Update employer stats
    (map-set employers
      { employer-id: employer-id }
      (merge employer { 
        total-records: (+ (get total-records employer) u1),
        reputation-score: (+ (get reputation-score employer) u5)
      })
    )
    
    (var-set employment-nonce new-record-id)
    (ok new-record-id)
  )
)

;; End employment
(define-public (end-employment (record-id uint) (end-date uint))
  (let
    (
      (record (unwrap! (map-get? employment-records { record-id: record-id }) err-not-found))
      (employer-lookup (unwrap! (map-get? employer-address-to-id { address: tx-sender }) err-unauthorized))
      (employer-id (get employer-id employer-lookup))
    )
    (asserts! (is-eq employer-id (get employer-id record)) err-unauthorized)
    (asserts! (get is-active record) err-employment-ended)
    (asserts! (>= end-date (get start-date record)) err-invalid-params)
    
    (map-set employment-records
      { record-id: record-id }
      (merge record { 
        end-date: (some end-date),
        is-active: false,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Generate verification proof
(define-public (generate-verification-proof 
    (record-id uint)
    (verifier principal)
    (proof-type (string-ascii 20))
    (verification-data-hash (buff 32))
  )
  (let
    (
      (record (unwrap! (map-get? employment-records { record-id: record-id }) err-not-found))
      (new-proof-id (+ (var-get verification-nonce) u1))
      (expires-at (+ stacks-block-height proof-validity-period))
    )
    (asserts! (is-eq tx-sender (get worker-address record)) err-unauthorized)
    
    (map-set verification-proofs
      { proof-id: new-proof-id }
      {
        record-id: record-id,
        verifier: verifier,
        worker: tx-sender,
        proof-type: proof-type,
        generated-at: stacks-block-height,
        expires-at: expires-at,
        is-valid: true,
        verification-data-hash: verification-data-hash
      }
    )
    
    (var-set verification-nonce new-proof-id)
    (ok new-proof-id)
  )
)

;; Verify employment claim
(define-public (verify-employment-claim (proof-id uint) (data-hash (buff 32)))
  (let
    (
      (proof (unwrap! (map-get? verification-proofs { proof-id: proof-id }) err-not-found))
      (record (unwrap! (map-get? employment-records { record-id: (get record-id proof) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get verifier proof)) err-unauthorized)
    (asserts! (is-proof-valid (get expires-at proof) stacks-block-height) err-proof-expired)
    (asserts! (is-eq data-hash (get verification-data-hash proof)) err-invalid-params)
    
    (ok {
      is-verified: true,
      employer-verified: (get is-verified (unwrap! (map-get? employers { employer-id: (get employer-id record) }) err-not-found)),
      position-level: (get position-level record),
      salary-range: (get salary-range record)
    })
  )
)

;; Check salary range
(define-public (verify-salary-range (record-id uint) (min-range uint))
  (let
    (
      (record (unwrap! (map-get? employment-records { record-id: record-id }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get worker-address record))
      (is-some (map-get? employer-address-to-id { address: tx-sender }))
    ) err-unauthorized)
    
    (ok (>= (get salary-range record) min-range))
  )
)

;; Verify tenure
(define-public (verify-tenure (record-id uint) (min-months uint))
  (let
    (
      (record (unwrap! (map-get? employment-records { record-id: record-id }) err-not-found))
      (end-block (default-to stacks-block-height (get end-date record)))
      (tenure-blocks (- end-block (get start-date record)))
    )
    (asserts! (or 
      (is-eq tx-sender (get worker-address record))
      (is-some (map-get? employer-address-to-id { address: tx-sender }))
    ) err-unauthorized)
    
    ;; Approximate: 4320 blocks per month (assuming 10 min blocks)
    (ok (>= tenure-blocks (* min-months u4320)))
  )
)

;; Verify position level
(define-public (verify-position-level (record-id uint) (min-level uint))
  (let
    (
      (record (unwrap! (map-get? employment-records { record-id: record-id }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get worker-address record))
      (is-some (map-get? employer-address-to-id { address: tx-sender }))
    ) err-unauthorized)
    
    (ok (>= (get position-level record) min-level))
  )
)

;; Read-only functions

;; Get employer info
(define-read-only (get-employer-info (employer-id uint))
  (map-get? employers { employer-id: employer-id })
)

;; Get employer by address
(define-read-only (get-employer-by-address (address principal))
  (match (map-get? employer-address-to-id { address: address })
    employer-lookup (map-get? employers { employer-id: (get employer-id employer-lookup) })
    none
  )
)

;; Get employment record
(define-read-only (get-employment-record (record-id uint))
  (map-get? employment-records { record-id: record-id })
)

;; Get verification proof
(define-read-only (get-verification-proof (proof-id uint))
  (map-get? verification-proofs { proof-id: proof-id })
)

;; Get worker employment count
(define-read-only (get-worker-employment-count (worker principal))
  (default-to { count: u0 } (map-get? worker-employment-count { worker: worker }))
)

;; Get worker employment record by index
(define-read-only (get-worker-employment-by-index (worker principal) (index uint))
  (match (map-get? worker-employment-ids { worker: worker, index: index })
    id-data (map-get? employment-records { record-id: (get record-id id-data) })
    none
  )
)

;; Check active employment - simplified without recursion
(define-read-only (check-active-employment (worker principal) (employer-id uint) (record-index uint))
  (match (get-worker-employment-by-index worker record-index)
    record
      (ok (and 
        (is-eq (get employer-id record) employer-id)
        (get is-active record)
      ))
    (ok false)
  )
)

;; Get contract stats
(define-read-only (get-contract-stats)
  (ok {
    total-employers: (var-get employer-nonce),
    total-employment-records: (var-get employment-nonce),
    total-verification-proofs: (var-get verification-nonce),
    contract-admin: (var-get contract-admin)
  })
)

;; Update contract admin
(define-public (update-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; title: employment-verifier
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

