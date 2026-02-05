;; title: stack-overflow-dependency-coefficient
;; version: 1.0.0
;; summary: Percentage of your code that's actually copy-pasted with minor variable name changes
;; description: Track and calculate the dependency coefficient of code snippets copied from Stack Overflow

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_INVALID_PERCENTAGE (err u104))
(define-constant MAX_PERCENTAGE u100)
(define-constant MIN_SNIPPET_LENGTH u1)
(define-constant MAX_SNIPPET_LENGTH u5000)

;; data vars
(define-data-var snippet-counter uint u0)
(define-data-var total-snippets-recorded uint u0)
(define-data-var global-dependency-sum uint u0)

;; data maps
(define-map snippets
  { snippet-id: uint }
  {
    user: principal,
    source-type: (string-ascii 50),
    originality-score: uint,
    snippet-length: uint,
    timestamp: uint,
    category: (string-ascii 100),
    is-modified: bool
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-snippets: uint,
    total-copied-lines: uint,
    total-original-lines: uint,
    average-dependency: uint,
    last-update: uint
  }
)

(define-map snippet-metadata
  { snippet-id: uint }
  {
    tags: (list 5 (string-ascii 50)),
    votes: uint,
    reliability-score: uint
  }
)

(define-map category-stats
  { category: (string-ascii 100) }
  {
    snippet-count: uint,
    average-originality: uint
  }
)

;; private functions
(define-private (calculate-dependency-internal (originality uint))
  (if (<= originality MAX_PERCENTAGE)
    (- MAX_PERCENTAGE originality)
    u0
  )
)

(define-private (update-category-statistics (category (string-ascii 100)) (originality uint))
  (let
    (
      (current-stats (default-to
        { snippet-count: u0, average-originality: u0 }
        (map-get? category-stats { category: category })
      ))
      (new-count (+ (get snippet-count current-stats) u1))
      (new-avg (/ (+ (* (get average-originality current-stats) (get snippet-count current-stats)) originality) new-count))
    )
    (map-set category-stats
      { category: category }
      { snippet-count: new-count, average-originality: new-avg }
    )
    (ok true)
  )
)

(define-private (validate-percentage (value uint))
  (and (>= value u0) (<= value MAX_PERCENTAGE))
)

(define-private (validate-snippet-length (length uint))
  (and (>= length MIN_SNIPPET_LENGTH) (<= length MAX_SNIPPET_LENGTH))
)

;; public functions
(define-public (record-snippet
    (source-type (string-ascii 50))
    (originality-score uint)
    (snippet-length uint)
    (category (string-ascii 100))
    (is-modified bool)
  )
  (let
    (
      (snippet-id (+ (var-get snippet-counter) u1))
      (caller tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (validate-percentage originality-score) ERR_INVALID_PERCENTAGE)
    (asserts! (validate-snippet-length snippet-length) ERR_INVALID_INPUT)
    
    ;; Store snippet
    (map-set snippets
      { snippet-id: snippet-id }
      {
        user: caller,
        source-type: source-type,
        originality-score: originality-score,
        snippet-length: snippet-length,
        timestamp: current-time,
        category: category,
        is-modified: is-modified
      }
    )
    
    ;; Update user statistics
    (let
      (
        (user-stats (default-to
          { total-snippets: u0, total-copied-lines: u0, total-original-lines: u0, average-dependency: u0, last-update: u0 }
          (map-get? user-statistics { user: caller })
        ))
        (copied-lines (/ (* snippet-length (- u100 originality-score)) u100))
        (original-lines (/ (* snippet-length originality-score) u100))
        (new-total-snippets (+ (get total-snippets user-stats) u1))
        (new-total-copied (+ (get total-copied-lines user-stats) copied-lines))
        (new-total-original (+ (get total-original-lines user-stats) original-lines))
        (total-lines (+ new-total-copied new-total-original))
        (new-avg-dependency (if (> total-lines u0)
          (/ (* new-total-copied u100) total-lines)
          u0
        ))
      )
      (map-set user-statistics
        { user: caller }
        {
          total-snippets: new-total-snippets,
          total-copied-lines: new-total-copied,
          total-original-lines: new-total-original,
          average-dependency: new-avg-dependency,
          last-update: current-time
        }
      )
    )
    
    ;; Update category statistics
    (unwrap! (update-category-statistics category originality-score) ERR_INVALID_INPUT)
    
    ;; Update global counters
    (var-set snippet-counter snippet-id)
    (var-set total-snippets-recorded (+ (var-get total-snippets-recorded) u1))
    (var-set global-dependency-sum (+ (var-get global-dependency-sum) (calculate-dependency-internal originality-score)))
    
    (ok snippet-id)
  )
)

(define-public (update-snippet-metadata
    (snippet-id uint)
    (tags (list 5 (string-ascii 50)))
    (reliability-score uint)
  )
  (let
    (
      (snippet-data (unwrap! (map-get? snippets { snippet-id: snippet-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get user snippet-data)) ERR_UNAUTHORIZED)
    (asserts! (validate-percentage reliability-score) ERR_INVALID_PERCENTAGE)
    
    (map-set snippet-metadata
      { snippet-id: snippet-id }
      {
        tags: tags,
        votes: u0,
        reliability-score: reliability-score
      }
    )
    (ok true)
  )
)

(define-public (vote-snippet (snippet-id uint))
  (let
    (
      (snippet-data (unwrap! (map-get? snippets { snippet-id: snippet-id }) ERR_NOT_FOUND))
      (metadata (default-to
        { tags: (list), votes: u0, reliability-score: u50 }
        (map-get? snippet-metadata { snippet-id: snippet-id })
      ))
    )
    (map-set snippet-metadata
      { snippet-id: snippet-id }
      {
        tags: (get tags metadata),
        votes: (+ (get votes metadata) u1),
        reliability-score: (get reliability-score metadata)
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-snippet (snippet-id uint))
  (ok (map-get? snippets { snippet-id: snippet-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-snippet-metadata (snippet-id uint))
  (ok (map-get? snippet-metadata { snippet-id: snippet-id }))
)

(define-read-only (get-category-statistics (category (string-ascii 100)))
  (ok (map-get? category-stats { category: category }))
)

(define-read-only (calculate-coefficient (user principal))
  (let
    (
      (user-stats (unwrap! (map-get? user-statistics { user: user }) ERR_NOT_FOUND))
      (total-lines (+ (get total-copied-lines user-stats) (get total-original-lines user-stats)))
    )
    (if (> total-lines u0)
      (ok (/ (* (get total-copied-lines user-stats) u100) total-lines))
      (ok u0)
    )
  )
)

(define-read-only (get-global-average)
  (let
    (
      (total-recorded (var-get total-snippets-recorded))
    )
    (if (> total-recorded u0)
      (ok (/ (var-get global-dependency-sum) total-recorded))
      (ok u0)
    )
  )
)

(define-read-only (get-total-snippets)
  (ok (var-get snippet-counter))
)

(define-read-only (get-contract-info)
  (ok {
    total-snippets: (var-get snippet-counter),
    total-recorded: (var-get total-snippets-recorded),
    global-dependency-sum: (var-get global-dependency-sum)
  })
)

