;; Micro Outcome Generator Contract
;; Converts idle clicks into notes, diagrams, or draft PRs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-insufficient-activity (err u205))

;; Outcome types
(define-constant outcome-note u1)
(define-constant outcome-diagram u2)
(define-constant outcome-draft-pr u3)

;; Data Variables
(define-data-var total-activities uint u0)
(define-data-var total-outcomes uint u0)
(define-data-var total-achievements-unlocked uint u0)

;; Data Maps

;; Track user activities (clicks, scrolls, etc.)
(define-map activities
  { user: principal, activity-id: uint }
  {
    activity-type: (string-ascii 50),
    timestamp: uint,
    context: (string-ascii 200),
    value-score: uint,
    processed: bool
  }
)

;; Store generated outcomes
(define-map outcomes
  { user: principal, outcome-id: uint }
  {
    outcome-type: uint,
    title: (string-ascii 100),
    content: (string-ascii 1000),
    created-at: uint,
    activity-count: uint,
    quality-score: uint
  }
)

;; User progress tracking
(define-map user-progress
  principal
  {
    total-activities: uint,
    total-outcomes: uint,
    notes-generated: uint,
    diagrams-generated: uint,
    drafts-generated: uint,
    total-value-score: uint,
    last-active: uint,
    level: uint
  }
)

;; Achievement system
(define-map user-achievements
  { user: principal, achievement-id: uint }
  {
    achievement-name: (string-ascii 100),
    description: (string-ascii 200),
    unlocked-at: uint,
    tier: uint
  }
)

;; Activity and outcome counters
(define-map user-activity-counter principal uint)
(define-map user-outcome-counter principal uint)
(define-map user-achievement-counter principal uint)

;; Milestone thresholds
(define-map milestone-requirements
  uint
  { activities-required: uint, level-name: (string-ascii 50) }
)

;; Read-only functions

(define-read-only (get-activity (user principal) (activity-id uint))
  (ok (map-get? activities { user: user, activity-id: activity-id }))
)

(define-read-only (get-outcome (user principal) (outcome-id uint))
  (ok (map-get? outcomes { user: user, outcome-id: outcome-id }))
)

(define-read-only (get-user-progress (user principal))
  (ok (map-get? user-progress user))
)

(define-read-only (get-achievement (user principal) (achievement-id uint))
  (ok (map-get? user-achievements { user: user, achievement-id: achievement-id }))
)

(define-read-only (get-total-activities)
  (ok (var-get total-activities))
)

(define-read-only (get-total-outcomes)
  (ok (var-get total-outcomes))
)

(define-read-only (get-user-activity-count (user principal))
  (ok (default-to u0 (map-get? user-activity-counter user)))
)

(define-read-only (get-user-outcome-count (user principal))
  (ok (default-to u0 (map-get? user-outcome-counter user)))
)

(define-read-only (calculate-user-level (activity-count uint))
  (ok (/ activity-count u10))
)

;; Private functions

;; Initialize user progress if it doesn't exist
(define-private (ensure-user-progress (user principal))
  (if (is-none (map-get? user-progress user))
    (map-set user-progress user {
      total-activities: u0,
      total-outcomes: u0,
      notes-generated: u0,
      diagrams-generated: u0,
      drafts-generated: u0,
      total-value-score: u0,
      last-active: stacks-block-height,
      level: u0
    })
    true
  )
)

(define-private (update-user-level (user principal) (new-activity-count uint))
  (let
    (
      (new-level (/ new-activity-count u10))
      (progress (unwrap! (map-get? user-progress user) err-not-found))
    )
    (map-set user-progress user
      (merge progress { level: new-level })
    )
    (ok new-level)
  )
)

;; Public functions

;; Register a user activity
(define-public (register-activity
    (activity-type (string-ascii 50))
    (context (string-ascii 200))
    (value-score uint)
  )
  (let
    (
      (user tx-sender)
      (current-count (default-to u0 (map-get? user-activity-counter user)))
      (new-activity-id (+ current-count u1))
    )
    (asserts! (<= value-score u100) err-invalid-input)
    (ensure-user-progress user)
    
    (map-set activities
      { user: user, activity-id: new-activity-id }
      {
        activity-type: activity-type,
        timestamp: stacks-block-height,
        context: context,
        value-score: value-score,
        processed: false
      }
    )
    
    (map-set user-activity-counter user new-activity-id)
    (var-set total-activities (+ (var-get total-activities) u1))
    
    (let
      (
        (progress (unwrap! (map-get? user-progress user) err-not-found))
      )
      (map-set user-progress user
        (merge progress {
          total-activities: (+ (get total-activities progress) u1),
          total-value-score: (+ (get total-value-score progress) value-score),
          last-active: stacks-block-height
        })
      )
      (try! (update-user-level user (+ (get total-activities progress) u1)))
    )
    (ok new-activity-id)
  )
)

;; Generate an outcome from activities
(define-public (generate-outcome
    (outcome-type uint)
    (title (string-ascii 100))
    (content (string-ascii 1000))
    (activity-count uint)
    (quality-score uint)
  )
  (let
    (
      (user tx-sender)
      (current-count (default-to u0 (map-get? user-outcome-counter user)))
      (new-outcome-id (+ current-count u1))
      (progress (unwrap! (map-get? user-progress user) err-not-found))
    )
    ;; Validate inputs
    (asserts! (or (is-eq outcome-type outcome-note)
                  (or (is-eq outcome-type outcome-diagram)
                      (is-eq outcome-type outcome-draft-pr)))
              err-invalid-input)
    (asserts! (and (>= quality-score u0) (<= quality-score u100)) err-invalid-input)
    (asserts! (>= activity-count u1) err-insufficient-activity)
    
    ;; Store outcome
    (map-set outcomes
      { user: user, outcome-id: new-outcome-id }
      {
        outcome-type: outcome-type,
        title: title,
        content: content,
        created-at: stacks-block-height,
        activity-count: activity-count,
        quality-score: quality-score
      }
    )
    
    (map-set user-outcome-counter user new-outcome-id)
    (var-set total-outcomes (+ (var-get total-outcomes) u1))
    
    ;; Update progress based on outcome type
    (map-set user-progress user
      (merge progress {
        total-outcomes: (+ (get total-outcomes progress) u1),
        notes-generated: (if (is-eq outcome-type outcome-note)
                            (+ (get notes-generated progress) u1)
                            (get notes-generated progress)),
        diagrams-generated: (if (is-eq outcome-type outcome-diagram)
                               (+ (get diagrams-generated progress) u1)
                               (get diagrams-generated progress)),
        drafts-generated: (if (is-eq outcome-type outcome-draft-pr)
                             (+ (get drafts-generated progress) u1)
                             (get drafts-generated progress)),
        last-active: stacks-block-height
      })
    )
    (ok new-outcome-id)
  )
)

;; Claim an achievement
(define-public (claim-achievement
    (achievement-name (string-ascii 100))
    (description (string-ascii 200))
    (tier uint)
  )
  (let
    (
      (user tx-sender)
      (current-count (default-to u0 (map-get? user-achievement-counter user)))
      (new-achievement-id (+ current-count u1))
      (progress (unwrap! (map-get? user-progress user) err-not-found))
    )
    (asserts! (>= (get level progress) tier) err-unauthorized)
    
    (map-set user-achievements
      { user: user, achievement-id: new-achievement-id }
      {
        achievement-name: achievement-name,
        description: description,
        unlocked-at: stacks-block-height,
        tier: tier
      }
    )
    
    (map-set user-achievement-counter user new-achievement-id)
    (var-set total-achievements-unlocked (+ (var-get total-achievements-unlocked) u1))
    (ok new-achievement-id)
  )
)

;; Mark activities as processed
(define-public (mark-activity-processed (activity-id uint))
  (let
    (
      (user tx-sender)
      (activity-data (unwrap! (map-get? activities { user: user, activity-id: activity-id }) err-not-found))
    )
    (asserts! (not (get processed activity-data)) err-already-exists)
    (map-set activities
      { user: user, activity-id: activity-id }
      (merge activity-data { processed: true })
    )
    (ok true)
  )
)

;; title: micro-outcome-generator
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

