;; UrbanRun - Digital Running Community Platform
;; A blockchain-based platform for running routes, workout logs,
;; and runner community rewards

;; Contract constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))

;; Token constants
(define-constant token-name "UrbanRun Pace Token")
(define-constant token-symbol "UPT")
(define-constant token-decimals u6)
(define-constant token-max-supply u49000000000) ;; 49k tokens with 6 decimals

;; Reward amounts (in micro-tokens)
(define-constant reward-run u2300000) ;; 2.3 UPT
(define-constant reward-route u3000000) ;; 3.0 UPT
(define-constant reward-milestone u8700000) ;; 8.7 UPT

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var next-route-id uint u1)
(define-data-var next-run-id uint u1)

;; Token balances
(define-map token-balances principal uint)

;; Runner profiles
(define-map runner-profiles
  principal
  {
    username: (string-ascii 24),
    run-style: (string-ascii 12), ;; "distance", "speed", "trail", "urban", "casual"
    runs-completed: uint,
    routes-mapped: uint,
    total-distance: uint, ;; meters
    best-pace: uint, ;; seconds per km
    join-date: uint
  }
)

;; Running routes
(define-map running-routes
  uint
  {
    route-name: (string-ascii 16),
    start-point: (string-ascii 16),
    terrain-type: (string-ascii 10), ;; "road", "trail", "track", "mixed"
    distance: uint, ;; meters
    elevation: uint, ;; meters gained
    traffic-level: (string-ascii 6), ;; "low", "medium", "high"
    mapper: principal,
    run-count: uint,
    average-pace: uint ;; seconds per km
  }
)

;; Run logs
(define-map run-logs
  uint
  {
    route-id: uint,
    runner: principal,
    actual-distance: uint, ;; meters
    run-time: uint, ;; seconds
    heart-rate: uint, ;; average BPM
    weather: (string-ascii 8), ;; "sunny", "cloudy", "rainy", "windy"
    effort-level: uint, ;; 1-5
    run-notes: (string-ascii 50),
    run-date: uint,
    completed: bool
  }
)

;; Route reviews
(define-map route-reviews
  { route-id: uint, reviewer: principal }
  {
    rating: uint, ;; 1-10
    review-text: (string-ascii 50),
    surface-quality: (string-ascii 6), ;; "smooth", "rough", "mixed"
    review-date: uint,
    solid-votes: uint
  }
)

;; Runner milestones
(define-map runner-milestones
  { runner: principal, milestone: (string-ascii 12) }
  {
    achievement-date: uint,
    run-count: uint
  }
)

;; Helper function to get or create profile
(define-private (get-or-create-profile (runner principal))
  (match (map-get? runner-profiles runner)
    profile profile
    {
      username: "",
      run-style: "casual",
      runs-completed: u0,
      routes-mapped: u0,
      total-distance: u0,
      best-pace: u600, ;; 10 min/km starting pace
      join-date: stacks-block-height
    }
  )
)

;; Token functions
(define-read-only (get-name)
  (ok token-name)
)

(define-read-only (get-symbol)
  (ok token-symbol)
)

(define-read-only (get-decimals)
  (ok token-decimals)
)

(define-read-only (get-balance (user principal))
  (ok (default-to u0 (map-get? token-balances user)))
)

(define-private (mint-tokens (recipient principal) (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? token-balances recipient)))
    (new-balance (+ current-balance amount))
    (new-total-supply (+ (var-get total-supply) amount))
  )
    (asserts! (<= new-total-supply token-max-supply) err-invalid-input)
    (map-set token-balances recipient new-balance)
    (var-set total-supply new-total-supply)
    (ok amount)
  )
)

;; Add running route
(define-public (add-running-route (route-name (string-ascii 16)) (start-point (string-ascii 16)) (terrain-type (string-ascii 10)) (distance uint) (elevation uint) (traffic-level (string-ascii 6)))
  (let (
    (route-id (var-get next-route-id))
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len route-name) u0) err-invalid-input)
    (asserts! (> (len start-point) u0) err-invalid-input)
    (asserts! (>= distance u500) err-invalid-input)
    
    (map-set running-routes route-id {
      route-name: route-name,
      start-point: start-point,
      terrain-type: terrain-type,
      distance: distance,
      elevation: elevation,
      traffic-level: traffic-level,
      mapper: tx-sender,
      run-count: u0,
      average-pace: u0
    })
    
    ;; Update profile
    (map-set runner-profiles tx-sender
      (merge profile {routes-mapped: (+ (get routes-mapped profile) u1)})
    )
    
    ;; Award route mapping tokens
    (try! (mint-tokens tx-sender reward-route))
    
    (var-set next-route-id (+ route-id u1))
    (print {action: "running-route-added", route-id: route-id, mapper: tx-sender})
    (ok route-id)
  )
)

;; Log run session
(define-public (log-run (route-id uint) (actual-distance uint) (run-time uint) (heart-rate uint) (weather (string-ascii 8)) (effort-level uint) (run-notes (string-ascii 50)) (completed bool))
  (let (
    (run-id (var-get next-run-id))
    (route (unwrap! (map-get? running-routes route-id) err-not-found))
    (profile (get-or-create-profile tx-sender))
    (pace (/ (* run-time u1000) actual-distance)) ;; seconds per km
  )
    (asserts! (> actual-distance u0) err-invalid-input)
    (asserts! (> run-time u0) err-invalid-input)
    (asserts! (and (>= effort-level u1) (<= effort-level u5)) err-invalid-input)
    
    (map-set run-logs run-id {
      route-id: route-id,
      runner: tx-sender,
      actual-distance: actual-distance,
      run-time: run-time,
      heart-rate: heart-rate,
      weather: weather,
      effort-level: effort-level,
      run-notes: run-notes,
      run-date: stacks-block-height,
      completed: completed
    })
    
    ;; Update route stats if completed
    (if completed
      (let (
        (new-run-count (+ (get run-count route) u1))
        (total-pace-time (+ (* (get average-pace route) (get run-count route)) pace))
        (new-avg-pace (/ total-pace-time new-run-count))
      )
        (map-set running-routes route-id
          (merge route {
            run-count: new-run-count,
            average-pace: new-avg-pace
          })
        )
        true
      )
      true
    )
    
    ;; Update profile if completed
    (if completed
      (begin
        (let (
          (new-best-pace (if (< pace (get best-pace profile)) pace (get best-pace profile)))
        )
          (map-set runner-profiles tx-sender
            (merge profile {
              runs-completed: (+ (get runs-completed profile) u1),
              total-distance: (+ (get total-distance profile) actual-distance),
              best-pace: new-best-pace
            })
          )
        )
        (try! (mint-tokens tx-sender reward-run))
        true
      )
      (begin
        (try! (mint-tokens tx-sender (/ reward-run u4)))
        true
      )
    )
    
    (var-set next-run-id (+ run-id u1))
    (print {action: "run-logged", run-id: run-id, route-id: route-id})
    (ok run-id)
  )
)

;; Write route review
(define-public (write-review (route-id uint) (rating uint) (review-text (string-ascii 50)) (surface-quality (string-ascii 6)))
  (let (
    (route (unwrap! (map-get? running-routes route-id) err-not-found))
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (and (>= rating u1) (<= rating u10)) err-invalid-input)
    (asserts! (> (len review-text) u0) err-invalid-input)
    (asserts! (is-none (map-get? route-reviews {route-id: route-id, reviewer: tx-sender})) err-already-exists)
    
    (map-set route-reviews {route-id: route-id, reviewer: tx-sender} {
      rating: rating,
      review-text: review-text,
      surface-quality: surface-quality,
      review-date: stacks-block-height,
      solid-votes: u0
    })
    
    (print {action: "review-written", route-id: route-id, reviewer: tx-sender})
    (ok true)
  )
)

;; Vote review solid
(define-public (vote-solid (route-id uint) (reviewer principal))
  (let (
    (review (unwrap! (map-get? route-reviews {route-id: route-id, reviewer: reviewer}) err-not-found))
  )
    (asserts! (not (is-eq tx-sender reviewer)) err-unauthorized)
    
    (map-set route-reviews {route-id: route-id, reviewer: reviewer}
      (merge review {solid-votes: (+ (get solid-votes review) u1)})
    )
    
    (print {action: "review-voted-solid", route-id: route-id, reviewer: reviewer})
    (ok true)
  )
)

;; Update run style
(define-public (update-run-style (new-run-style (string-ascii 12)))
  (let (
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len new-run-style) u0) err-invalid-input)
    
    (map-set runner-profiles tx-sender (merge profile {run-style: new-run-style}))
    
    (print {action: "run-style-updated", runner: tx-sender, style: new-run-style})
    (ok true)
  )
)

;; Claim milestone
(define-public (claim-milestone (milestone (string-ascii 12)))
  (let (
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (is-none (map-get? runner-milestones {runner: tx-sender, milestone: milestone})) err-already-exists)
    
    ;; Check milestone requirements
    (let (
      (milestone-met
        (if (is-eq milestone "runner-90") (>= (get runs-completed profile) u90)
        (if (is-eq milestone "mapper-17") (>= (get routes-mapped profile) u17)
        false)))
    )
      (asserts! milestone-met err-unauthorized)
      
      ;; Record milestone
      (map-set runner-milestones {runner: tx-sender, milestone: milestone} {
        achievement-date: stacks-block-height,
        run-count: (get runs-completed profile)
      })
      
      ;; Award milestone tokens
      (try! (mint-tokens tx-sender reward-milestone))
      
      (print {action: "milestone-claimed", runner: tx-sender, milestone: milestone})
      (ok true)
    )
  )
)

;; Update username
(define-public (update-username (new-username (string-ascii 24)))
  (let (
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len new-username) u0) err-invalid-input)
    (map-set runner-profiles tx-sender (merge profile {username: new-username}))
    (print {action: "username-updated", runner: tx-sender})
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-runner-profile (runner principal))
  (map-get? runner-profiles runner)
)

(define-read-only (get-running-route (route-id uint))
  (map-get? running-routes route-id)
)

(define-read-only (get-run-log (run-id uint))
  (map-get? run-logs run-id)
)

(define-read-only (get-route-review (route-id uint) (reviewer principal))
  (map-get? route-reviews {route-id: route-id, reviewer: reviewer})
)

(define-read-only (get-milestone (runner principal) (milestone (string-ascii 12)))
  (map-get? runner-milestones {runner: runner, milestone: milestone})
) 