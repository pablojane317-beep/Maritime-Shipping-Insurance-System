;; title: weather-maritime-oracle
;; version: 1.0.0
;; summary: Maritime weather data oracle for storm and rough sea condition triggers
;; description: This contract manages weather data for maritime insurance claims and risk assessment

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u2001))
(define-constant ERR-INVALID-COORDINATES (err u2002))
(define-constant ERR-INVALID-WEATHER-DATA (err u2003))
(define-constant ERR-WEATHER-STATION-NOT-FOUND (err u2004))
(define-constant ERR-ALERT-NOT-FOUND (err u2005))
(define-constant ERR-ALREADY-EXISTS (err u2006))

;; Weather severity levels
(define-constant WEATHER-CALM u0)
(define-constant WEATHER-MODERATE u1)
(define-constant WEATHER-ROUGH u2)
(define-constant WEATHER-SEVERE u3)
(define-constant WEATHER-EXTREME u4)

;; Data Variables
(define-data-var next-station-id uint u1)
(define-data-var next-alert-id uint u1)
(define-data-var oracle-authorized-principals (list 10 principal) (list CONTRACT-OWNER))

;; Data Maps
;; Weather stations providing data
(define-map weather-stations
    { station-id: uint }
    {
        station-name: (string-ascii 50),
        latitude: int,
        longitude: int,
        station-type: (string-ascii 20),
        active: bool,
        last-updated: uint
    }
)

;; Current weather conditions
(define-map weather-conditions
    { station-id: uint }
    {
        wind-speed: uint,
        wind-direction: uint,
        wave-height: uint,
        sea-state: uint,
        visibility: uint,
        temperature: int,
        pressure: uint,
        humidity: uint,
        timestamp: uint
    }
)

;; Weather forecasts
(define-map weather-forecasts
    { station-id: uint, forecast-time: uint }
    {
        predicted-wind-speed: uint,
        predicted-wave-height: uint,
        predicted-sea-state: uint,
        storm-probability: uint,
        severity-level: uint,
        forecast-confidence: uint,
        created-at: uint
    }
)

;; Storm and weather alerts
(define-map weather-alerts
    { alert-id: uint }
    {
        alert-type: (string-ascii 20),
        severity: uint,
        affected-area: { center-lat: int, center-lon: int, radius: uint },
        wind-speed: uint,
        wave-height: uint,
        alert-start: uint,
        alert-end: (optional uint),
        active: bool,
        created-at: uint
    }
)

;; Regional weather zones
(define-map weather-zones
    { zone-id: uint }
    {
        zone-name: (string-ascii 50),
        zone-bounds: { north-lat: int, south-lat: int, east-lon: int, west-lon: int },
        primary-station: uint,
        risk-level: uint,
        active: bool
    }
)

;; Weather-based insurance triggers
(define-map weather-triggers
    { trigger-id: uint }
    {
        trigger-name: (string-ascii 50),
        zone-id: uint,
        wind-threshold: uint,
        wave-threshold: uint,
        duration-threshold: uint,
        payout-amount: uint,
        active: bool,
        created-at: uint
    }
)

;; Historical weather events
(define-map weather-events
    { event-id: uint }
    {
        event-type: (string-ascii 20),
        affected-zones: (list 10 uint),
        max-wind-speed: uint,
        max-wave-height: uint,
        duration: uint,
        start-time: uint,
        end-time: uint,
        damage-level: uint
    }
)

;; Private Functions
(define-private (is-authorized (caller principal))
    (or 
        (is-eq caller CONTRACT-OWNER)
        (is-some (index-of (var-get oracle-authorized-principals) caller))
    )
)

(define-private (calculate-weather-severity (wind-speed uint) (wave-height uint))
    (let (
        (wind-factor (/ wind-speed u10))
        (wave-factor (/ wave-height u2))
        (combined-factor (+ wind-factor wave-factor))
    )
        (if (<= combined-factor u3)
            WEATHER-CALM
            (if (<= combined-factor u6)
                WEATHER-MODERATE
                (if (<= combined-factor u10)
                    WEATHER-ROUGH
                    (if (<= combined-factor u15)
                        WEATHER-SEVERE
                        WEATHER-EXTREME
                    )
                )
            )
        )
    )
)

(define-private (is-in-zone (latitude int) (longitude int) (zone-bounds { north-lat: int, south-lat: int, east-lon: int, west-lon: int }))
    (and
        (<= (get south-lat zone-bounds) latitude)
        (>= (get north-lat zone-bounds) latitude)
        (>= (get west-lon zone-bounds) longitude)
        (<= (get east-lon zone-bounds) longitude)
    )
)

;; Public Functions
;; Register a new weather station
(define-public (register-weather-station 
    (station-name (string-ascii 50))
    (latitude int)
    (longitude int)
    (station-type (string-ascii 20))
)
    (let (
        (station-id (var-get next-station-id))
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) ERR-INVALID-COORDINATES)
        (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) ERR-INVALID-COORDINATES)
        
        (map-set weather-stations
            { station-id: station-id }
            {
                station-name: station-name,
                latitude: latitude,
                longitude: longitude,
                station-type: station-type,
                active: true,
                last-updated: stacks-block-height
            }
        )
        
        (var-set next-station-id (+ station-id u1))
        (ok station-id)
    )
)

;; Update weather conditions
(define-public (update-weather-conditions
    (station-id uint)
    (wind-speed uint)
    (wind-direction uint)
    (wave-height uint)
    (sea-state uint)
    (visibility uint)
    (temperature int)
    (pressure uint)
    (humidity uint)
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? weather-stations { station-id: station-id })) ERR-WEATHER-STATION-NOT-FOUND)
        (asserts! (<= wind-speed u200) ERR-INVALID-WEATHER-DATA)
        (asserts! (<= wave-height u50) ERR-INVALID-WEATHER-DATA)
        
        (map-set weather-conditions
            { station-id: station-id }
            {
                wind-speed: wind-speed,
                wind-direction: wind-direction,
                wave-height: wave-height,
                sea-state: sea-state,
                visibility: visibility,
                temperature: temperature,
                pressure: pressure,
                humidity: humidity,
                timestamp: stacks-block-height
            }
        )
        
        ;; Update station last-updated timestamp
        (match (map-get? weather-stations { station-id: station-id })
            station-data
                (map-set weather-stations
                    { station-id: station-id }
                    (merge station-data { last-updated: stacks-block-height })
                )
            false
        )
        
        (ok true)
    )
)

;; Create weather forecast
(define-public (create-weather-forecast
    (station-id uint)
    (forecast-time uint)
    (predicted-wind-speed uint)
    (predicted-wave-height uint)
    (predicted-sea-state uint)
    (storm-probability uint)
    (forecast-confidence uint)
)
    (let (
        (severity (calculate-weather-severity predicted-wind-speed predicted-wave-height))
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? weather-stations { station-id: station-id })) ERR-WEATHER-STATION-NOT-FOUND)
        (asserts! (<= storm-probability u100) ERR-INVALID-WEATHER-DATA)
        (asserts! (<= forecast-confidence u100) ERR-INVALID-WEATHER-DATA)
        
        (map-set weather-forecasts
            { station-id: station-id, forecast-time: forecast-time }
            {
                predicted-wind-speed: predicted-wind-speed,
                predicted-wave-height: predicted-wave-height,
                predicted-sea-state: predicted-sea-state,
                storm-probability: storm-probability,
                severity-level: severity,
                forecast-confidence: forecast-confidence,
                created-at: stacks-block-height
            }
        )
        
        (ok true)
    )
)

;; Issue weather alert
(define-public (issue-weather-alert
    (alert-type (string-ascii 20))
    (center-lat int)
    (center-lon int)
    (radius uint)
    (wind-speed uint)
    (wave-height uint)
    (duration uint)
)
    (let (
        (alert-id (var-get next-alert-id))
        (severity (calculate-weather-severity wind-speed wave-height))
    )
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= center-lat -90000000) (<= center-lat 90000000)) ERR-INVALID-COORDINATES)
        (asserts! (and (>= center-lon -180000000) (<= center-lon 180000000)) ERR-INVALID-COORDINATES)
        
        (map-set weather-alerts
            { alert-id: alert-id }
            {
                alert-type: alert-type,
                severity: severity,
                affected-area: { center-lat: center-lat, center-lon: center-lon, radius: radius },
                wind-speed: wind-speed,
                wave-height: wave-height,
                alert-start: stacks-block-height,
                alert-end: (some (+ stacks-block-height duration)),
                active: true,
                created-at: stacks-block-height
            }
        )
        
        (var-set next-alert-id (+ alert-id u1))
        (ok alert-id)
    )
)

;; Resolve weather alert
(define-public (resolve-weather-alert (alert-id uint))
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        
        (match (map-get? weather-alerts { alert-id: alert-id })
            alert-data
                (begin
                    (map-set weather-alerts
                        { alert-id: alert-id }
                        (merge alert-data { active: false, alert-end: (some stacks-block-height) })
                    )
                    (ok true)
                )
            (ok false)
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

;; Create weather zone
(define-public (create-weather-zone
    (zone-id uint)
    (zone-name (string-ascii 50))
    (north-lat int)
    (south-lat int)
    (east-lon int)
    (west-lon int)
    (primary-station uint)
)
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? weather-zones { zone-id: zone-id })) ERR-ALREADY-EXISTS)
        
        (map-set weather-zones
            { zone-id: zone-id }
            {
                zone-name: zone-name,
                zone-bounds: { north-lat: north-lat, south-lat: south-lat, east-lon: east-lon, west-lon: west-lon },
                primary-station: primary-station,
                risk-level: u0,
                active: true
            }
        )
        
        (ok true)
    )
)

;; Read-only Functions
;; Get weather station info
(define-read-only (get-weather-station (station-id uint))
    (map-get? weather-stations { station-id: station-id })
)

;; Get current weather conditions
(define-read-only (get-weather-conditions (station-id uint))
    (map-get? weather-conditions { station-id: station-id })
)

;; Get weather forecast
(define-read-only (get-weather-forecast (station-id uint) (forecast-time uint))
    (map-get? weather-forecasts { station-id: station-id, forecast-time: forecast-time })
)

;; Get weather alert
(define-read-only (get-weather-alert (alert-id uint))
    (map-get? weather-alerts { alert-id: alert-id })
)

;; Get weather zone
(define-read-only (get-weather-zone (zone-id uint))
    (map-get? weather-zones { zone-id: zone-id })
)

;; Check if coordinates are in alert area
(define-read-only (is-in-alert-area (alert-id uint) (latitude int) (longitude int))
    (match (map-get? weather-alerts { alert-id: alert-id })
        alert-data
            (let (
                (area (get affected-area alert-data))
                (center-lat (get center-lat area))
                (center-lon (get center-lon area))
                (radius (get radius area))
                (lat-diff (if (> latitude center-lat) (to-uint (- latitude center-lat)) (to-uint (- center-lat latitude))))
                (lon-diff (if (> longitude center-lon) (to-uint (- longitude center-lon)) (to-uint (- center-lon longitude))))
                (distance-squared (+ (* lat-diff lat-diff) (* lon-diff lon-diff)))
                (radius-squared (* radius radius))
            )
                (ok (<= distance-squared radius-squared))
            )
        (err ERR-ALERT-NOT-FOUND)
    )
)

;; Calculate current weather severity
(define-read-only (get-weather-severity (station-id uint))
    (match (map-get? weather-conditions { station-id: station-id })
        weather-data
            (let (
                (wind (get wind-speed weather-data))
                (waves (get wave-height weather-data))
            )
                (ok (calculate-weather-severity wind waves))
            )
        (err ERR-WEATHER-STATION-NOT-FOUND)
    )
)

;; Get next station ID
(define-read-only (get-next-station-id)
    (var-get next-station-id)
)

;; Get next alert ID
(define-read-only (get-next-alert-id)
    (var-get next-alert-id)
)

;; Get authorized oracle principals
(define-read-only (get-oracle-principals)
    (var-get oracle-authorized-principals)
)

