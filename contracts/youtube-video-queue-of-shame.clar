;; YouTube Video Queue of Shame
;; Monitors Watch Later playlist growth vs. actual viewing rate

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-video-exists (err u203))
(define-constant err-video-not-found (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-already-watched (err u206))

;; Maximum video duration in minutes (10 hours)
(define-constant max-video-duration u600)

;; Video categories
(define-constant category-tutorial u1)
(define-constant category-productivity u2)
(define-constant category-entertainment u3)
(define-constant category-educational u4)
(define-constant category-other u5)

;; Shame score thresholds
(define-constant shame-threshold-low u25)
(define-constant shame-threshold-medium u50)
(define-constant shame-threshold-high u75)

;; Data Variables
(define-data-var total-videos-added uint u0)
(define-data-var total-videos-watched uint u0)
(define-data-var total-queue-time-minutes uint u0)
(define-data-var total-watched-time-minutes uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; User queue statistics
(define-map user-queue-stats
  principal
  {
    videos-added: uint,
    videos-watched: uint,
    current-queue-size: uint,
    total-queue-time: uint,
    total-watched-time: uint,
    longest-unwatched-age: uint,
    last-add-timestamp: uint,
    last-watch-timestamp: uint,
    shame-score: uint,
    watch-rate-percentage: uint
  }
)

;; Individual video entries
(define-map video-queue
  { user: principal, video-id: uint }
  {
    title: (string-ascii 100),
    category: uint,
    duration-minutes: uint,
    added-timestamp: uint,
    watched: bool,
    watched-timestamp: uint,
    priority: uint,
    tags: (string-ascii 100)
  }
)

;; User video ID counter
(define-map user-video-count
  principal
  uint
)

;; Category statistics
(define-map category-stats
  uint
  {
    total-added: uint,
    total-watched: uint
  }
)

;; Daily activity tracking
(define-map daily-activity
  { user: principal, day: uint }
  {
    videos-added: uint,
    videos-watched: uint,
    minutes-added: uint,
    minutes-watched: uint
  }
)

;; Read-only functions

;; Helper function to get minimum of two values
(define-private (min-val (a uint) (b uint))
  (if (<= a b) a b)
)

;; Get user queue statistics
(define-read-only (get-user-queue-stats (user principal))
  (ok (map-get? user-queue-stats user))
)

;; Get specific video details
(define-read-only (get-video-details (user principal) (video-id uint))
  (ok (map-get? video-queue { user: user, video-id: video-id }))
)

;; Get user's video count
(define-read-only (get-user-video-count (user principal))
  (ok (default-to u0 (map-get? user-video-count user)))
)

;; Get category statistics
(define-read-only (get-category-stats (category uint))
  (ok (map-get? category-stats category))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-added: (var-get total-videos-added),
    total-watched: (var-get total-videos-watched),
    total-queue-time: (var-get total-queue-time-minutes),
    total-watched-time: (var-get total-watched-time-minutes),
    is-active: (var-get contract-active)
  })
)

;; Get daily activity
(define-read-only (get-daily-activity (user principal) (day uint))
  (ok (map-get? daily-activity { user: user, day: day }))
)

;; Calculate shame score for user
(define-read-only (calculate-shame-score (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-queue-stats user) err-not-found))
      (queue-size (get current-queue-size stats))
      (videos-added (get videos-added stats))
      (videos-watched (get videos-watched stats))
      (longest-age (get longest-unwatched-age stats))
    )
    (if (is-eq videos-added u0)
      (ok u0)
      (ok (+ 
        ;; Queue size component (0-35 points)
        (min-val (/ (* queue-size u35) u100) u35)
        ;; Watch rate component (0-35 points)
        (if (is-eq videos-watched u0)
          u35
          (min-val (/ (* (- videos-added videos-watched) u35) videos-added) u35)
        )
        ;; Age component (0-30 points)
        (min-val (/ (* longest-age u30) u1000) u30)
      ))
    )
  )
)

;; Get watch rate percentage
(define-read-only (get-watch-rate (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-queue-stats user) err-not-found))
      (videos-added (get videos-added stats))
      (videos-watched (get videos-watched stats))
    )
    (if (is-eq videos-added u0)
      (ok u0)
      (ok (/ (* videos-watched u100) videos-added))
    )
  )
)

;; Get shame level description
(define-read-only (get-shame-level (user principal))
  (let
    (
      (score (unwrap! (calculate-shame-score user) err-not-found))
    )
    (if (< score shame-threshold-low)
      (ok "low")
      (if (< score shame-threshold-medium)
        (ok "medium")
        (if (< score shame-threshold-high)
          (ok "high")
          (ok "critical")
        )
      )
    )
  )
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Public functions

;; Add video to queue
(define-public (add-to-queue 
  (title (string-ascii 100))
  (category uint)
  (duration-minutes uint)
  (priority uint)
  (tags (string-ascii 100))
)
  (let
    (
      (user tx-sender)
      (video-count (default-to u0 (map-get? user-video-count user)))
      (new-video-id (+ video-count u1))
      (current-stats (default-to
        {
          videos-added: u0,
          videos-watched: u0,
          current-queue-size: u0,
          total-queue-time: u0,
          total-watched-time: u0,
          longest-unwatched-age: u0,
          last-add-timestamp: u0,
          last-watch-timestamp: u0,
          shame-score: u0,
          watch-rate-percentage: u0
        }
        (map-get? user-queue-stats user)
      ))
      (current-day (/ stacks-block-height u144)) ;; Approximate blocks per day
      (current-day-stats (default-to
        { videos-added: u0, videos-watched: u0, minutes-added: u0, minutes-watched: u0 }
        (map-get? daily-activity { user: user, day: current-day })
      ))
      (current-category-stats (default-to
        { total-added: u0, total-watched: u0 }
        (map-get? category-stats category)
      ))
    )
    ;; Validations
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (> duration-minutes u0) err-invalid-input)
    (asserts! (<= duration-minutes max-video-duration) err-invalid-input)
    (asserts! (and (>= category u1) (<= category u5)) err-invalid-input)
    (asserts! (<= priority u5) err-invalid-input)
    
    ;; Store video details
    (map-set video-queue
      { user: user, video-id: new-video-id }
      {
        title: title,
        category: category,
        duration-minutes: duration-minutes,
        added-timestamp: stacks-block-height,
        watched: false,
        watched-timestamp: u0,
        priority: priority,
        tags: tags
      }
    )
    
    ;; Update user video count
    (map-set user-video-count user new-video-id)
    
    ;; Update user stats
    (map-set user-queue-stats user
      (merge current-stats {
        videos-added: (+ (get videos-added current-stats) u1),
        current-queue-size: (+ (get current-queue-size current-stats) u1),
        total-queue-time: (+ (get total-queue-time current-stats) duration-minutes),
        last-add-timestamp: stacks-block-height
      })
    )
    
    ;; Update daily activity
    (map-set daily-activity
      { user: user, day: current-day }
      (merge current-day-stats {
        videos-added: (+ (get videos-added current-day-stats) u1),
        minutes-added: (+ (get minutes-added current-day-stats) duration-minutes)
      })
    )
    
    ;; Update category stats
    (map-set category-stats category
      (merge current-category-stats {
        total-added: (+ (get total-added current-category-stats) u1)
      })
    )
    
    ;; Update global stats
    (var-set total-videos-added (+ (var-get total-videos-added) u1))
    (var-set total-queue-time-minutes (+ (var-get total-queue-time-minutes) duration-minutes))
    
    (ok new-video-id)
  )
)

;; Mark video as watched
(define-public (mark-as-watched (video-id uint))
  (let
    (
      (user tx-sender)
      (video (unwrap! (map-get? video-queue { user: user, video-id: video-id }) err-video-not-found))
      (current-stats (unwrap! (map-get? user-queue-stats user) err-not-found))
      (current-day (/ stacks-block-height u144))
      (current-day-stats (default-to
        { videos-added: u0, videos-watched: u0, minutes-added: u0, minutes-watched: u0 }
        (map-get? daily-activity { user: user, day: current-day })
      ))
      (video-category (get category video))
      (video-duration (get duration-minutes video))
      (current-category-stats (unwrap! (map-get? category-stats video-category) err-not-found))
    )
    ;; Validations
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (not (get watched video)) err-already-watched)
    
    ;; Update video status
    (map-set video-queue
      { user: user, video-id: video-id }
      (merge video {
        watched: true,
        watched-timestamp: stacks-block-height
      })
    )
    
    ;; Update user stats
    (map-set user-queue-stats user
      (merge current-stats {
        videos-watched: (+ (get videos-watched current-stats) u1),
        current-queue-size: (- (get current-queue-size current-stats) u1),
        total-watched-time: (+ (get total-watched-time current-stats) video-duration),
        last-watch-timestamp: stacks-block-height
      })
    )
    
    ;; Update daily activity
    (map-set daily-activity
      { user: user, day: current-day }
      (merge current-day-stats {
        videos-watched: (+ (get videos-watched current-day-stats) u1),
        minutes-watched: (+ (get minutes-watched current-day-stats) video-duration)
      })
    )
    
    ;; Update category stats
    (map-set category-stats video-category
      (merge current-category-stats {
        total-watched: (+ (get total-watched current-category-stats) u1)
      })
    )
    
    ;; Update global stats
    (var-set total-videos-watched (+ (var-get total-videos-watched) u1))
    (var-set total-watched-time-minutes (+ (var-get total-watched-time-minutes) video-duration))
    
    (ok true)
  )
)

;; Initialize user account
(define-public (initialize-user-queue)
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-none (map-get? user-queue-stats user)) err-video-exists)
    
    (map-set user-queue-stats user
      {
        videos-added: u0,
        videos-watched: u0,
        current-queue-size: u0,
        total-queue-time: u0,
        total-watched-time: u0,
        longest-unwatched-age: u0,
        last-add-timestamp: u0,
        last-watch-timestamp: u0,
        shame-score: u0,
        watch-rate-percentage: u0
      }
    )
    
    (ok true)
  )
)

;; Remove video from queue (without watching)
(define-public (remove-from-queue (video-id uint))
  (let
    (
      (user tx-sender)
      (video (unwrap! (map-get? video-queue { user: user, video-id: video-id }) err-video-not-found))
      (current-stats (unwrap! (map-get? user-queue-stats user) err-not-found))
    )
    ;; Validations
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (not (get watched video)) err-already-watched)
    
    ;; Update user stats
    (map-set user-queue-stats user
      (merge current-stats {
        current-queue-size: (- (get current-queue-size current-stats) u1)
      })
    )
    
    ;; Delete video entry
    (map-delete video-queue { user: user, video-id: video-id })
    
    (ok true)
  )
)

;; Admin function to deactivate contract
(define-public (deactivate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active false)
    (ok true)
  )
)

;; Admin function to activate contract
(define-public (activate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active true)
    (ok true)
  )
)

;; title: youtube-video-queue-of-shame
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


