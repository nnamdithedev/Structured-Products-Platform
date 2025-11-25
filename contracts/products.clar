;; Structured Products Platform
;; Tokenized investment vehicles with customizable risk profiles

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-active (err u201))
(define-constant err-already-active (err u202))
(define-constant err-invalid-product (err u203))
(define-constant err-insufficient-capital (err u204))
(define-constant err-not-investor (err u205))
(define-constant err-invalid-claim (err u206))
(define-constant err-empty-name (err u207))
(define-constant err-invalid-amount (err u208))
(define-constant err-threshold-error (err u209))
(define-constant err-invalid-id (err u210))
(define-constant err-payout-error (err u211))
(define-constant err-unauthorized (err u212))
(define-constant err-manager-conflict (err u213))
(define-constant err-maturity-passed (err u214))

(define-data-var platform-active bool false)
(define-data-var product-counter uint u0)
(define-data-var claim-counter uint u0)

(define-map investment-products
  { product-id: uint }
  {
    product-name: (string-ascii 50),
    total-capital: uint,
    min-investment: uint,
    max-payout: uint,
    investor-list: (list 200 principal),
    fund-manager: principal,
    maturity-duration: uint,
    creation-block: uint
  }
)

(define-map payout-claims
  { claim-id: uint }
  {
    product-id: uint,
    claimant: principal,
    claim-amount: uint,
    status: (string-ascii 20),
    claim-block: uint
  }
)

(define-map transaction-log
  { log-id: uint }
  {
    action-type: (string-ascii 20),
    product-id: (optional uint),
    claim-id: (optional uint),
    actor: (optional principal),
    amount: (optional uint)
  }
)

(define-data-var log-counter uint u0)

(define-private (log-transaction (action-type (string-ascii 20)) (product-id (optional uint)) (claim-id (optional uint)) (actor (optional principal)) (amount (optional uint)))
  (let ((log-id (+ (var-get log-counter) u1)))
    (var-set log-counter log-id)
    (map-set transaction-log { log-id: log-id } { action-type: action-type, product-id: product-id, claim-id: claim-id, actor: actor, amount: amount })
    log-id
  )
)

(define-public (activate-platform)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get platform-active)) err-already-active)
    (var-set platform-active true)
    (log-transaction "activation" none none none none)
    (ok true)
  )
)

(define-public (create-product (product-name (string-ascii 50)) (min-investment uint) (max-payout uint) (fund-manager principal) (maturity-duration uint))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> (len product-name) u0) err-empty-name)
    (asserts! (> min-investment u0) err-invalid-amount)
    (asserts! (> max-payout min-investment) err-threshold-error)
    (asserts! (not (is-eq fund-manager tx-sender)) err-manager-conflict)
    (asserts! (> maturity-duration u0) err-maturity-passed)
    (let ((product-id (+ (var-get product-counter) u1)) (creation-block block-height))
      (map-set investment-products { product-id: product-id } 
        { product-name: product-name, total-capital: u0, min-investment: min-investment, 
          max-payout: max-payout, investor-list: (list), fund-manager: fund-manager, 
          maturity-duration: maturity-duration, creation-block: creation-block })
      (var-set product-counter product-id)
      (log-transaction "create-product" (some product-id) none (some fund-manager) none)
      (ok product-id)
    )
  )
)

(define-public (invest-capital (product-id uint))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> product-id u0) err-invalid-id)
    (asserts! (<= product-id (var-get product-counter)) err-invalid-product)
    (let ((product (unwrap! (map-get? investment-products { product-id: product-id }) err-invalid-product)))
      (asserts! (is-eq (stx-transfer? (get min-investment product) tx-sender (as-contract tx-sender)) (ok true)) err-insufficient-capital)
      (log-transaction "invest" (some product-id) none (some tx-sender) none)
      (ok true)
    )
  )
)

(define-public (enroll-investor (product-id uint) (investor principal))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> product-id u0) err-invalid-id)
    (asserts! (<= product-id (var-get product-counter)) err-invalid-product)
    (let ((product (unwrap! (map-get? investment-products { product-id: product-id }) err-invalid-product)))
      (asserts! (is-eq tx-sender (get fund-manager product)) err-unauthorized)
      (asserts! (not (is-eq investor tx-sender)) err-manager-conflict)
      (map-set investment-products { product-id: product-id } 
        (merge product { total-capital: (+ (get total-capital product) (get min-investment product)), 
                        investor-list: (unwrap! (as-max-len? (append (get investor-list product) investor) u200) err-invalid-product) }))
      (log-transaction "enroll" (some product-id) none (some investor) none)
      (ok true)
    )
  )
)

(define-public (submit-claim (product-id uint) (claim-amount uint))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> product-id u0) err-invalid-id)
    (asserts! (<= product-id (var-get product-counter)) err-invalid-product)
    (asserts! (> claim-amount u0) err-payout-error)
    (let ((product (unwrap! (map-get? investment-products { product-id: product-id }) err-invalid-product)) 
          (claim-id (+ (var-get claim-counter) u1)))
      (asserts! (is-some (index-of (get investor-list product) tx-sender)) err-not-investor)
      (asserts! (<= claim-amount (get max-payout product)) err-insufficient-capital)
      (asserts! (<= block-height (+ (get creation-block product) (get maturity-duration product))) err-maturity-passed)
      (map-set payout-claims { claim-id: claim-id } 
        { product-id: product-id, claimant: tx-sender, claim-amount: claim-amount, 
          status: "pending", claim-block: block-height })
      (var-set claim-counter claim-id)
      (log-transaction "claim" (some product-id) (some claim-id) (some tx-sender) (some claim-amount))
      (ok claim-id)
    )
  )
)

(define-public (process-claim (claim-id uint) (approve bool))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> claim-id u0) err-invalid-id)
    (asserts! (<= claim-id (var-get claim-counter)) err-invalid-claim)
    (let ((claim (unwrap! (map-get? payout-claims { claim-id: claim-id }) err-invalid-claim)) 
          (product (unwrap! (map-get? investment-products { product-id: (get product-id claim) }) err-invalid-product)))
      (asserts! (is-eq tx-sender (get fund-manager product)) err-unauthorized)
      (asserts! (<= block-height (+ (get claim-block claim) (get maturity-duration product))) err-maturity-passed)
      (if approve
        (begin
          (asserts! (>= (get total-capital product) (get claim-amount claim)) err-insufficient-capital)
          (map-set investment-products { product-id: (get product-id claim) } 
            (merge product { total-capital: (- (get total-capital product) (get claim-amount claim)) }))
          (unwrap! (as-contract (stx-transfer? (get claim-amount claim) tx-sender (get claimant claim))) err-insufficient-capital)
          (map-set payout-claims { claim-id: claim-id } (merge claim { status: "approved" }))
          (log-transaction "approve" (some (get product-id claim)) (some claim-id) (some (get claimant claim)) (some (get claim-amount claim)))
        )
        (begin
          (map-set payout-claims { claim-id: claim-id } (merge claim { status: "rejected" }))
          (log-transaction "reject" (some (get product-id claim)) (some claim-id) (some (get claimant claim)) none)
        )
      )
      (ok true)
    )
  )
)

(define-public (transfer-management (product-id uint) (new-manager principal))
  (begin
    (asserts! (var-get platform-active) err-not-active)
    (asserts! (> product-id u0) err-invalid-id)
    (asserts! (<= product-id (var-get product-counter)) err-invalid-product)
    (asserts! (not (is-eq new-manager tx-sender)) err-manager-conflict)
    (let ((product (unwrap! (map-get? investment-products { product-id: product-id }) err-invalid-product)))
      (asserts! (is-eq tx-sender (get fund-manager product)) err-unauthorized)
      (map-set investment-products { product-id: product-id } (merge product { fund-manager: new-manager }))
      (log-transaction "transfer-mgmt" (some product-id) none (some new-manager) none)
      (ok true)
    )
  )
)

(define-read-only (get-product (product-id uint))
  (ok (unwrap! (map-get? investment-products { product-id: product-id }) err-invalid-product))
)

(define-read-only (get-claim (claim-id uint))
  (ok (unwrap! (map-get? payout-claims { claim-id: claim-id }) err-invalid-claim))
)

(define-read-only (get-log (log-id uint))
  (ok (unwrap! (map-get? transaction-log { log-id: log-id }) err-invalid-id))
)

(define-read-only (total-logs)
  (ok (var-get log-counter))
)