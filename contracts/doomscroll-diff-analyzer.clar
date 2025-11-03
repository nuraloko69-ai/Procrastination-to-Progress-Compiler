;; Doomscroll Diff Analyzer Contract
;; Diffs consumed content and emits summarized insights with citations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var total-content-tracked uint u0)
(define-data-var total-insights-generated uint u0)
(define-data-var total-sessions uint u0)

;; Data Maps

;; Track content consumption events
(define-map content-events
  { user: principal, session-id: uint }
  {
    content-hash: (string-ascii 64),
    content-type: (string-ascii 20),
    timestamp: uint,
    duration: uint,
    source-url: (string-ascii 256),
    category: (string-ascii 50)
  }
)

;; Store user sessions
(define-map user-sessions
  { user: principal, session-id: uint }
  {
    start-time: uint,
    end-time: uint,
    total-items: uint,
    session-active: bool
  }
)

;; Track insights generated from analysis
(define-map insights
  { user: principal, insight-id: uint }
  {
    summary: (string-ascii 500),
    citations: (list 10 (string-ascii 256)),
    confidence-score: uint,
    timestamp: uint,
    category: (string-ascii 50)
  }
)

;; User statistics
(define-map user-stats
  principal
  {
    total-content: uint,
    total-sessions: uint,
    total-insights: uint,
    last-active: uint,
    total-time-spent: uint
  }
)

;; Session counters per user
(define-map user-session-counter principal uint)
(define-map user-insight-counter principal uint)

;; Read-only functions

(define-read-only (get-content-event (user principal) (session-id uint))
  (ok (map-get? content-events { user: user, session-id: session-id }))
)

(define-read-only (get-user-session (user principal) (session-id uint))
  (ok (map-get? user-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-insight (user principal) (insight-id uint))
  (ok (map-get? insights { user: user, insight-id: insight-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

(define-read-only (get-total-content-tracked)
  (ok (var-get total-content-tracked))
)

(define-read-only (get-total-insights-generated)
  (ok (var-get total-insights-generated))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

(define-read-only (get-user-session-count (user principal))
  (ok (default-to u0 (map-get? user-session-counter user)))
)

(define-read-only (get-user-insight-count (user principal))
  (ok (default-to u0 (map-get? user-insight-counter user)))
)

;; Public functions

;; Initialize or update user stats
;; Initialize user stats if they don't exist
(define-private (ensure-user-stats (user principal))
  (if (is-none (map-get? user-stats user))
    (map-set user-stats user {
      total-content: u0,
      total-sessions: u0,
      total-insights: u0,
      last-active: stacks-block-height,
      total-time-spent: u0
    })
    true
  )
)

;; Start a new tracking session
(define-public (start-session)
  (let
    (
      (user tx-sender)
      (current-count (default-to u0 (map-get? user-session-counter user)))
      (new-session-id (+ current-count u1))
    )
    (ensure-user-stats user)
    (map-set user-sessions
      { user: user, session-id: new-session-id }
      {
        start-time: stacks-block-height,
        end-time: u0,
        total-items: u0,
        session-active: true
      }
    )
    (map-set user-session-counter user new-session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (ok new-session-id)
  )
)

;; Track a content consumption event
(define-public (track-content 
    (session-id uint)
    (content-hash (string-ascii 64))
    (content-type (string-ascii 20))
    (duration uint)
    (source-url (string-ascii 256))
    (category (string-ascii 50))
  )
  (let
    (
      (user tx-sender)
      (session-data (unwrap! (map-get? user-sessions { user: user, session-id: session-id }) err-not-found))
    )
    ;; Verify session is active
    (asserts! (get session-active session-data) err-unauthorized)
    
    ;; Store content event
    (map-set content-events
      { user: user, session-id: session-id }
      {
        content-hash: content-hash,
        content-type: content-type,
        timestamp: stacks-block-height,
        duration: duration,
        source-url: source-url,
        category: category
      }
    )
    
    ;; Update session
    (map-set user-sessions
      { user: user, session-id: session-id }
      (merge session-data { total-items: (+ (get total-items session-data) u1) })
    )
    
    ;; Update global and user stats
    (var-set total-content-tracked (+ (var-get total-content-tracked) u1))
    (let
      (
        (stats (unwrap! (map-get? user-stats user) err-not-found))
      )
      (map-set user-stats user
        (merge stats {
          total-content: (+ (get total-content stats) u1),
          last-active: stacks-block-height,
          total-time-spent: (+ (get total-time-spent stats) duration)
        })
      )
    )
    (ok true)
  )
)

;; End a tracking session
(define-public (end-session (session-id uint))
  (let
    (
      (user tx-sender)
      (session-data (unwrap! (map-get? user-sessions { user: user, session-id: session-id }) err-not-found))
    )
    (asserts! (get session-active session-data) err-unauthorized)
    (map-set user-sessions
      { user: user, session-id: session-id }
      (merge session-data {
        end-time: stacks-block-height,
        session-active: false
      })
    )
    (let
      (
        (stats (unwrap! (map-get? user-stats user) err-not-found))
      )
      (map-set user-stats user
        (merge stats {
          total-sessions: (+ (get total-sessions stats) u1)
        })
      )
    )
    (ok true)
  )
)

;; Generate insight from tracked content
(define-public (generate-insight
    (summary (string-ascii 500))
    (citations (list 10 (string-ascii 256)))
    (confidence-score uint)
    (category (string-ascii 50))
  )
  (let
    (
      (user tx-sender)
      (current-count (default-to u0 (map-get? user-insight-counter user)))
      (new-insight-id (+ current-count u1))
    )
    (asserts! (and (>= confidence-score u0) (<= confidence-score u100)) err-invalid-input)
    (ensure-user-stats user)
    
    (map-set insights
      { user: user, insight-id: new-insight-id }
      {
        summary: summary,
        citations: citations,
        confidence-score: confidence-score,
        timestamp: stacks-block-height,
        category: category
      }
    )
    
    (map-set user-insight-counter user new-insight-id)
    (var-set total-insights-generated (+ (var-get total-insights-generated) u1))
    
    (let
      (
        (stats (unwrap! (map-get? user-stats user) err-not-found))
      )
      (map-set user-stats user
        (merge stats {
          total-insights: (+ (get total-insights stats) u1),
          last-active: stacks-block-height
        })
      )
    )
    (ok new-insight-id)
  )
)

;; title: doomscroll-diff-analyzer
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

