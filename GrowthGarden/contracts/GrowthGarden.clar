;; GrowthGarden - Organic Wealth Cultivation Protocol
;; A smart contract for nurturing financial growth through patient cultivation

;; Constants
(define-constant garden-keeper tx-sender)
(define-constant err-keeper-only (err u100))
(define-constant err-plot-not-found (err u101))
(define-constant err-plot-occupied (err u102))
(define-constant err-insufficient-harvest (err u103))
(define-constant err-invalid-parameters (err u104))
(define-constant err-plot-dormant (err u105))
(define-constant err-access-denied (err u106))

;; Data Variables
(define-data-var total-plots-cultivated uint u0)
(define-data-var early-harvest-penalty uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map garden-plots
  { gardener: principal }
  {
    plot-name: (string-ascii 50),
    harvest-goal: uint,
    seeds-planted: uint,
    watering-amount: uint,
    watering-frequency-blocks: uint, ;; blocks between regular watering
    last-watered-block: uint,
    plot-established-block: uint,
    plot-fertile: bool,
    compound-nutrients: bool
  }
)

(define-map gardener-statistics
  { gardener: principal }
  { 
    lifetime-planting: uint,
    lifetime-harvesting: uint,
    bonus-nutrients: uint
  }
)

(define-map cultivation-diary
  { gardener: principal, entry-number: uint }
  {
    entry-value: uint,
    block-recorded: uint,
    activity-kind: (string-ascii 20) ;; "planting", "watering", "fertilizer"
  }
)

(define-map gardener-entry-tracker
  { gardener: principal }
  { total-entries: uint }
)

;; Read-only functions
(define-read-only (inspect-garden-plot (gardener principal))
  (map-get? garden-plots { gardener: gardener })
)

(define-read-only (view-gardener-stats (gardener principal))
  (default-to 
    { lifetime-planting: u0, lifetime-harvesting: u0, bonus-nutrients: u0 }
    (map-get? gardener-statistics { gardener: gardener })
  )
)

(define-read-only (read-diary-entry (gardener principal) (entry-number uint))
  (map-get? cultivation-diary { gardener: gardener, entry-number: entry-number })
)

(define-read-only (check-harvest-penalty)
  (var-get early-harvest-penalty)
)

(define-read-only (assess-growth-progress (gardener principal))
  (let (
    (plot (unwrap! (inspect-garden-plot gardener) (err err-plot-not-found)))
  )
    (ok {
      maturity-percentage: (/ (* (get seeds-planted plot) u10000) (get harvest-goal plot)),
      growth-remaining: (- (get harvest-goal plot) (get seeds-planted plot))
    })
  )
)

(define-read-only (count-diary-entries (gardener principal))
  (default-to 
    { total-entries: u0 }
    (map-get? gardener-entry-tracker { gardener: gardener })
  )
)

(define-read-only (check-season-height)
  stacks-block-height
)

;; Public functions
(define-public (establish-garden-plot 
  (plot-name (string-ascii 50))
  (harvest-goal uint)
  (watering-amount uint)
  (watering-frequency-blocks uint)
  (compound-nutrients bool)
)
  (let (
    (existing-plot (inspect-garden-plot tx-sender))
    (establishment-block stacks-block-height)
  )
    (asserts! (is-none existing-plot) err-plot-occupied)
    (asserts! (> harvest-goal u0) err-invalid-parameters)
    
    (map-set garden-plots
      { gardener: tx-sender }
      {
        plot-name: plot-name,
        harvest-goal: harvest-goal,
        seeds-planted: u0,
        watering-amount: watering-amount,
        watering-frequency-blocks: watering-frequency-blocks,
        last-watered-block: establishment-block,
        plot-established-block: establishment-block,
        plot-fertile: true,
        compound-nutrients: compound-nutrients
      }
    )
    
    (var-set total-plots-cultivated (+ (var-get total-plots-cultivated) u1))
    (ok true)
  )
)

(define-public (plant-seeds (seed-amount uint))
  (let (
    (plot (unwrap! (inspect-garden-plot tx-sender) err-plot-not-found))
    (stats (view-gardener-stats tx-sender))
    (entry-id (get total-entries (count-diary-entries tx-sender)))
    (current-season stacks-block-height)
  )
    (asserts! (> seed-amount u0) err-invalid-parameters)
    (asserts! (get plot-fertile plot) err-plot-dormant)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? seed-amount tx-sender (as-contract tx-sender)))
    
    ;; Update garden plot
    (map-set garden-plots
      { gardener: tx-sender }
      (merge plot {
        seeds-planted: (+ (get seeds-planted plot) seed-amount),
        last-watered-block: current-season
      })
    )
    
    ;; Update gardener statistics
    (map-set gardener-statistics
      { gardener: tx-sender }
      (merge stats {
        lifetime-planting: (+ (get lifetime-planting stats) seed-amount)
      })
    )
    
    ;; Record in cultivation diary
    (map-set cultivation-diary
      { gardener: tx-sender, entry-number: entry-id }
      {
        entry-value: seed-amount,
        block-recorded: current-season,
        activity-kind: "planting"
      }
    )
    
    ;; Increment entry tracker
    (map-set gardener-entry-tracker
      { gardener: tx-sender }
      { total-entries: (+ entry-id u1) }
    )
    
    (ok true)
  )
)

(define-public (harvest-crops (harvest-amount uint))
  (let (
    (plot (unwrap! (inspect-garden-plot tx-sender) err-plot-not-found))
    (stats (view-gardener-stats tx-sender))
    (penalty-amount (/ (* harvest-amount (var-get early-harvest-penalty)) u10000))
    (net-harvest (- harvest-amount penalty-amount))
  )
    (asserts! (> harvest-amount u0) err-invalid-parameters)
    (asserts! (>= (get seeds-planted plot) harvest-amount) err-insufficient-harvest)
    
    ;; Transfer STX from contract to gardener (minus penalty)
    (try! (as-contract (stx-transfer? net-harvest tx-sender tx-sender)))
    
    ;; Update garden plot
    (map-set garden-plots
      { gardener: tx-sender }
      (merge plot {
        seeds-planted: (- (get seeds-planted plot) harvest-amount)
      })
    )
    
    ;; Update gardener statistics
    (map-set gardener-statistics
      { gardener: tx-sender }
      (merge stats {
        lifetime-harvesting: (+ (get lifetime-harvesting stats) harvest-amount)
      })
    )
    
    (ok net-harvest)
  )
)

(define-public (adjust-harvest-goal (new-goal uint))
  (let (
    (plot (unwrap! (inspect-garden-plot tx-sender) err-plot-not-found))
  )
    (asserts! (> new-goal u0) err-invalid-parameters)
    
    (map-set garden-plots
      { gardener: tx-sender }
      (merge plot { harvest-goal: new-goal })
    )
    (ok true)
  )
)

(define-public (toggle-plot-fertility)
  (let (
    (plot (unwrap! (inspect-garden-plot tx-sender) err-plot-not-found))
  )
    (map-set garden-plots
      { gardener: tx-sender }
      (merge plot { plot-fertile: (not (get plot-fertile plot)) })
    )
    (ok (not (get plot-fertile plot)))
  )
)

(define-public (apply-fertilizer-bonus (beneficiary principal) (fertilizer-amount uint))
  (let (
    (plot (unwrap! (inspect-garden-plot beneficiary) err-plot-not-found))
    (stats (view-gardener-stats beneficiary))
    (entry-id (get total-entries (count-diary-entries beneficiary)))
    (current-season stacks-block-height)
  )
    (asserts! (is-eq tx-sender garden-keeper) err-keeper-only)
    (asserts! (> fertilizer-amount u0) err-invalid-parameters)
    
    ;; Update garden plot
    (map-set garden-plots
      { gardener: beneficiary }
      (merge plot {
        seeds-planted: (+ (get seeds-planted plot) fertilizer-amount)
      })
    )
    
    ;; Update gardener statistics with nutrients
    (map-set gardener-statistics
      { gardener: beneficiary }
      (merge stats {
        bonus-nutrients: (+ (get bonus-nutrients stats) fertilizer-amount)
      })
    )
    
    ;; Record as fertilizer application
    (map-set cultivation-diary
      { gardener: beneficiary, entry-number: entry-id }
      {
        entry-value: fertilizer-amount,
        block-recorded: current-season,
        activity-kind: "fertilizer"
      }
    )
    
    (map-set gardener-entry-tracker
      { gardener: beneficiary }
      { total-entries: (+ entry-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (modify-harvest-penalty (new-penalty uint))
  (begin
    (asserts! (is-eq tx-sender garden-keeper) err-keeper-only)
    (asserts! (<= new-penalty u1000) err-invalid-parameters) ;; Max 10%
    (var-set early-harvest-penalty new-penalty)
    (ok true)
  )
)