;; Decentralized AI Training Data Marketplace
;; A comprehensive marketplace for buying and selling AI training datasets

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-already-purchased (err u106))
(define-constant err-not-purchased (err u107))
(define-constant err-invalid-rating (err u108))
(define-constant err-dispute-exists (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-self-purchase (err u111))
(define-constant err-already-rated (err u112))
(define-constant err-invalid-percentage (err u113))
(define-constant err-invalid-input (err u114))
(define-constant err-empty-string (err u115))

;; Platform fee percentage (5% = 500 basis points)
(define-data-var platform-fee-bps uint u500)

;; Data Variables
(define-data-var dataset-nonce uint u0)
(define-data-var dispute-nonce uint u0)
(define-data-var platform-earnings uint u0)

;; Dataset Structure
(define-map datasets
    uint
    {
        seller: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        data-hash: (string-ascii 64),
        price: uint,
        sample-url: (string-ascii 200),
        total-records: uint,
        format: (string-ascii 20),
        created-at: uint,
        is-active: bool,
        total-sales: uint,
        total-revenue: uint
    }
)

;; Purchase Records
(define-map purchases
    { dataset-id: uint, buyer: principal }
    {
        purchase-date: uint,
        price-paid: uint,
        access-granted: bool,
        is-rated: bool
    }
)

;; Ratings and Reviews
(define-map ratings
    { dataset-id: uint, buyer: principal }
    {
        rating: uint,
        review: (string-ascii 500),
        timestamp: uint
    }
)

;; Dataset Aggregate Ratings
(define-map dataset-ratings
    uint
    {
        total-rating: uint,
        rating-count: uint,
        average-rating: uint
    }
)

;; Seller Reputation
(define-map seller-reputation
    principal
    {
        total-sales: uint,
        total-revenue: uint,
        total-ratings: uint,
        average-rating: uint,
        dispute-count: uint,
        active-datasets: uint
    }
)

;; Disputes
(define-map disputes
    uint
    {
        dataset-id: uint,
        buyer: principal,
        seller: principal,
        reason: (string-ascii 500),
        status: (string-ascii 20),
        created-at: uint,
        resolved-at: (optional uint),
        resolution: (optional (string-ascii 500))
    }
)

;; Access Control List
(define-map dataset-access
    { dataset-id: uint, user: principal }
    bool
)

;; Helper functions for validation

(define-private (is-valid-string (str (string-ascii 500)))
    (> (len str) u0)
)

(define-private (is-valid-short-string (str (string-ascii 100)))
    (> (len str) u0)
)

(define-private (is-valid-category (str (string-ascii 50)))
    (> (len str) u0)
)

(define-private (is-valid-hash (str (string-ascii 64)))
    (> (len str) u0)
)

(define-private (is-valid-url (str (string-ascii 200)))
    (> (len str) u0)
)

(define-private (is-valid-format (str (string-ascii 20)))
    (> (len str) u0)
)

;; Read-only functions

(define-read-only (get-dataset (dataset-id uint))
    (map-get? datasets dataset-id)
)

(define-read-only (get-purchase (dataset-id uint) (buyer principal))
    (map-get? purchases { dataset-id: dataset-id, buyer: buyer })
)

(define-read-only (get-dataset-rating (dataset-id uint))
    (map-get? dataset-ratings dataset-id)
)

(define-read-only (get-seller-reputation (seller principal))
    (default-to
        {
            total-sales: u0,
            total-revenue: u0,
            total-ratings: u0,
            average-rating: u0,
            dispute-count: u0,
            active-datasets: u0
        }
        (map-get? seller-reputation seller)
    )
)

(define-read-only (has-access (dataset-id uint) (user principal))
    (default-to false (map-get? dataset-access { dataset-id: dataset-id, user: user }))
)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-bps)
)

(define-read-only (get-platform-earnings)
    (var-get platform-earnings)
)

(define-read-only (calculate-fee (price uint))
    (/ (* price (var-get platform-fee-bps)) u10000)
)

(define-read-only (get-user-rating (dataset-id uint) (buyer principal))
    (map-get? ratings { dataset-id: dataset-id, buyer: buyer })
)

(define-read-only (get-dataset-nonce)
    (var-get dataset-nonce)
)

(define-read-only (get-dispute-nonce)
    (var-get dispute-nonce)
)

;; Public functions

;; List a new dataset
(define-public (list-dataset 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (data-hash (string-ascii 64))
    (price uint)
    (sample-url (string-ascii 200))
    (total-records uint)
    (format (string-ascii 20))
)
    (let
        (
            (dataset-id (+ (var-get dataset-nonce) u1))
            (validated-title (unwrap! (if (is-valid-short-string title) (some title) none) err-empty-string))
            (validated-description (unwrap! (if (is-valid-string description) (some description) none) err-empty-string))
            (validated-category (unwrap! (if (is-valid-category category) (some category) none) err-empty-string))
            (validated-hash (unwrap! (if (is-valid-hash data-hash) (some data-hash) none) err-empty-string))
            (validated-url (unwrap! (if (is-valid-url sample-url) (some sample-url) none) err-empty-string))
            (validated-format (unwrap! (if (is-valid-format format) (some format) none) err-empty-string))
        )
        ;; Validate inputs
        (asserts! (> price u0) err-invalid-price)
        (asserts! (> total-records u0) err-invalid-input)
        
        ;; Create dataset with validated inputs
        (map-set datasets dataset-id
            {
                seller: tx-sender,
                title: validated-title,
                description: validated-description,
                category: validated-category,
                data-hash: validated-hash,
                price: price,
                sample-url: validated-url,
                total-records: total-records,
                format: validated-format,
                created-at: block-height,
                is-active: true,
                total-sales: u0,
                total-revenue: u0
            }
        )
        
        ;; Update seller reputation
        (let
            (
                (current-rep (get-seller-reputation tx-sender))
            )
            (map-set seller-reputation tx-sender
                (merge current-rep { active-datasets: (+ (get active-datasets current-rep) u1) })
            )
        )
        
        ;; Grant seller access to their own dataset
        (map-set dataset-access { dataset-id: dataset-id, user: tx-sender } true)
        
        (var-set dataset-nonce dataset-id)
        (ok dataset-id)
    )
)

;; Purchase a dataset
(define-public (purchase-dataset (dataset-id uint))
    (let
        (
            (dataset (unwrap! (map-get? datasets dataset-id) err-not-found))
            (price (get price dataset))
            (seller (get seller dataset))
            (platform-fee (calculate-fee price))
            (seller-amount (- price platform-fee))
            (validated-dataset-id (begin (asserts! (> dataset-id u0) err-invalid-input) dataset-id))
        )
        ;; Validations
        (asserts! (get is-active dataset) err-invalid-status)
        (asserts! (not (is-eq tx-sender seller)) err-self-purchase)
        (asserts! (is-none (map-get? purchases { dataset-id: validated-dataset-id, buyer: tx-sender })) 
            err-already-purchased)
        
        ;; Transfer funds
        (try! (stx-transfer? seller-amount tx-sender seller))
        (try! (stx-transfer? platform-fee tx-sender contract-owner))
        
        ;; Update platform earnings
        (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
        
        ;; Record purchase
        (map-set purchases { dataset-id: validated-dataset-id, buyer: tx-sender }
            {
                purchase-date: block-height,
                price-paid: price,
                access-granted: true,
                is-rated: false
            }
        )
        
        ;; Grant access
        (map-set dataset-access { dataset-id: validated-dataset-id, user: tx-sender } true)
        
        ;; Update dataset stats
        (map-set datasets validated-dataset-id
            (merge dataset {
                total-sales: (+ (get total-sales dataset) u1),
                total-revenue: (+ (get total-revenue dataset) price)
            })
        )
        
        ;; Update seller reputation
        (let
            (
                (seller-rep (get-seller-reputation seller))
            )
            (map-set seller-reputation seller
                (merge seller-rep {
                    total-sales: (+ (get total-sales seller-rep) u1),
                    total-revenue: (+ (get total-revenue seller-rep) price)
                })
            )
        )
        
        (ok true)
    )
)

;; Rate a purchased dataset
(define-public (rate-dataset 
    (dataset-id uint) 
    (rating uint) 
    (review (string-ascii 500))
)
    (let
        (
            (validated-dataset-id (begin (asserts! (> dataset-id u0) err-invalid-input) dataset-id))
            (validated-rating (begin (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating) rating))
            (validated-review (unwrap! (if (is-valid-string review) (some review) none) err-empty-string))
            (purchase (unwrap! (map-get? purchases { dataset-id: validated-dataset-id, buyer: tx-sender }) 
                err-not-purchased))
            (dataset (unwrap! (map-get? datasets validated-dataset-id) err-not-found))
            (seller (get seller dataset))
        )
        ;; Validations
        (asserts! (not (get is-rated purchase)) err-already-rated)
        
        ;; Record rating
        (map-set ratings { dataset-id: validated-dataset-id, buyer: tx-sender }
            {
                rating: validated-rating,
                review: validated-review,
                timestamp: block-height
            }
        )
        
        ;; Update purchase record
        (map-set purchases { dataset-id: validated-dataset-id, buyer: tx-sender }
            (merge purchase { is-rated: true })
        )
        
        ;; Update dataset aggregate rating
        (let
            (
                (current-ratings (default-to 
                    { total-rating: u0, rating-count: u0, average-rating: u0 }
                    (map-get? dataset-ratings validated-dataset-id)
                ))
                (new-total (+ (get total-rating current-ratings) validated-rating))
                (new-count (+ (get rating-count current-ratings) u1))
                (new-average (/ (* new-total u100) new-count))
            )
            (map-set dataset-ratings validated-dataset-id
                {
                    total-rating: new-total,
                    rating-count: new-count,
                    average-rating: new-average
                }
            )
            
            ;; Update seller reputation
            (let
                (
                    (seller-rep (get-seller-reputation seller))
                    (seller-total-ratings (+ (get total-ratings seller-rep) u1))
                    (seller-new-total (+ (* (get average-rating seller-rep) (get total-ratings seller-rep)) validated-rating))
                )
                (map-set seller-reputation seller
                    (merge seller-rep {
                        total-ratings: seller-total-ratings,
                        average-rating: (if (> seller-total-ratings u0)
                            (/ seller-new-total seller-total-ratings)
                            u0
                        )
                    })
                )
            )
        )
        
        (ok true)
    )
)

;; Create a dispute
(define-public (create-dispute 
    (dataset-id uint) 
    (reason (string-ascii 500))
)
    (let
        (
            (validated-dataset-id (begin (asserts! (> dataset-id u0) err-invalid-input) dataset-id))
            (validated-reason (unwrap! (if (is-valid-string reason) (some reason) none) err-empty-string))
            (dataset (unwrap! (map-get? datasets validated-dataset-id) err-not-found))
            (purchase (unwrap! (map-get? purchases { dataset-id: validated-dataset-id, buyer: tx-sender }) 
                err-not-purchased))
            (dispute-id (+ (var-get dispute-nonce) u1))
            (dataset-seller (get seller dataset))
        )
        ;; Create dispute
        (map-set disputes dispute-id
            {
                dataset-id: validated-dataset-id,
                buyer: tx-sender,
                seller: dataset-seller,
                reason: validated-reason,
                status: "pending",
                created-at: block-height,
                resolved-at: none,
                resolution: none
            }
        )
        
        (var-set dispute-nonce dispute-id)
        (ok dispute-id)
    )
)

;; Resolve dispute (owner only)
(define-public (resolve-dispute 
    (dispute-id uint) 
    (resolution (string-ascii 500))
    (refund-buyer bool)
)
    (let
        (
            (validated-resolution (unwrap! (if (is-valid-string resolution) (some resolution) none) err-empty-string))
            (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status dispute) "pending") err-invalid-status)
        
        ;; Update dispute
        (map-set disputes dispute-id
            (merge dispute {
                status: "resolved",
                resolved-at: (some block-height),
                resolution: (some validated-resolution)
            })
        )
        
        ;; Update seller dispute count
        (let
            (
                (seller-rep (get-seller-reputation (get seller dispute)))
            )
            (map-set seller-reputation (get seller dispute)
                (merge seller-rep {
                    dispute-count: (+ (get dispute-count seller-rep) u1)
                })
            )
        )
        
        ;; Handle refund if needed
        (if refund-buyer
            (let
                (
                    (purchase (unwrap! (map-get? purchases 
                        { dataset-id: (get dataset-id dispute), buyer: (get buyer dispute) }) 
                        err-not-found))
                )
                ;; In a production environment, implement escrow system
                ;; This is a simplified version
                (ok true)
            )
            (ok true)
        )
    )
)

;; Update dataset status
(define-public (update-dataset-status (dataset-id uint) (is-active bool))
    (let
        (
            (validated-dataset-id (begin (asserts! (> dataset-id u0) err-invalid-input) dataset-id))
            (dataset (unwrap! (map-get? datasets validated-dataset-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get seller dataset)) err-unauthorized)
        
        (map-set datasets validated-dataset-id
            (merge dataset { is-active: is-active })
        )
        
        ;; Update seller's active dataset count
        (let
            (
                (seller-rep (get-seller-reputation tx-sender))
            )
            (map-set seller-reputation tx-sender
                (merge seller-rep {
                    active-datasets: (if is-active
                        (+ (get active-datasets seller-rep) u1)
                        (if (> (get active-datasets seller-rep) u0)
                            (- (get active-datasets seller-rep) u1)
                            u0
                        )
                    )
                })
            )
        )
        
        (ok true)
    )
)

;; Update dataset price
(define-public (update-dataset-price (dataset-id uint) (new-price uint))
    (let
        (
            (validated-dataset-id (begin (asserts! (> dataset-id u0) err-invalid-input) dataset-id))
            (validated-price (begin (asserts! (> new-price u0) err-invalid-price) new-price))
            (dataset (unwrap! (map-get? datasets validated-dataset-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get seller dataset)) err-unauthorized)
        
        (map-set datasets validated-dataset-id
            (merge dataset { price: validated-price })
        )
        
        (ok true)
    )
)

;; Admin: Update platform fee
(define-public (update-platform-fee (new-fee-bps uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-bps u1000) err-invalid-percentage)
        (var-set platform-fee-bps new-fee-bps)
        (ok true)
    )
)

;; Admin: Withdraw platform earnings
(define-public (withdraw-earnings (amount uint))
    (let
        (
            (current-earnings (var-get platform-earnings))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount current-earnings) err-insufficient-funds)
        (asserts! (> amount u0) err-invalid-input)
        
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set platform-earnings (- current-earnings amount))
        
        (ok true)
    )
)