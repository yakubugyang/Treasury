;; Treasury Management Protocol Contract
;; A decentralized treasury with algorithmic fund deployment on Stacks blockchain

;; Constants
(define-constant TREASURY-CONTROLLER tx-sender)
(define-constant ERR-CONTROLLER-ONLY (err u500))
(define-constant ERR-TREASURY-DEPLETED (err u501))
(define-constant ERR-DEPLOYMENT-FAILED (err u502))
(define-constant ERR-INVALID-ALLOCATION (err u503))
(define-constant ERR-STRATEGY-ERROR (err u504))
(define-constant ERR-TREASURY-FROZEN (err u505))
(define-constant ERR-INSUFFICIENT-BONDS (err u506))
(define-constant ERR-TREASURY-OFFLINE (err u507))
(define-constant ERR-BOND-CALCULATION-ERROR (err u508))
(define-constant ERR-INSUFFICIENT-YIELD (err u509))
(define-constant ERR-ALLOCATION-BLOCKED (err u510))

;; Management fee (0.05% = 5 basis points)
(define-constant MANAGEMENT-FEE u5)
(define-constant MANAGEMENT-BASE u10000)

;; Data Variables
(define-data-var treasury-assets uint u0)
(define-data-var yield-generated uint u0)
(define-data-var treasury-online bool true)
(define-data-var allocation-active bool false)

;; Maps
(define-map asset-holders principal uint)
(define-map holder-bonds principal uint)

;; Events
(define-data-var last-allocation-id uint u0)

;; Read-only functions
(define-read-only (get-holder-assets (holder principal))
  (default-to u0 (map-get? asset-holders holder))
)

(define-read-only (get-holder-bonds (holder principal))
  (default-to u0 (map-get? holder-bonds holder))
)

(define-read-only (get-treasury-assets)
  (var-get treasury-assets)
)

(define-read-only (get-yield-generated)
  (var-get yield-generated)
)

(define-read-only (calculate-management-fee (amount uint))
  (/ (* amount MANAGEMENT-FEE) MANAGEMENT-BASE)
)

(define-read-only (get-treasury-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-treasury-online)
  (var-get treasury-online)
)

;; Private functions
(define-private (mint-treasury-bonds (holder principal) (amount uint))
  (let ((current-bonds (get-holder-bonds holder))
        (total-supply (var-get treasury-assets))
        (available-balance (get-treasury-balance)))
    (if (is-eq available-balance u0)
        ERR-TREASURY-DEPLETED
        (let ((new-bonds (if (is-eq total-supply u0)
                            amount
                            (/ (* amount total-supply) available-balance))))
          (map-set holder-bonds holder (+ current-bonds new-bonds))
          (ok new-bonds))))
)

(define-private (burn-treasury-bonds (holder principal) (bonds uint))
  (let ((current-bonds (get-holder-bonds holder)))
    (if (>= current-bonds bonds)
        (begin
          (map-set holder-bonds holder (- current-bonds bonds))
          (ok true))
        ERR-INSUFFICIENT-BONDS))
)

;; Public functions

;; Deposit assets into treasury
(define-public (deposit-treasury-assets (amount uint))
  (let ((current-assets (get-holder-assets tx-sender)))
    (if (not (var-get treasury-online))
        ERR-TREASURY-OFFLINE
        (begin
          (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
          (map-set asset-holders tx-sender (+ current-assets amount))
          (var-set treasury-assets (+ (var-get treasury-assets) amount))
          (try! (mint-treasury-bonds tx-sender amount))
          (ok true))))
)

;; Redeem treasury bonds
(define-public (redeem-treasury-bonds (bonds uint))
  (let ((holder-bond-amount (get-holder-bonds tx-sender))
        (total-bonds (var-get treasury-assets))
        (redemption-amount (if (is-eq total-bonds u0)
                             u0
                             (/ (* bonds (get-treasury-balance)) total-bonds))))
    (if (> bonds holder-bond-amount)
        ERR-INSUFFICIENT-BONDS
        (begin
          (try! (burn-treasury-bonds tx-sender bonds))
          (try! (as-contract (stx-transfer? redemption-amount tx-sender tx-sender)))
          (let ((current-assets (get-holder-assets tx-sender)))
            (map-set asset-holders tx-sender (if (>= current-assets redemption-amount)
                                                      (- current-assets redemption-amount)
                                                      u0)))
          (var-set treasury-assets (if (>= (var-get treasury-assets) redemption-amount)
                                     (- (var-get treasury-assets) redemption-amount)
                                     u0))
          (ok redemption-amount))))
)

;; Execute algorithmic allocation
(define-public (execute-algorithmic-allocation (amount uint) (recipient principal) (algorithm-contract principal))
  (let ((fee (calculate-management-fee amount))
        (available-balance (get-treasury-balance)))
    (if (or (not (var-get treasury-online)) 
            (var-get allocation-active)
            (is-eq amount u0)
            (> amount available-balance))
        (if (not (var-get treasury-online)) 
            ERR-TREASURY-OFFLINE
            (if (var-get allocation-active)
                ERR-TREASURY-FROZEN
                (if (is-eq amount u0)
                    ERR-INVALID-ALLOCATION
                    ERR-TREASURY-DEPLETED)))
        (begin
          ;; Set allocation guard
          (var-set allocation-active true)
          
          ;; Transfer allocation amount to recipient
          (try! (as-contract (stx-transfer? amount tx-sender recipient)))
          
          ;; Check if allocation + fee is returned
          (let ((balance-after (get-treasury-balance))
                (expected-balance (+ available-balance fee)))
            (if (< balance-after expected-balance)
                (begin
                  ;; Reset allocation guard on failure
                  (var-set allocation-active false)
                  ERR-DEPLOYMENT-FAILED)
                (begin
                  ;; Update yield generated
                  (var-set yield-generated (+ (var-get yield-generated) fee))
                  ;; Reset allocation guard
                  (var-set allocation-active false)
                  ;; Increment allocation ID
                  (var-set last-allocation-id (+ (var-get last-allocation-id) u1))
                  (ok true)))))))
)

;; Return allocation proceeds
(define-public (return-allocation-proceeds (amount uint))
  (let ((fee (calculate-management-fee amount))
        (total-return (+ amount fee)))
    (stx-transfer? total-return tx-sender (as-contract tx-sender)))
)

;; Administrative functions

;; Toggle treasury operations (controller only)
(define-public (set-treasury-operations (online bool))
  (if (is-eq tx-sender TREASURY-CONTROLLER)
      (begin
        (var-set treasury-online online)
        (ok true))
      ERR-CONTROLLER-ONLY)
)

;; Withdraw yield (controller only)
(define-public (withdraw-yield (amount uint))
  (if (is-eq tx-sender TREASURY-CONTROLLER)
      (let ((available-yield (var-get yield-generated)))
        (if (> amount available-yield)
            ERR-INSUFFICIENT-YIELD
            (begin
              (try! (as-contract (stx-transfer? amount tx-sender TREASURY-CONTROLLER)))
              (var-set yield-generated (- available-yield amount))
              (ok true))))
      ERR-CONTROLLER-ONLY)
)

;; Emergency treasury evacuation (controller only)
(define-public (emergency-treasury-evacuation (amount uint))
  (if (is-eq tx-sender TREASURY-CONTROLLER)
      (as-contract (stx-transfer? amount tx-sender TREASURY-CONTROLLER))
      ERR-CONTROLLER-ONLY)
)