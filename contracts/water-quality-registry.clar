;; Water Quality Registry Contract
;; A decentralized system for recording and sharing water quality test results

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_PARAMS (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_NOT_AUTHORIZED_TESTER (err u104))
(define-constant ERR_INVALID_MEASUREMENT (err u105))
(define-constant ERR_LOCATION_NOT_FOUND (err u106))
(define-constant ERR_REPORT_LIMIT_REACHED (err u107))

;; Water quality safety thresholds (scaled by 100 for precision)
(define-constant PH_MIN u650)  ;; 6.5 pH
(define-constant PH_MAX u850)  ;; 8.5 pH
(define-constant TURBIDITY_MAX u500)  ;; 5.0 NTU
(define-constant DISSOLVED_OXYGEN_MIN u600)  ;; 6.0 mg/L
(define-constant TDS_MAX u50000)  ;; 500 mg/L
(define-constant BACTERIA_MAX u0)  ;; 0 CFU/100ml

;; Data Variables
(define-data-var contract-owner principal CONTRACT_OWNER)
(define-data-var total-reports uint u0)
(define-data-var total-authorities uint u0)
(define-data-var total-locations uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Testing authority registry
(define-map testing-authorities
  principal
  {
    authorized: bool,
    registration-date: uint,
    total-reports: uint,
    authority-name: (string-ascii 100),
    last-report-date: uint
  }
)

;; Water quality reports storage
(define-map water-reports
  uint  ;; report-id
  {
    water-source-id: (string-ascii 100),
    location-latitude: int,
    location-longitude: int,
    collection-timestamp: uint,
    ph-level: uint,  ;; scaled by 100
    turbidity: uint,  ;; scaled by 100 (NTU)
    dissolved-oxygen: uint,  ;; scaled by 100 (mg/L)
    total-dissolved-solids: uint,  ;; mg/L
    bacteria-count: uint,  ;; CFU/100ml
    heavy-metals-detected: bool,
    chemical-contaminants: bool,
    testing-authority: principal,
    notes: (string-ascii 500),
    is-urgent: bool,
    safe-status: bool
  }
)

;; Location tracking for water sources
(define-map location-registry
  (string-ascii 100)  ;; water-source-id
  {
    location-name: (string-ascii 200),
    source-type: (string-ascii 50),  ;; river, well, treatment-plant, etc
    latitude: int,
    longitude: int,
    total-reports: uint,
    first-report-date: uint,
    last-report-date: uint,
    last-safe-status: bool
  }
)

;; Mapping of location to report IDs
(define-map location-reports
  { location-id: (string-ascii 100), report-index: uint }
  uint  ;; report-id
)

;; Mapping of authority to their report IDs
(define-map authority-reports
  { authority: principal, report-index: uint }
  uint  ;; report-id
)

;; Urgent alerts tracking
(define-map urgent-alerts
  uint  ;; alert-id
  {
    report-id: uint,
    alert-type: (string-ascii 100),
    severity-level: uint,
    alert-timestamp: uint,
    resolved: bool
  }
)

(define-data-var total-alerts uint u0)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized testing authority
(define-private (is-authorized-authority (authority principal))
  (match (map-get? testing-authorities authority)
    auth-data (get authorized auth-data)
    false
  )
)

;; Validate water quality measurements
(define-private (validate-measurements (ph uint) (turbidity uint) (dissolved-oxygen uint) (tds uint))
  (and
    (> ph u0)
    (< ph u1400)  ;; pH range 0-14
    (< turbidity u100000)  ;; reasonable turbidity limit
    (< dissolved-oxygen u5000)  ;; reasonable DO limit
    (< tds u100000)  ;; reasonable TDS limit
  )
)

;; Calculate safe status based on thresholds
(define-private (calculate-safe-status 
    (ph uint) 
    (turbidity uint) 
    (dissolved-oxygen uint) 
    (tds uint) 
    (bacteria uint)
    (heavy-metals bool)
    (chemicals bool))
  (and
    (>= ph PH_MIN)
    (<= ph PH_MAX)
    (<= turbidity TURBIDITY_MAX)
    (>= dissolved-oxygen DISSOLVED_OXYGEN_MIN)
    (<= tds TDS_MAX)
    (<= bacteria BACTERIA_MAX)
    (not heavy-metals)
    (not chemicals)
  )
)

;; Update authority report count
(define-private (increment-authority-reports (authority principal) (current-height uint))
  (match (map-get? testing-authorities authority)
    auth-data
      (map-set testing-authorities authority
        (merge auth-data {
          total-reports: (+ (get total-reports auth-data) u1),
          last-report-date: current-height
        })
      )
    false
  )
)

;; Public Functions

;; Initialize or update contract owner
(define-public (update-contract-owner (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Authorize a testing authority
(define-public (authorize-testing-authority (authority principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (not (is-authorized-authority authority)) ERR_ALREADY_EXISTS)
    (map-set testing-authorities authority {
      authorized: true,
      registration-date: stacks-block-height,
      total-reports: u0,
      authority-name: name,
      last-report-date: u0
    })
    (var-set total-authorities (+ (var-get total-authorities) u1))
    (ok true)
  )
)

;; Revoke testing authority
(define-public (revoke-testing-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-authorized-authority authority) ERR_NOT_FOUND)
    (match (map-get? testing-authorities authority)
      auth-data
        (begin
          (map-set testing-authorities authority
            (merge auth-data { authorized: false })
          )
          (ok true)
        )
      ERR_NOT_FOUND
    )
  )
)

;; Register a water source location
(define-public (register-water-source 
    (source-id (string-ascii 100))
    (name (string-ascii 200))
    (source-type (string-ascii 50))
    (latitude int)
    (longitude int))
  (begin
    (asserts! (is-authorized-authority tx-sender) ERR_NOT_AUTHORIZED_TESTER)
    (asserts! (is-none (map-get? location-registry source-id)) ERR_ALREADY_EXISTS)
    (map-set location-registry source-id {
      location-name: name,
      source-type: source-type,
      latitude: latitude,
      longitude: longitude,
      total-reports: u0,
      first-report-date: stacks-block-height,
      last-report-date: stacks-block-height,
      last-safe-status: true
    })
    (var-set total-locations (+ (var-get total-locations) u1))
    (ok true)
  )
)

;; Submit a comprehensive water quality report
(define-public (submit-water-report
    (water-source-id (string-ascii 100))
    (latitude int)
    (longitude int)
    (ph-level uint)
    (turbidity uint)
    (dissolved-oxygen uint)
    (total-dissolved-solids uint)
    (bacteria-count uint)
    (heavy-metals-detected bool)
    (chemical-contaminants bool)
    (notes (string-ascii 500))
  )
  (let
    (
      (report-id (+ (var-get total-reports) u1))
      (safe-status (calculate-safe-status ph-level turbidity dissolved-oxygen total-dissolved-solids bacteria-count heavy-metals-detected chemical-contaminants))
      (location-data (map-get? location-registry water-source-id))
    )
    (asserts! (is-authorized-authority tx-sender) ERR_NOT_AUTHORIZED_TESTER)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (validate-measurements ph-level turbidity dissolved-oxygen total-dissolved-solids) ERR_INVALID_MEASUREMENT)
    
    ;; Store the water report
    (map-set water-reports report-id {
      water-source-id: water-source-id,
      location-latitude: latitude,
      location-longitude: longitude,
      collection-timestamp: stacks-block-height,
      ph-level: ph-level,
      turbidity: turbidity,
      dissolved-oxygen: dissolved-oxygen,
      total-dissolved-solids: total-dissolved-solids,
      bacteria-count: bacteria-count,
      heavy-metals-detected: heavy-metals-detected,
      chemical-contaminants: chemical-contaminants,
      testing-authority: tx-sender,
      notes: notes,
      is-urgent: (not safe-status),
      safe-status: safe-status
    })
    
    ;; Update location data if exists
    (match location-data
      loc-info
        (map-set location-registry water-source-id
          (merge loc-info {
            total-reports: (+ (get total-reports loc-info) u1),
            last-report-date: stacks-block-height,
            last-safe-status: safe-status
          })
        )
      ;; Create new location entry if not exists
      (map-set location-registry water-source-id {
        location-name: water-source-id,
        source-type: "unregistered",
        latitude: latitude,
        longitude: longitude,
        total-reports: u1,
        first-report-date: stacks-block-height,
        last-report-date: stacks-block-height,
        last-safe-status: safe-status
      })
    )
    
    ;; Link report to location
    (match location-data
      loc-info
        (map-set location-reports 
          { location-id: water-source-id, report-index: (get total-reports loc-info) }
          report-id
        )
      (map-set location-reports 
        { location-id: water-source-id, report-index: u0 }
        report-id
      )
    )
    
    ;; Link report to authority
    (match (map-get? testing-authorities tx-sender)
      auth-data
        (map-set authority-reports
          { authority: tx-sender, report-index: (get total-reports auth-data) }
          report-id
        )
      false
    )
    
    ;; Update counters
    (var-set total-reports report-id)
    (increment-authority-reports tx-sender stacks-block-height)
    
    (ok report-id)
  )
)

;; Submit an urgent water quality alert
(define-public (submit-urgent-alert
    (report-id uint)
    (alert-type (string-ascii 100))
    (severity-level uint)
  )
  (let
    (
      (alert-id (+ (var-get total-alerts) u1))
      (report (map-get? water-reports report-id))
    )
    (asserts! (is-authorized-authority tx-sender) ERR_NOT_AUTHORIZED_TESTER)
    (asserts! (is-some report) ERR_NOT_FOUND)
    
    (map-set urgent-alerts alert-id {
      report-id: report-id,
      alert-type: alert-type,
      severity-level: severity-level,
      alert-timestamp: stacks-block-height,
      resolved: false
    })
    
    (var-set total-alerts alert-id)
    (ok alert-id)
  )
)

;; Resolve an urgent alert
(define-public (resolve-alert (alert-id uint))
  (begin
    (asserts! (is-authorized-authority tx-sender) ERR_NOT_AUTHORIZED_TESTER)
    (match (map-get? urgent-alerts alert-id)
      alert-data
        (begin
          (map-set urgent-alerts alert-id
            (merge alert-data { resolved: true })
          )
          (ok true)
        )
      ERR_NOT_FOUND
    )
  )
)

;; Pause contract (emergency)
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-only Functions

;; Get specific report by ID
(define-read-only (get-report-by-id (report-id uint))
  (ok (map-get? water-reports report-id))
)

;; Get testing authority information
(define-read-only (get-authority-info (authority principal))
  (ok (map-get? testing-authorities authority))
)

;; Get location information
(define-read-only (get-location-info (location-id (string-ascii 100)))
  (ok (map-get? location-registry location-id))
)

;; Get report ID by location and index
(define-read-only (get-location-report-id (location-id (string-ascii 100)) (report-index uint))
  (ok (map-get? location-reports { location-id: location-id, report-index: report-index }))
)

;; Get report ID by authority and index
(define-read-only (get-authority-report-id (authority principal) (report-index uint))
  (ok (map-get? authority-reports { authority: authority, report-index: report-index }))
)

;; Get alert information
(define-read-only (get-alert-info (alert-id uint))
  (ok (map-get? urgent-alerts alert-id))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-reports: (var-get total-reports),
    total-authorities: (var-get total-authorities),
    total-locations: (var-get total-locations),
    total-alerts: (var-get total-alerts),
    contract-paused: (var-get contract-paused)
  })
)

;; Check if measurements are within safe levels
(define-read-only (verify-safe-levels
    (ph uint)
    (turbidity uint)
    (dissolved-oxygen uint)
    (tds uint)
    (bacteria uint)
  )
  (ok (and
    (>= ph PH_MIN)
    (<= ph PH_MAX)
    (<= turbidity TURBIDITY_MAX)
    (>= dissolved-oxygen DISSOLVED_OXYGEN_MIN)
    (<= tds TDS_MAX)
    (<= bacteria BACTERIA_MAX)
  ))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Check if principal is authorized
(define-read-only (check-authorization (authority principal))
  (ok (is-authorized-authority authority))
)

;; title: water-quality-registry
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

