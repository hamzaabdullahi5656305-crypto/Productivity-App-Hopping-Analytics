;; Perfect System Setup Procrastination Loop
;; Tracks time spent customizing productivity tools vs. actual productive work

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-duration (err u102))
(define-constant err-invalid-tool (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Maximum duration for a single session (24 hours in minutes)
(define-constant max-session-duration u1440)

;; Productivity tool types
(define-constant tool-notion u1)
(define-constant tool-obsidian u2)
(define-constant tool-todoist u3)
(define-constant tool-plain-text u4)
(define-constant tool-other u5)

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var total-setup-time uint u0)
(define-data-var total-productive-time uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; User setup statistics
(define-map user-stats
  principal
  {
    total-setup-sessions: uint,
    total-setup-minutes: uint,
    total-productive-minutes: uint,
    last-session-timestamp: uint,
    current-tool: uint,
    tool-switches: uint,
    weekend-setup-count: uint,
    procrastination-score: uint
  }
)

;; Individual setup sessions
(define-map setup-sessions
  { user: principal, session-id: uint }
  {
    tool-type: uint,
    duration-minutes: uint,
    timestamp: uint,
    is-weekend: bool,
    customization-type: (string-ascii 50),
    notes: (string-ascii 200)
  }
)

;; User session counters
(define-map user-session-count
  principal
  uint
)

;; Tool popularity tracking
(define-map tool-usage-count
  uint
  uint
)

;; Read-only functions

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

;; Get specific setup session
(define-read-only (get-setup-session (user principal) (session-id uint))
  (ok (map-get? setup-sessions { user: user, session-id: session-id }))
)

;; Get user's total sessions
(define-read-only (get-user-session-count (user principal))
  (ok (default-to u0 (map-get? user-session-count user)))
)

;; Get tool usage count
(define-read-only (get-tool-usage (tool-type uint))
  (ok (default-to u0 (map-get? tool-usage-count tool-type)))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    total-setup-time: (var-get total-setup-time),
    total-productive-time: (var-get total-productive-time),
    is-paused: (var-get contract-paused)
  })
)

;; Helper function to get minimum of two values
(define-private (min-val (a uint) (b uint))
  (if (<= a b) a b)
)

;; Calculate procrastination score for a user
(define-read-only (calculate-procrastination-score (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-stats user) err-not-found))
      (setup-time (get total-setup-minutes stats))
      (productive-time (get total-productive-minutes stats))
      (weekend-sessions (get weekend-setup-count stats))
      (tool-switches (get tool-switches stats))
    )
    (if (is-eq productive-time u0)
      (ok u100) ;; Maximum procrastination if no productive time
      (ok (+ 
        ;; Base score from time ratio (0-40 points)
        (/ (* (min-val setup-time (* productive-time u2)) u40) (+ productive-time u1))
        ;; Weekend setup penalty (0-30 points)
        (min-val (* weekend-sessions u5) u30)
        ;; Tool switching penalty (0-30 points)
        (min-val (* tool-switches u3) u30)
      ))
    )
  )
)

;; Get setup efficiency ratio (productive time / setup time)
(define-read-only (get-efficiency-ratio (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-stats user) err-not-found))
      (setup-time (get total-setup-minutes stats))
      (productive-time (get total-productive-minutes stats))
    )
    (if (is-eq setup-time u0)
      (ok u0)
      (ok (/ (* productive-time u100) setup-time))
    )
  )
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Public functions

;; Record a new setup session
(define-public (record-setup-session 
  (tool-type uint) 
  (duration-minutes uint) 
  (is-weekend bool)
  (customization-type (string-ascii 50))
  (notes (string-ascii 200))
)
  (let
    (
      (user tx-sender)
      (session-count (default-to u0 (map-get? user-session-count user)))
      (new-session-id (+ session-count u1))
      (current-stats (default-to 
        {
          total-setup-sessions: u0,
          total-setup-minutes: u0,
          total-productive-minutes: u0,
          last-session-timestamp: u0,
          current-tool: u0,
          tool-switches: u0,
          weekend-setup-count: u0,
          procrastination-score: u0
        }
        (map-get? user-stats user)
      ))
      (tool-changed (not (is-eq (get current-tool current-stats) tool-type)))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> duration-minutes u0) err-invalid-duration)
    (asserts! (<= duration-minutes max-session-duration) err-invalid-duration)
    (asserts! (and (>= tool-type u1) (<= tool-type u5)) err-invalid-tool)
    
    ;; Store session details
    (map-set setup-sessions
      { user: user, session-id: new-session-id }
      {
        tool-type: tool-type,
        duration-minutes: duration-minutes,
        timestamp: stacks-block-height,
        is-weekend: is-weekend,
        customization-type: customization-type,
        notes: notes
      }
    )
    
    ;; Update user session count
    (map-set user-session-count user new-session-id)
    
    ;; Update user stats
    (map-set user-stats user
      (merge current-stats {
        total-setup-sessions: (+ (get total-setup-sessions current-stats) u1),
        total-setup-minutes: (+ (get total-setup-minutes current-stats) duration-minutes),
        last-session-timestamp: stacks-block-height,
        current-tool: tool-type,
        tool-switches: (if tool-changed (+ (get tool-switches current-stats) u1) (get tool-switches current-stats)),
        weekend-setup-count: (if is-weekend (+ (get weekend-setup-count current-stats) u1) (get weekend-setup-count current-stats))
      })
    )
    
    ;; Update tool usage count
    (map-set tool-usage-count tool-type 
      (+ (default-to u0 (map-get? tool-usage-count tool-type)) u1)
    )
    
    ;; Update global stats
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (var-set total-setup-time (+ (var-get total-setup-time) duration-minutes))
    
    (ok new-session-id)
  )
)

;; Record productive work time
(define-public (record-productive-time (duration-minutes uint))
  (let
    (
      (user tx-sender)
      (current-stats (unwrap! (map-get? user-stats user) err-not-found))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> duration-minutes u0) err-invalid-duration)
    (asserts! (<= duration-minutes max-session-duration) err-invalid-duration)
    
    ;; Update user stats
    (map-set user-stats user
      (merge current-stats {
        total-productive-minutes: (+ (get total-productive-minutes current-stats) duration-minutes)
      })
    )
    
    ;; Update global productive time
    (var-set total-productive-time (+ (var-get total-productive-time) duration-minutes))
    
    (ok true)
  )
)

;; Initialize user account
(define-public (initialize-user)
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-none (map-get? user-stats user)) err-already-exists)
    
    (map-set user-stats user
      {
        total-setup-sessions: u0,
        total-setup-minutes: u0,
        total-productive-minutes: u0,
        last-session-timestamp: u0,
        current-tool: u0,
        tool-switches: u0,
        weekend-setup-count: u0,
        procrastination-score: u0
      }
    )
    
    (ok true)
  )
)

;; Admin function to pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin function to resume contract
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: perfect-system-setup-procrastination-loop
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


