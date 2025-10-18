;; 3D Design And Print Marketplace Smart Contract
;; Decentralized platform for buying/selling 3D printable designs and connecting with printing service providers

;; Error codes for transaction failures
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u401))
(define-constant ERR-INVALID-PRICE (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-STATUS (err u422))
(define-constant ERR-SELF-PURCHASE (err u403))
(define-constant ERR-INVALID-RATING (err u405))
(define-constant ERR-ORDER-NOT-COMPLETED (err u406))
(define-constant ERR-ALREADY-RATED (err u407))
(define-constant ERR-CONTRACT-PAUSED (err u503))
(define-constant ERR-INVALID-INPUT (err u408))

;; Contract administrator address
(define-constant contract-owner tx-sender)

;; Emergency pause state variable
(define-data-var is-paused bool false)

;; Platform commission rate in basis points (250 = 2.5%)
(define-data-var commission-rate-bps uint u250)

;; Auto-incrementing identifiers
(define-data-var next-design-identifier uint u1)
(define-data-var next-order-identifier uint u1)

;; Design classification constants
(define-constant category-electronics u1)
(define-constant category-automotive u2)
(define-constant category-home-goods u3)
(define-constant category-toys-games u4)
(define-constant category-jewelry-accessories u5)
(define-constant category-miscellaneous u6)

;; Order lifecycle state constants
(define-constant order-status-pending u1)
(define-constant order-status-in-progress u2)
(define-constant order-status-completed u3)
(define-constant order-status-cancelled u4)
(define-constant order-status-disputed u5)

;; Default string values for validation
(define-constant default-empty-string "")
(define-constant default-name-placeholder "Unknown")
(define-constant default-description-placeholder "No description")
(define-constant default-hash-placeholder "QmdefaultHash")
(define-constant default-location-placeholder "Unknown")
(define-constant default-notes-placeholder "No notes")

;; String validation with length constraints
(define-private (validate-string-length (input-string (string-ascii 256)))
    (and 
        (> (len input-string) u0)
        (<= (len input-string) u256)
        (not (is-eq input-string default-empty-string))
    )
)

;; Name field validation with 64 character limit
(define-private (validate-name-field (input-name (string-ascii 64)))
    (and 
        (> (len input-name) u0)
        (<= (len input-name) u64)
        (not (is-eq input-name default-empty-string))
    )
)

;; Hash format validation for IPFS identifiers
(define-private (validate-hash-format (input-hash (string-ascii 64)))
    (and 
        (> (len input-hash) u0)
        (<= (len input-hash) u64)
        (not (is-eq input-hash default-empty-string))
    )
)

;; Sanitize name input with fallback to default
(define-private (sanitize-name-input (input-name (string-ascii 64)))
    (if (validate-name-field input-name)
        input-name
        default-name-placeholder
    )
)

;; Sanitize description input with fallback to default
(define-private (sanitize-description-input (input-description (string-ascii 256)))
    (if (validate-string-length input-description)
        input-description
        default-description-placeholder
    )
)

;; Sanitize hash input with fallback to default
(define-private (sanitize-hash-input (input-hash (string-ascii 64)))
    (if (validate-hash-format input-hash)
        input-hash
        default-hash-placeholder
    )
)

;; Sanitize location input with fallback to default
(define-private (sanitize-location-input (input-location (string-ascii 64)))
    (if (validate-name-field input-location)
        input-location
        default-location-placeholder
    )
)

;; Sanitize notes input with fallback to default
(define-private (sanitize-notes-input (input-notes (string-ascii 256)))
    (if (validate-string-length input-notes)
        input-notes
        default-notes-placeholder
    )
)

;; Comprehensive design metadata storage
(define-map design-listings uint {
    creator-address: principal,
    design-name: (string-ascii 64),
    design-description: (string-ascii 256),
    category-type: uint,
    price-microstx: uint,
    file-content-hash: (string-ascii 64),
    preview-image-hash: (string-ascii 64),
    listing-active: bool,
    sales-count: uint,
    average-rating-scaled: uint,
    total-ratings: uint,
    creation-block-height: uint
})

;; Service provider profile information
(define-map provider-profiles principal {
    business-name: (string-ascii 64),
    service-description: (string-ascii 256),
    geographic-location: (string-ascii 64),
    rate-per-hour-microstx: uint,
    accepting-orders: bool,
    completed-order-count: uint,
    average-rating-scaled: uint,
    total-ratings: uint,
    registration-block-height: uint
})

;; Order transaction records
(define-map order-records uint {
    buyer-address: principal,
    seller-address: principal,
    related-design-id: (optional uint),
    transaction-type: uint,
    payment-amount-microstx: uint,
    current-status: uint,
    creation-block-height: uint,
    completion-block-height: (optional uint),
    order-notes: (string-ascii 256)
})

;; Track design ownership by buyers
(define-map buyer-design-ownership {buyer: principal, design-id: uint} bool)

;; Track buyer ratings for designs
(define-map buyer-design-ratings {buyer: principal, design-id: uint} uint)

;; Track buyer ratings for service providers
(define-map buyer-provider-ratings {buyer: principal, provider: principal} uint)

;; Accumulated platform revenue
(define-data-var accumulated-platform-revenue uint u0)

;; Check current pause state of contract
(define-read-only (get-pause-status)
    (var-get is-paused)
)

;; Retrieve current commission rate
(define-read-only (get-commission-rate)
    (var-get commission-rate-bps)
)

;; Fetch design listing details by identifier
(define-read-only (get-design-details (design-identifier uint))
    (map-get? design-listings design-identifier)
)

;; Fetch service provider profile by address
(define-read-only (get-provider-details (provider-address principal))
    (map-get? provider-profiles provider-address)
)

;; Fetch order record by identifier
(define-read-only (get-order-details (order-identifier uint))
    (map-get? order-records order-identifier)
)

;; Check if buyer owns specific design
(define-read-only (check-design-ownership (buyer-address principal) (design-identifier uint))
    (default-to false (map-get? buyer-design-ownership {buyer: buyer-address, design-id: design-identifier}))
)

;; Retrieve buyer's rating for design
(define-read-only (get-buyer-design-rating (buyer-address principal) (design-identifier uint))
    (map-get? buyer-design-ratings {buyer: buyer-address, design-id: design-identifier})
)

;; Retrieve buyer's rating for provider
(define-read-only (get-buyer-provider-rating (buyer-address principal) (provider-address principal))
    (map-get? buyer-provider-ratings {buyer: buyer-address, provider: provider-address})
)

;; Retrieve total platform earnings
(define-read-only (get-total-platform-earnings)
    (var-get accumulated-platform-revenue)
)

;; Verify design exists and buyer has ownership rights
(define-private (verify-design-access (buyer-address principal) (design-identifier uint))
    (and 
        (is-some (map-get? design-listings design-identifier))
        (check-design-ownership buyer-address design-identifier)
    )
)

;; Toggle contract pause state for emergency situations
(define-public (toggle-contract-pause (pause-state bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set is-paused pause-state)
        (ok true)
    )
)

;; Update platform commission rate
(define-public (update-commission-rate (new-rate-bps uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-rate-bps u1000) ERR-INVALID-PRICE)
        (var-set commission-rate-bps new-rate-bps)
        (ok true)
    )
)

;; Publish new design listing to marketplace
(define-public (publish-design 
    (design-name (string-ascii 64))
    (design-description (string-ascii 256))
    (category-type uint)
    (price-microstx uint)
    (file-content-hash (string-ascii 64))
    (preview-image-hash (string-ascii 64))
)
    (let ((new-design-id (var-get next-design-identifier)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (validate-name-field design-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-length design-description) ERR-INVALID-INPUT)
        (asserts! (validate-hash-format file-content-hash) ERR-INVALID-INPUT)
        (asserts! (validate-hash-format preview-image-hash) ERR-INVALID-INPUT)
        (asserts! (> price-microstx u0) ERR-INVALID-PRICE)
        (asserts! (and (>= category-type u1) (<= category-type u6)) ERR-INVALID-STATUS)
        (map-set design-listings new-design-id {
            creator-address: tx-sender,
            design-name: (sanitize-name-input design-name),
            design-description: (sanitize-description-input design-description),
            category-type: category-type,
            price-microstx: price-microstx,
            file-content-hash: (sanitize-hash-input file-content-hash),
            preview-image-hash: (sanitize-hash-input preview-image-hash),
            listing-active: true,
            sales-count: u0,
            average-rating-scaled: u0,
            total-ratings: u0,
            creation-block-height: block-height
        })
        (var-set next-design-identifier (+ new-design-id u1))
        (ok new-design-id)
    )
)

;; Modify existing design listing details
(define-public (modify-design-listing
    (design-identifier uint)
    (design-name (string-ascii 64))
    (design-description (string-ascii 256))
    (price-microstx uint)
    (listing-active bool)
)
    (let ((existing-design (unwrap! (map-get? design-listings design-identifier) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get creator-address existing-design)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-name-field design-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-length design-description) ERR-INVALID-INPUT)
        (asserts! (> price-microstx u0) ERR-INVALID-PRICE)
        (map-set design-listings design-identifier (merge existing-design {
            design-name: (sanitize-name-input design-name),
            design-description: (sanitize-description-input design-description),
            price-microstx: price-microstx,
            listing-active: listing-active
        }))
        (ok true)
    )
)

;; Register new printing service provider profile
(define-public (register-printing-service
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour-microstx uint)
)
    (begin
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-none (map-get? provider-profiles tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (validate-name-field business-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-length service-description) ERR-INVALID-INPUT)
        (asserts! (validate-name-field geographic-location) ERR-INVALID-INPUT)
        (asserts! (> rate-per-hour-microstx u0) ERR-INVALID-PRICE)
        (map-set provider-profiles tx-sender {
            business-name: (sanitize-name-input business-name),
            service-description: (sanitize-description-input service-description),
            geographic-location: (sanitize-location-input geographic-location),
            rate-per-hour-microstx: rate-per-hour-microstx,
            accepting-orders: true,
            completed-order-count: u0,
            average-rating-scaled: u0,
            total-ratings: u0,
            registration-block-height: block-height
        })
        (ok true)
    )
)

;; Update printing service provider profile details
(define-public (update-provider-profile
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour-microstx uint)
    (accepting-orders bool)
)
    (let ((existing-profile (unwrap! (map-get? provider-profiles tx-sender) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (validate-name-field business-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-length service-description) ERR-INVALID-INPUT)
        (asserts! (validate-name-field geographic-location) ERR-INVALID-INPUT)
        (asserts! (> rate-per-hour-microstx u0) ERR-INVALID-PRICE)
        (map-set provider-profiles tx-sender (merge existing-profile {
            business-name: (sanitize-name-input business-name),
            service-description: (sanitize-description-input service-description),
            geographic-location: (sanitize-location-input geographic-location),
            rate-per-hour-microstx: rate-per-hour-microstx,
            accepting-orders: accepting-orders
        }))
        (ok true)
    )
)

;; Execute design purchase transaction
(define-public (execute-design-purchase (design-identifier uint))
    (let (
        (design-data (unwrap! (map-get? design-listings design-identifier) ERR-NOT-FOUND))
        (new-order-id (var-get next-order-identifier))
        (platform-commission (/ (* (get price-microstx design-data) (var-get commission-rate-bps)) u10000))
        (creator-earnings (- (get price-microstx design-data) platform-commission))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get listing-active design-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender (get creator-address design-data))) ERR-SELF-PURCHASE)
        (asserts! (not (check-design-ownership tx-sender design-identifier)) ERR-ALREADY-EXISTS)
        (try! (stx-transfer? creator-earnings tx-sender (get creator-address design-data)))
        (try! (stx-transfer? platform-commission tx-sender (as-contract tx-sender)))
        (map-set buyer-design-ownership {buyer: tx-sender, design-id: design-identifier} true)
        (map-set order-records new-order-id {
            buyer-address: tx-sender,
            seller-address: (get creator-address design-data),
            related-design-id: (some design-identifier),
            transaction-type: u1,
            payment-amount-microstx: (get price-microstx design-data),
            current-status: order-status-completed,
            creation-block-height: block-height,
            completion-block-height: (some block-height),
            order-notes: "Design purchase"
        })
        (map-set design-listings design-identifier (merge design-data {
            sales-count: (+ (get sales-count design-data) u1)
        }))
        (var-set accumulated-platform-revenue (+ (var-get accumulated-platform-revenue) platform-commission))
        (var-set next-order-identifier (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Create print order without associated design
(define-public (create-custom-print-order
    (provider-address principal)
    (estimated-cost-microstx uint)
    (order-notes (string-ascii 256))
)
    (let (
        (provider-data (unwrap! (map-get? provider-profiles provider-address) ERR-NOT-FOUND))
        (new-order-id (var-get next-order-identifier))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get accepting-orders provider-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender provider-address)) ERR-SELF-PURCHASE)
        (asserts! (validate-string-length order-notes) ERR-INVALID-INPUT)
        (asserts! (> estimated-cost-microstx u0) ERR-INVALID-PRICE)
        (map-set order-records new-order-id {
            buyer-address: tx-sender,
            seller-address: provider-address,
            related-design-id: none,
            transaction-type: u2,
            payment-amount-microstx: estimated-cost-microstx,
            current-status: order-status-pending,
            creation-block-height: block-height,
            completion-block-height: none,
            order-notes: (sanitize-notes-input order-notes)
        })
        (var-set next-order-identifier (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Create print order with owned design file
(define-public (create-design-print-order
    (provider-address principal)
    (design-identifier uint)
    (estimated-cost-microstx uint)
    (order-notes (string-ascii 256))
)
    (let (
        (provider-data (unwrap! (map-get? provider-profiles provider-address) ERR-NOT-FOUND))
        (new-order-id (var-get next-order-identifier))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get accepting-orders provider-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender provider-address)) ERR-SELF-PURCHASE)
        (asserts! (verify-design-access tx-sender design-identifier) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-string-length order-notes) ERR-INVALID-INPUT)
        (asserts! (> estimated-cost-microstx u0) ERR-INVALID-PRICE)
        (map-set order-records new-order-id {
            buyer-address: tx-sender,
            seller-address: provider-address,
            related-design-id: (some design-identifier),
            transaction-type: u2,
            payment-amount-microstx: estimated-cost-microstx,
            current-status: order-status-pending,
            creation-block-height: block-height,
            completion-block-height: none,
            order-notes: (sanitize-notes-input order-notes)
        })
        (var-set next-order-identifier (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Update order lifecycle status
(define-public (change-order-status (order-identifier uint) (updated-status uint))
    (let ((order-data (unwrap! (map-get? order-records order-identifier) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get seller-address order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (>= updated-status u1) (<= updated-status u5)) ERR-INVALID-STATUS)
        (map-set order-records order-identifier (merge order-data {
            current-status: updated-status,
            completion-block-height: (if (is-eq updated-status order-status-completed) 
                            (some block-height) 
                            (get completion-block-height order-data))
        }))
        (if (is-eq updated-status order-status-completed)
            (let ((provider-data (unwrap! (map-get? provider-profiles (get seller-address order-data)) ERR-NOT-FOUND)))
                (map-set provider-profiles (get seller-address order-data) (merge provider-data {
                    completed-order-count: (+ (get completed-order-count provider-data) u1)
                }))
            )
            true
        )
        (ok true)
    )
)

;; Finalize print order with payment transfer
(define-public (finalize-print-order-payment (order-identifier uint))
    (let (
        (order-data (unwrap! (map-get? order-records order-identifier) ERR-NOT-FOUND))
        (platform-commission (/ (* (get payment-amount-microstx order-data) (var-get commission-rate-bps)) u10000))
        (provider-earnings (- (get payment-amount-microstx order-data) platform-commission))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get buyer-address order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-status order-data) order-status-in-progress) ERR-INVALID-STATUS)
        (try! (stx-transfer? provider-earnings tx-sender (get seller-address order-data)))
        (try! (stx-transfer? platform-commission tx-sender (as-contract tx-sender)))
        (map-set order-records order-identifier (merge order-data {
            current-status: order-status-completed,
            completion-block-height: (some block-height)
        }))
        (var-set accumulated-platform-revenue (+ (var-get accumulated-platform-revenue) platform-commission))
        (ok true)
    )
)

;; Submit rating for purchased design
(define-public (submit-design-rating (design-identifier uint) (rating-value uint))
    (let ((design-data (unwrap! (map-get? design-listings design-identifier) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (check-design-ownership tx-sender design-identifier) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (>= rating-value u1) (<= rating-value u5)) ERR-INVALID-RATING)
        (asserts! (is-none (get-buyer-design-rating tx-sender design-identifier)) ERR-ALREADY-RATED)
        (map-set buyer-design-ratings {buyer: tx-sender, design-id: design-identifier} rating-value)
        (let (
            (current-total-ratings (get total-ratings design-data))
            (current-average-rating (get average-rating-scaled design-data))
            (updated-total-ratings (+ current-total-ratings u1))
            (rating-points-scaled (* rating-value u100))
            (updated-average-rating (/ (+ (* current-average-rating current-total-ratings) rating-points-scaled) updated-total-ratings))
        )
            (map-set design-listings design-identifier (merge design-data {
                average-rating-scaled: updated-average-rating,
                total-ratings: updated-total-ratings
            }))
        )
        (ok true)
    )
)

;; Submit rating for service provider after completed order
(define-public (submit-provider-rating (provider-address principal) (order-identifier uint) (rating-value uint))
    (let (
        (order-data (unwrap! (map-get? order-records order-identifier) ERR-NOT-FOUND))
        (provider-data (unwrap! (map-get? provider-profiles provider-address) ERR-NOT-FOUND))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get buyer-address order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (is-eq (get seller-address order-data) provider-address) 
                      (is-eq (get current-status order-data) order-status-completed)) ERR-ORDER-NOT-COMPLETED)
        (asserts! (and (>= rating-value u1) (<= rating-value u5)) ERR-INVALID-RATING)
        (asserts! (is-none (get-buyer-provider-rating tx-sender provider-address)) ERR-ALREADY-RATED)
        (map-set buyer-provider-ratings {buyer: tx-sender, provider: provider-address} rating-value)
        (let (
            (current-total-ratings (get total-ratings provider-data))
            (current-average-rating (get average-rating-scaled provider-data))
            (updated-total-ratings (+ current-total-ratings u1))
            (rating-points-scaled (* rating-value u100))
            (updated-average-rating (/ (+ (* current-average-rating current-total-ratings) rating-points-scaled) updated-total-ratings))
        )
            (map-set provider-profiles provider-address (merge provider-data {
                average-rating-scaled: updated-average-rating,
                total-ratings: updated-total-ratings
            }))
        )
        (ok true)
    )
)

;; Withdraw accumulated platform commission to owner
(define-public (withdraw-platform-revenue (withdrawal-amount uint))
    (let ((contract-balance (stx-get-balance (as-contract tx-sender))))
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= withdrawal-amount contract-balance) ERR-INSUFFICIENT-FUNDS)
        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender contract-owner)))
        (ok true)
    )
)