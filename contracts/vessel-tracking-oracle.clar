;; title: vessel-tracking-oracle
;; version: 1.0.0
;; summary: AIS data integration for real-time vessel location and route deviation detection
;; description: This contract manages vessel tracking data, monitors route deviations, and provides oracle services

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-VESSEL-NOT-FOUND (err u1002))
(define-constant ERR-INVALID-COORDINATES (err u1003))
(define-constant ERR-ROUTE-DEVIATION-THRESHOLD (err u1004))
(define-constant ERR-ALREADY-EXISTS (err u1005))

;; Data Variables
(define-data-var next-vessel-id uint u1)
(define-data-var oracle-authorized-principals (list 10 principal) (list CONTRACT-OWNER))

;; Data Maps
;; Vessel registry with basic information
(define-map vessels
    { vessel-id: uint }
    {
        imo-number: uint,
        vessel-name: (string-ascii 50),
        vessel-type: (string-ascii 20),
        owner: principal,
        active: bool,
        registered-at: uint
    }
)

;; Current vessel positions
(define-map vessel-positions
    { vessel-id: uint }
    {
        latitude: int,
        longitude: int,
        speed: uint,
        course: uint,
        timestamp: uint,
        port-id: (optional uint)
    }
)

;; Planned routes for vessels
(define-map vessel-routes
    { vessel-id: uint }
    {
        origin-port: uint,
        destination-port: uint,
        planned-waypoints: (list 20 { lat: int, lon: int }),
        deviation-threshold: uint,
        route-active: bool,
        created-at: uint
    }
)

;; Route deviation alerts
(define-map route-deviations
    { vessel-id: uint, deviation-id: uint }
    {
        deviation-distance: uint,
        deviation-time: uint,
        current-position: { lat: int, lon: int },
        expected-position: { lat: int, lon: int },
        severity: (string-ascii 10),
        resolved: bool
    }
)

;; Port information
(define-map ports
    { port-id: uint }
    {
        port-name: (string-ascii 50),
        country: (string-ascii 30),
        latitude: int,
        longitude: int,
        port-type: (string-ascii 20)
    }
)

;; Vessel arrival/departure logs
(define-map port-movements
    { vessel-id: uint, movement-id: uint }
    {
        port-id: uint,
        movement-type: (string-ascii 10),
        timestamp: uint,
        estimated-time: (optional uint),
        actual-time: uint
    }
)

;; Private Functions
(define-private (is-authorized (caller principal))
    (or 
        (is-eq caller CONTRACT-OWNER)
        (is-some (index-of (var-get oracle-authorized-principals) caller))
    )
)

(define-private (calculate-distance (lat1 int) (lon1 int) (lat2 int) (lon2 int))
    ;; Simplified distance calculation (not actual haversine)
    ;; Returns distance in nautical miles * 1000 for precision
    (let (
        (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
        (lon-diff (if (> lon1 lon2) (- lon1 lon2) (- lon2 lon1)))
        (lat-diff-abs (to-uint lat-diff))
        (lon-diff-abs (to-uint lon-diff))
    )
        (+ (* lat-diff-abs u60) (* lon-diff-abs u60))
    )
)

;; Public Functions
;; Register a new vessel
(define-public (register-vessel (imo-number uint) (vessel-name (string-ascii 50)) (vessel-type (string-ascii 20)))
    (let (
        (vessel-id (var-get next-vessel-id))
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? vessels { vessel-id: vessel-id })) ERR-ALREADY-EXISTS)
        
        (map-set vessels
            { vessel-id: vessel-id }
            {
                imo-number: imo-number,
                vessel-name: vessel-name,
                vessel-type: vessel-type,
                owner: tx-sender,
                active: true,
                registered-at: stacks-block-height
            }
        )
        
        (var-set next-vessel-id (+ vessel-id u1))
        (ok vessel-id)
    )
)

;; Update vessel position
(define-public (update-vessel-position 
    (vessel-id uint) 
    (latitude int) 
    (longitude int) 
    (speed uint) 
    (course uint)
    (port-id (optional uint))
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? vessels { vessel-id: vessel-id })) ERR-VESSEL-NOT-FOUND)
        (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) ERR-INVALID-COORDINATES)
        (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) ERR-INVALID-COORDINATES)
        
        (map-set vessel-positions
            { vessel-id: vessel-id }
            {
                latitude: latitude,
                longitude: longitude,
                speed: speed,
                course: course,
                timestamp: stacks-block-height,
                port-id: port-id
            }
        )
        
        (ok true)
    )
)

;; Set planned route for vessel
(define-public (set-vessel-route
    (vessel-id uint)
    (origin-port uint)
    (destination-port uint)
    (waypoints (list 20 { lat: int, lon: int }))
    (deviation-threshold uint)
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? vessels { vessel-id: vessel-id })) ERR-VESSEL-NOT-FOUND)
        (asserts! (> deviation-threshold u0) ERR-ROUTE-DEVIATION-THRESHOLD)
        
        (map-set vessel-routes
            { vessel-id: vessel-id }
            {
                origin-port: origin-port,
                destination-port: destination-port,
                planned-waypoints: waypoints,
                deviation-threshold: deviation-threshold,
                route-active: true,
                created-at: stacks-block-height
            }
        )
        
        (ok true)
    )
)

;; Register port arrival/departure
(define-public (register-port-movement
    (vessel-id uint)
    (port-id uint)
    (movement-type (string-ascii 10))
    (estimated-time (optional uint))
)
    (let (
        (movement-id stacks-block-height)
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? vessels { vessel-id: vessel-id })) ERR-VESSEL-NOT-FOUND)
        
        (map-set port-movements
            { vessel-id: vessel-id, movement-id: movement-id }
            {
                port-id: port-id,
                movement-type: movement-type,
                timestamp: stacks-block-height,
                estimated-time: estimated-time,
                actual-time: stacks-block-height
            }
        )
        
        (ok movement-id)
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

;; Register a new port
(define-public (register-port
    (port-id uint)
    (port-name (string-ascii 50))
    (country (string-ascii 30))
    (latitude int)
    (longitude int)
    (port-type (string-ascii 20))
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) ERR-INVALID-COORDINATES)
        (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) ERR-INVALID-COORDINATES)
        
        (map-set ports
            { port-id: port-id }
            {
                port-name: port-name,
                country: country,
                latitude: latitude,
                longitude: longitude,
                port-type: port-type
            }
        )
        
        (ok true)
    )
)

;; Read-only Functions
;; Get vessel information
(define-read-only (get-vessel (vessel-id uint))
    (map-get? vessels { vessel-id: vessel-id })
)

;; Get current vessel position
(define-read-only (get-vessel-position (vessel-id uint))
    (map-get? vessel-positions { vessel-id: vessel-id })
)

;; Get vessel route
(define-read-only (get-vessel-route (vessel-id uint))
    (map-get? vessel-routes { vessel-id: vessel-id })
)

;; Get port information
(define-read-only (get-port (port-id uint))
    (map-get? ports { port-id: port-id })
)

;; Get port movement
(define-read-only (get-port-movement (vessel-id uint) (movement-id uint))
    (map-get? port-movements { vessel-id: vessel-id, movement-id: movement-id })
)

;; Check if vessel is within deviation threshold
(define-read-only (check-route-deviation (vessel-id uint) (current-lat int) (current-lon int) (expected-lat int) (expected-lon int))
    (match (map-get? vessel-routes { vessel-id: vessel-id })
        route-data
            (let (
                (distance (calculate-distance current-lat current-lon expected-lat expected-lon))
                (threshold (get deviation-threshold route-data))
            )
                (ok (> distance threshold))
            )
        (err ERR-VESSEL-NOT-FOUND)
    )
)

;; Get next vessel ID
(define-read-only (get-next-vessel-id)
    (var-get next-vessel-id)
)

;; Get authorized oracle principals
(define-read-only (get-oracle-principals)
    (var-get oracle-authorized-principals)
)

