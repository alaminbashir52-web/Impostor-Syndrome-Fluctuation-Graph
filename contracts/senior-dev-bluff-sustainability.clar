;; title: senior-dev-bluff-sustainability
;; version: 1.0.0
;; summary: How long you can nod knowingly at architecture discussions before someone asks you a question
;; description: Track and measure bluff sustainability during technical discussions and architecture meetings

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_SESSION_ACTIVE (err u202))
(define-constant ERR_SESSION_NOT_ACTIVE (err u203))
(define-constant ERR_INVALID_INPUT (err u204))
(define-constant ERR_INVALID_DURATION (err u205))
(define-constant MAX_SESSION_DURATION u10000)
(define-constant MIN_SESSION_DURATION u1)
(define-constant SUSTAINABILITY_THRESHOLD u50)
(define-constant MAX_QUESTIONS_TRACKED u100)

;; data vars
(define-data-var session-counter uint u0)
(define-data-var total-sessions-completed uint u0)
(define-data-var global-avg-duration uint u0)
(define-data-var total-questions-dodged uint u0)

;; data maps
(define-map sessions
  { session-id: uint }
  {
    user: principal,
    meeting-topic: (string-ascii 128),
    start-time: uint,
    end-time: uint,
    duration: uint,
    questions-asked: uint,
    questions-dodged: uint,
    sustainability-score: uint,
    is-active: bool,
    meeting-type: (string-ascii 50)
  }
)

(define-map user-bluff-stats
  { user: principal }
  {
    total-sessions: uint,
    total-duration: uint,
    average-sustainability: uint,
    best-score: uint,
    worst-score: uint,
    total-questions-faced: uint,
    total-questions-dodged: uint,
    last-session: uint
  }
)

(define-map session-notes
  { session-id: uint }
  {
    keywords: (list 10 (string-ascii 50)),
    difficulty-level: uint,
    confidence-rating: uint
  }
)

(define-map meeting-type-stats
  { meeting-type: (string-ascii 50) }
  {
    session-count: uint,
    average-duration: uint,
    average-sustainability: uint
  }
)

(define-map active-sessions
  { user: principal }
  { session-id: uint, started-at: uint }
)

;; private functions
(define-private (calculate-sustainability-score
    (duration uint)
    (questions-asked uint)
    (questions-dodged uint)
  )
  (let
    (
      (dodge-rate (if (> questions-asked u0)
        (/ (* questions-dodged u100) questions-asked)
        u100
      ))
      (duration-factor (if (> duration u100)
        u100
        duration
      ))
      (score (/ (+ dodge-rate duration-factor) u2))
    )
    (if (<= score u100) score u100)
  )
)

(define-private (update-meeting-type-stats
    (meeting-type (string-ascii 50))
    (duration uint)
    (sustainability uint)
  )
  (let
    (
      (current-stats (default-to
        { session-count: u0, average-duration: u0, average-sustainability: u0 }
        (map-get? meeting-type-stats { meeting-type: meeting-type })
      ))
      (new-count (+ (get session-count current-stats) u1))
      (new-avg-duration (/ (+ (* (get average-duration current-stats) (get session-count current-stats)) duration) new-count))
      (new-avg-sustainability (/ (+ (* (get average-sustainability current-stats) (get session-count current-stats)) sustainability) new-count))
    )
    (map-set meeting-type-stats
      { meeting-type: meeting-type }
      {
        session-count: new-count,
        average-duration: new-avg-duration,
        average-sustainability: new-avg-sustainability
      }
    )
    (ok true)
  )
)

(define-private (validate-duration (duration uint))
  (and (>= duration MIN_SESSION_DURATION) (<= duration MAX_SESSION_DURATION))
)

(define-private (validate-questions (questions uint))
  (<= questions MAX_QUESTIONS_TRACKED)
)

;; public functions
(define-public (start-session
    (meeting-topic (string-ascii 128))
    (meeting-type (string-ascii 50))
  )
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (session-id (+ (var-get session-counter) u1))
    )
    ;; Check if user has active session
    (asserts! (is-none (map-get? active-sessions { user: caller })) ERR_SESSION_ACTIVE)
    
    ;; Create new session
    (map-set sessions
      { session-id: session-id }
      {
        user: caller,
        meeting-topic: meeting-topic,
        start-time: current-time,
        end-time: u0,
        duration: u0,
        questions-asked: u0,
        questions-dodged: u0,
        sustainability-score: u0,
        is-active: true,
        meeting-type: meeting-type
      }
    )
    
    ;; Mark session as active
    (map-set active-sessions
      { user: caller }
      { session-id: session-id, started-at: current-time }
    )
    
    ;; Update counter
    (var-set session-counter session-id)
    
    (ok session-id)
  )
)

(define-public (end-session
    (session-id uint)
    (questions-asked uint)
    (questions-dodged uint)
  )
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) ERR_NOT_FOUND))
      (active-session (unwrap! (map-get? active-sessions { user: caller }) ERR_SESSION_NOT_ACTIVE))
    )
    ;; Validate ownership and session state
    (asserts! (is-eq caller (get user session-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active session-data) ERR_SESSION_NOT_ACTIVE)
    (asserts! (is-eq session-id (get session-id active-session)) ERR_INVALID_INPUT)
    (asserts! (validate-questions questions-asked) ERR_INVALID_INPUT)
    (asserts! (validate-questions questions-dodged) ERR_INVALID_INPUT)
    (asserts! (<= questions-dodged questions-asked) ERR_INVALID_INPUT)
    
    ;; Calculate session metrics
    (let
      (
        (duration (- current-time (get start-time session-data)))
        (sustainability-score (calculate-sustainability-score duration questions-asked questions-dodged))
      )
      (asserts! (validate-duration duration) ERR_INVALID_DURATION)
      
      ;; Update session
      (map-set sessions
        { session-id: session-id }
        (merge session-data {
          end-time: current-time,
          duration: duration,
          questions-asked: questions-asked,
          questions-dodged: questions-dodged,
          sustainability-score: sustainability-score,
          is-active: false
        })
      )
      
      ;; Update user statistics
      (let
        (
          (user-stats (default-to
            { total-sessions: u0, total-duration: u0, average-sustainability: u0, best-score: u0, worst-score: u100, total-questions-faced: u0, total-questions-dodged: u0, last-session: u0 }
            (map-get? user-bluff-stats { user: caller })
          ))
          (new-total-sessions (+ (get total-sessions user-stats) u1))
          (new-total-duration (+ (get total-duration user-stats) duration))
          (new-avg (/ (+ (* (get average-sustainability user-stats) (get total-sessions user-stats)) sustainability-score) new-total-sessions))
          (new-best (if (> sustainability-score (get best-score user-stats)) sustainability-score (get best-score user-stats)))
          (new-worst (if (< sustainability-score (get worst-score user-stats)) sustainability-score (get worst-score user-stats)))
        )
        (map-set user-bluff-stats
          { user: caller }
          {
            total-sessions: new-total-sessions,
            total-duration: new-total-duration,
            average-sustainability: new-avg,
            best-score: new-best,
            worst-score: new-worst,
            total-questions-faced: (+ (get total-questions-faced user-stats) questions-asked),
            total-questions-dodged: (+ (get total-questions-dodged user-stats) questions-dodged),
            last-session: current-time
          }
        )
      )
      
      ;; Update meeting type statistics
      (unwrap! (update-meeting-type-stats (get meeting-type session-data) duration sustainability-score) ERR_INVALID_INPUT)
      
      ;; Remove active session
      (map-delete active-sessions { user: caller })
      
      ;; Update global statistics
      (var-set total-sessions-completed (+ (var-get total-sessions-completed) u1))
      (var-set total-questions-dodged (+ (var-get total-questions-dodged) questions-dodged))
      (let
        (
          (total-completed (var-get total-sessions-completed))
        )
        (var-set global-avg-duration
          (/ (+ (* (var-get global-avg-duration) (- total-completed u1)) duration) total-completed)
        )
      )
      
      (ok sustainability-score)
    )
  )
)

(define-public (add-session-notes
    (session-id uint)
    (keywords (list 10 (string-ascii 50)))
    (difficulty-level uint)
    (confidence-rating uint)
  )
  (let
    (
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get user session-data)) ERR_UNAUTHORIZED)
    (asserts! (<= difficulty-level u10) ERR_INVALID_INPUT)
    (asserts! (<= confidence-rating u10) ERR_INVALID_INPUT)
    
    (map-set session-notes
      { session-id: session-id }
      {
        keywords: keywords,
        difficulty-level: difficulty-level,
        confidence-rating: confidence-rating
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-session (session-id uint))
  (ok (map-get? sessions { session-id: session-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-bluff-stats { user: user }))
)

(define-read-only (get-active-session (user principal))
  (ok (map-get? active-sessions { user: user }))
)

(define-read-only (get-session-notes (session-id uint))
  (ok (map-get? session-notes { session-id: session-id }))
)

(define-read-only (get-meeting-type-stats (meeting-type (string-ascii 50)))
  (ok (map-get? meeting-type-stats { meeting-type: meeting-type }))
)

(define-read-only (get-bluff-score (user principal))
  (let
    (
      (user-stats (unwrap! (map-get? user-bluff-stats { user: user }) ERR_NOT_FOUND))
    )
    (ok (get average-sustainability user-stats))
  )
)

(define-read-only (analyze-patterns (user principal))
  (let
    (
      (user-stats (unwrap! (map-get? user-bluff-stats { user: user }) ERR_NOT_FOUND))
      (total-questions (get total-questions-faced user-stats))
      (dodge-rate (if (> total-questions u0)
        (/ (* (get total-questions-dodged user-stats) u100) total-questions)
        u0
      ))
      (avg-session-duration (if (> (get total-sessions user-stats) u0)
        (/ (get total-duration user-stats) (get total-sessions user-stats))
        u0
      ))
    )
    (ok {
      dodge-rate: dodge-rate,
      average-session-duration: avg-session-duration,
      sustainability-trend: (get average-sustainability user-stats),
      performance-range: (- (get best-score user-stats) (get worst-score user-stats))
    })
  )
)

(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions-completed),
    average-duration: (var-get global-avg-duration),
    total-questions-dodged: (var-get total-questions-dodged)
  })
)

(define-read-only (get-total-sessions)
  (ok (var-get session-counter))
)

