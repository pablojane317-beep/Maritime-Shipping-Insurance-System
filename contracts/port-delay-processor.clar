;; title: port-delay-processor
;; version: 1.0.0
;; summary: Automated claim processing for port delays and cargo damage based on parametric triggers
;; description: This contract processes insurance claims for port delays, cargo damage, and congestion-related issues

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u3001))
(define-constant ERR-POLICY-NOT-FOUND (err u3002))
(define-constant ERR-CLAIM-NOT-FOUND (err u3003))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u3004))
(define-constant ERR-INSUFFICIENT-DELAY (err u3005))
(define-constant ERR-POLICY-EXPIRED (err u3006))
(define-constant ERR-INVALID-PARAMETERS (err u3007))
(define-constant ERR-ALREADY-EXISTS (err u3008))

;; Claim status constants
(define-constant CLAIM-STATUS-PENDING u0)
(define-constant CLAIM-STATUS-APPROVED u1)
(define-constant CLAIM-STATUS-REJECTED u2)
(define-constant CLAIM-STATUS-PAID u3)

;; Delay severity levels
(define-constant DELAY-MINOR u0)
(define-constant DELAY-MODERATE u1)
(define-constant DELAY-MAJOR u2)
(define-constant DELAY-SEVERE u3)

;; Data Variables
(define-data-var next-policy-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var oracle-authorized-principals (list 10 principal) (list CONTRACT-OWNER))
(define-data-var total-claims-paid uint u0)

;; Data Maps
;; Insurance policies for port delay coverage
(define-map delay-insurance-policies
    { policy-id: uint }
    {
        policyholder: principal,
        vessel-id: uint,
        coverage-amount: uint,
        premium-paid: uint,
        policy-start: uint,
        policy-end: uint,
        min-delay-hours: uint,
        max-payout-per-day: uint,
        active: bool,
        created-at: uint
    }
)

;; Port congestion and delay information
(define-map port-delay-data
    { port-id: uint, timestamp: uint }
    {
        average-wait-time: uint,
        congestion-level: uint,
        berth-availability: uint,
        weather-impact: uint,
        operational-status: (string-ascii 20),
        estimated-delay: uint,
        updated-by: principal
    }
)

;; Claims submitted for port delays
(define-map delay-claims
    { claim-id: uint }
    {
        policy-id: uint,
        claimant: principal,
        port-id: uint,
        vessel-id: uint,
        scheduled-arrival: uint,
        actual-arrival: uint,
        delay-duration: uint,
        claim-amount: uint,
        claim-status: uint,
        evidence-hash: (optional (string-ascii 64)),
        processed-at: (optional uint),
        created-at: uint
    }
)

;; Automated claim processing rules
(define-map processing-rules
    { rule-id: uint }
    {
        rule-name: (string-ascii 50),
        min-delay-threshold: uint,
        payout-per-hour: uint,
        max-payout-amount: uint,
        requires-evidence: bool,
        auto-approve: bool,
        active: bool,
        created-at: uint
    }
)

;; Port performance metrics
(define-map port-metrics
    { port-id: uint, period: uint }
    {
        total-vessels: uint,
        average-delay: uint,
        on-time-percentage: uint,
        congestion-incidents: uint,
        weather-delays: uint,
        operational-delays: uint,
        calculated-at: uint
    }
)

;; Cargo damage assessments
(define-map cargo-damage-assessments
    { assessment-id: uint }
    {
        claim-id: uint,
        cargo-type: (string-ascii 30),
        original-value: uint,
        damage-percentage: uint,
        damage-cause: (string-ascii 50),
        assessor: principal,
        assessment-date: uint,
        approved: bool
    }
)

;; Port operational data
(define-map port-operations
    { port-id: uint }
    {
        port-name: (string-ascii 50),
        country: (string-ascii 30),
        max-capacity: uint,
        current-occupancy: uint,
        operational-efficiency: uint,
        last-updated: uint,
        active: bool
    }
)

;; Private Functions
(define-private (is-authorized (caller principal))
    (or 
        (is-eq caller CONTRACT-OWNER)
        (is-some (index-of (var-get oracle-authorized-principals) caller))
    )
)

(define-private (calculate-delay-severity (delay-hours uint))
    (if (<= delay-hours u6)
        DELAY-MINOR
        (if (<= delay-hours u24)
            DELAY-MODERATE
            (if (<= delay-hours u72)
                DELAY-MAJOR
                DELAY-SEVERE
            )
        )
    )
)

(define-private (calculate-payout-amount (delay-hours uint) (policy-data { coverage-amount: uint, max-payout-per-day: uint, min-delay-hours: uint }))
    (if (>= delay-hours (get min-delay-hours policy-data))
        (let (
            (daily-payout (get max-payout-per-day policy-data))
            (delay-days (/ delay-hours u24))
            (partial-day-hours (mod delay-hours u24))
            (calculated-payout (+ 
                (* delay-days daily-payout)
                (/ (* partial-day-hours daily-payout) u24)
            ))
            (max-coverage (get coverage-amount policy-data))
        )
            (if (<= calculated-payout max-coverage)
                calculated-payout
                max-coverage
            )
        )
        u0
    )
)

(define-private (is-policy-valid-time (policy-start uint) (policy-end uint) (active bool) (current-time uint))
    (and 
        active
        (>= current-time policy-start)
        (<= current-time policy-end)
    )
)

;; Public Functions
;; Create a new port delay insurance policy
(define-public (create-delay-policy
    (vessel-id uint)
    (coverage-amount uint)
    (premium-amount uint)
    (policy-duration uint)
    (min-delay-hours uint)
    (max-payout-per-day uint)
)
    (let (
        (policy-id (var-get next-policy-id))
        (policy-end (+ stacks-block-height policy-duration))
    )
        (asserts! (> coverage-amount u0) ERR-INVALID-PARAMETERS)
        (asserts! (> policy-duration u0) ERR-INVALID-PARAMETERS)
        (asserts! (> min-delay-hours u0) ERR-INVALID-PARAMETERS)
        
        (map-set delay-insurance-policies
            { policy-id: policy-id }
            {
                policyholder: tx-sender,
                vessel-id: vessel-id,
                coverage-amount: coverage-amount,
                premium-paid: premium-amount,
                policy-start: stacks-block-height,
                policy-end: policy-end,
                min-delay-hours: min-delay-hours,
                max-payout-per-day: max-payout-per-day,
                active: true,
                created-at: stacks-block-height
            }
        )
        
        (var-set next-policy-id (+ policy-id u1))
        (ok policy-id)
    )
)

;; Update port delay data
(define-public (update-port-delay-data
    (port-id uint)
    (average-wait-time uint)
    (congestion-level uint)
    (berth-availability uint)
    (weather-impact uint)
    (operational-status (string-ascii 20))
    (estimated-delay uint)
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (<= congestion-level u100) ERR-INVALID-PARAMETERS)
        (asserts! (<= berth-availability u100) ERR-INVALID-PARAMETERS)
        
        (map-set port-delay-data
            { port-id: port-id, timestamp: stacks-block-height }
            {
                average-wait-time: average-wait-time,
                congestion-level: congestion-level,
                berth-availability: berth-availability,
                weather-impact: weather-impact,
                operational-status: operational-status,
                estimated-delay: estimated-delay,
                updated-by: tx-sender
            }
        )
        
        (ok true)
    )
)

;; Submit a delay claim
(define-public (submit-delay-claim
    (policy-id uint)
    (port-id uint)
    (vessel-id uint)
    (scheduled-arrival uint)
    (actual-arrival uint)
    (evidence-hash (optional (string-ascii 64)))
)
    (let (
        (claim-id (var-get next-claim-id))
        (delay-duration (if (> actual-arrival scheduled-arrival) 
                            (- actual-arrival scheduled-arrival) 
                            u0))
    )
        (match (map-get? delay-insurance-policies { policy-id: policy-id })
            policy-data
            (if (and 
                (is-eq (get policyholder policy-data) tx-sender)
                (is-policy-valid-time (get policy-start policy-data) (get policy-end policy-data) (get active policy-data) stacks-block-height)
                (>= delay-duration (get min-delay-hours policy-data))
            )
                (let (
                    (payout-amount (calculate-payout-amount delay-duration { 
                        coverage-amount: (get coverage-amount policy-data), 
                        max-payout-per-day: (get max-payout-per-day policy-data), 
                        min-delay-hours: (get min-delay-hours policy-data) 
                    }))
                )
                    (map-set delay-claims
                        { claim-id: claim-id }
                        {
                            policy-id: policy-id,
                            claimant: tx-sender,
                            port-id: port-id,
                            vessel-id: vessel-id,
                            scheduled-arrival: scheduled-arrival,
                            actual-arrival: actual-arrival,
                            delay-duration: delay-duration,
                            claim-amount: payout-amount,
                            claim-status: CLAIM-STATUS-PENDING,
                            evidence-hash: evidence-hash,
                            processed-at: none,
                            created-at: stacks-block-height
                        }
                    )
                    (var-set next-claim-id (+ claim-id u1))
                    (ok claim-id)
                )
                (err ERR-INSUFFICIENT-DELAY)
            )
            (err ERR-POLICY-NOT-FOUND)
        )
    )
)

;; Process a delay claim (approve/reject)
(define-public (process-delay-claim (claim-id uint) (approve bool))
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        
        (match (map-get? delay-claims { claim-id: claim-id })
            claim-data
                (if (is-eq (get claim-status claim-data) CLAIM-STATUS-PENDING)
                    (let (
                        (new-status (if approve CLAIM-STATUS-APPROVED CLAIM-STATUS-REJECTED))
                    )
                        (map-set delay-claims
                            { claim-id: claim-id }
                            (merge claim-data 
                                {
                                    claim-status: new-status,
                                    processed-at: (some stacks-block-height)
                                }
                            )
                        )
                        
                        (begin
                            (if approve
                                (var-set total-claims-paid (+ (var-get total-claims-paid) (get claim-amount claim-data)))
                                true
                            )
                            (ok approve)
                        )
                    )
                    (err ERR-CLAIM-ALREADY-PROCESSED)
                )
            (err ERR-CLAIM-NOT-FOUND)
        )
    )
)

;; Add authorized oracle principal
(define-public (add-oracle-principal (new-principal principal))
    (let (
        (current-list (var-get oracle-authorized-principals))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (index-of current-list new-principal)) ERR-ALREADY-EXISTS)
        
        (var-set oracle-authorized-principals (unwrap! (as-max-len? (append current-list new-principal) u10) (err u999)))
        (ok true)
    )
)

;; Update port operations data
(define-public (update-port-operations
    (port-id uint)
    (port-name (string-ascii 50))
    (country (string-ascii 30))
    (max-capacity uint)
    (current-occupancy uint)
    (operational-efficiency uint)
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (<= current-occupancy max-capacity) ERR-INVALID-PARAMETERS)
        (asserts! (<= operational-efficiency u100) ERR-INVALID-PARAMETERS)
        
        (map-set port-operations
            { port-id: port-id }
            {
                port-name: port-name,
                country: country,
                max-capacity: max-capacity,
                current-occupancy: current-occupancy,
                operational-efficiency: operational-efficiency,
                last-updated: stacks-block-height,
                active: true
            }
        )
        
        (ok true)
    )
)

;; Create cargo damage assessment
(define-public (create-cargo-damage-assessment
    (claim-id uint)
    (cargo-type (string-ascii 30))
    (original-value uint)
    (damage-percentage uint)
    (damage-cause (string-ascii 50))
)
    (let (
        (assessment-id stacks-block-height)
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? delay-claims { claim-id: claim-id })) ERR-CLAIM-NOT-FOUND)
        (asserts! (<= damage-percentage u100) ERR-INVALID-PARAMETERS)
        
        (map-set cargo-damage-assessments
            { assessment-id: assessment-id }
            {
                claim-id: claim-id,
                cargo-type: cargo-type,
                original-value: original-value,
                damage-percentage: damage-percentage,
                damage-cause: damage-cause,
                assessor: tx-sender,
                assessment-date: stacks-block-height,
                approved: false
            }
        )
        
        (ok assessment-id)
    )
)

;; Read-only Functions
;; Get delay insurance policy
(define-read-only (get-delay-policy (policy-id uint))
    (map-get? delay-insurance-policies { policy-id: policy-id })
)

;; Get delay claim
(define-read-only (get-delay-claim (claim-id uint))
    (map-get? delay-claims { claim-id: claim-id })
)

;; Get port delay data
(define-read-only (get-port-delay-data (port-id uint) (timestamp uint))
    (map-get? port-delay-data { port-id: port-id, timestamp: timestamp })
)

;; Get port operations
(define-read-only (get-port-operations (port-id uint))
    (map-get? port-operations { port-id: port-id })
)

;; Get cargo damage assessment
(define-read-only (get-cargo-damage-assessment (assessment-id uint))
    (map-get? cargo-damage-assessments { assessment-id: assessment-id })
)

;; Calculate estimated payout for a potential claim
(define-read-only (estimate-payout (policy-id uint) (delay-hours uint))
    (match (map-get? delay-insurance-policies { policy-id: policy-id })
        policy-data
            (ok (calculate-payout-amount delay-hours { 
                coverage-amount: (get coverage-amount policy-data), 
                max-payout-per-day: (get max-payout-per-day policy-data), 
                min-delay-hours: (get min-delay-hours policy-data) 
            }))
        (err ERR-POLICY-NOT-FOUND)
    )
)

;; Check if delay meets policy threshold
(define-read-only (check-delay-threshold (policy-id uint) (delay-hours uint))
    (match (map-get? delay-insurance-policies { policy-id: policy-id })
        policy-data
            (ok (>= delay-hours (get min-delay-hours policy-data)))
        (err ERR-POLICY-NOT-FOUND)
    )
)

;; Get policy validity status
(define-read-only (is-policy-active (policy-id uint))
    (match (map-get? delay-insurance-policies { policy-id: policy-id })
        policy-data
            (ok (is-policy-valid-time (get policy-start policy-data) (get policy-end policy-data) (get active policy-data) stacks-block-height))
        (err ERR-POLICY-NOT-FOUND)
    )
)

;; Get total claims paid
(define-read-only (get-total-claims-paid)
    (var-get total-claims-paid)
)

;; Get next policy ID
(define-read-only (get-next-policy-id)
    (var-get next-policy-id)
)

;; Get next claim ID
(define-read-only (get-next-claim-id)
    (var-get next-claim-id)
)

;; Get authorized oracle principals
(define-read-only (get-oracle-principals)
    (var-get oracle-authorized-principals)
)

