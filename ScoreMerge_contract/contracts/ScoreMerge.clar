;; title: ScoreMerge
;; version: 1.0.0
;; summary: Aggregates and normalizes reputation scores from various decentralized platforms
;; description: This contract allows platforms to submit reputation scores for users,
;;              which are then aggregated and normalized into a single synthetic metric.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-platform-not-registered (err u101))
(define-constant err-platform-already-registered (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-no-scores (err u104))
(define-constant err-platform-paused (err u105))

;; Maximum score value (normalized to 10000 = 100.00%)
(define-constant max-score u10000)

;; Data Variables
(define-data-var platform-count uint u0)

;; Data Maps

;; Registered platforms with their weight in the aggregation (1-100)
(define-map platforms
    principal
    {
        name: (string-ascii 50),
        weight: uint,
        active: bool,
        total-submissions: uint
    }
)

;; User scores from each platform (score normalized to 0-10000)
(define-map user-platform-scores
    { user: principal, platform: principal }
    {
        score: uint,
        last-updated: uint
    }
)

;; Aggregated synthetic scores for users
;; Stores running totals for efficient weighted average calculation
(define-map user-synthetic-scores
    principal
    {
        total-weighted-score: uint,
        total-weight: uint,
        platform-count: uint,
        last-updated: uint
    }
)

;; Public Functions

;; Register a new platform (owner only)
(define-public (register-platform (platform principal) (name (string-ascii 50)) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? platforms platform)) err-platform-already-registered)
        (asserts! (and (>= weight u1) (<= weight u100)) err-invalid-score)
        (map-set platforms platform {
            name: name,
            weight: weight,
            active: true,
            total-submissions: u0
        })
        (var-set platform-count (+ (var-get platform-count) u1))
        (ok true)
    )
)

;; Update platform weight (owner only)
(define-public (update-platform-weight (platform principal) (new-weight uint))
    (let ((platform-data (unwrap! (map-get? platforms platform) err-platform-not-registered)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-weight u1) (<= new-weight u100)) err-invalid-score)
        (map-set platforms platform (merge platform-data { weight: new-weight }))
        (ok true)
    )
)

;; Pause/unpause a platform (owner only)
(define-public (set-platform-status (platform principal) (active bool))
    (let ((platform-data (unwrap! (map-get? platforms platform) err-platform-not-registered)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set platforms platform (merge platform-data { active: active }))
        (ok true)
    )
)

;; Submit a score for a user (platform only)
(define-public (submit-score (user principal) (score uint))
    (let (
        (platform-data (unwrap! (map-get? platforms tx-sender) err-platform-not-registered))
        (current-block stacks-block-height)
        (old-score (map-get? user-platform-scores { user: user, platform: tx-sender }))
    )
        (asserts! (get active platform-data) err-platform-paused)
        (asserts! (<= score max-score) err-invalid-score)

        ;; Update platform submission count
        (map-set platforms tx-sender
            (merge platform-data { total-submissions: (+ (get total-submissions platform-data) u1) })
        )

        ;; Update synthetic score before storing new score
        (try! (update-synthetic-score-before-submit user score old-score current-block))

        ;; Store the user's score from this platform
        (map-set user-platform-scores
            { user: user, platform: tx-sender }
            { score: score, last-updated: current-block }
        )

        (ok true)
    )
)

;; Private Functions

;; Update synthetic score by recalculating weighted totals
(define-private (update-synthetic-score-before-submit
    (user principal)
    (new-score-value uint)
    (old-score-data (optional { score: uint, last-updated: uint }))
    (current-block uint))
    (let (
        (platform-data (unwrap! (map-get? platforms tx-sender) err-platform-not-registered))
        (platform-weight (get weight platform-data))
        (new-weighted-score (* new-score-value platform-weight))
        (current-synthetic (default-to
            { total-weighted-score: u0, total-weight: u0, platform-count: u0, last-updated: u0 }
            (map-get? user-synthetic-scores user)))
    )
        ;; Check if this is an update or new submission
        (match old-score-data
            existing-score
                ;; Update: subtract old weighted score, add new weighted score
                (let (
                    (old-weighted-score (* (get score existing-score) platform-weight))
                    (new-total-weighted (+ (- (get total-weighted-score current-synthetic) old-weighted-score) new-weighted-score))
                )
                    (map-set user-synthetic-scores user {
                        total-weighted-score: new-total-weighted,
                        total-weight: (get total-weight current-synthetic),
                        platform-count: (get platform-count current-synthetic),
                        last-updated: current-block
                    })
                    (ok true)
                )
            ;; New submission: add weighted score and weight
            (begin
                (map-set user-synthetic-scores user {
                    total-weighted-score: (+ (get total-weighted-score current-synthetic) new-weighted-score),
                    total-weight: (+ (get total-weight current-synthetic) platform-weight),
                    platform-count: (+ (get platform-count current-synthetic) u1),
                    last-updated: current-block
                })
                (ok true)
            )
        )
    )
)

;; Read-only Functions

;; Get platform information
(define-read-only (get-platform (platform principal))
    (map-get? platforms platform)
)

;; Get user's score from a specific platform
(define-read-only (get-user-platform-score (user principal) (platform principal))
    (map-get? user-platform-scores { user: user, platform: platform })
)

;; Get user's synthetic score (calculated weighted average)
(define-read-only (get-synthetic-score (user principal))
    (match (map-get? user-synthetic-scores user)
        synthetic-data
            (if (> (get total-weight synthetic-data) u0)
                (some {
                    score: (/ (get total-weighted-score synthetic-data) (get total-weight synthetic-data)),
                    platform-count: (get platform-count synthetic-data),
                    last-updated: (get last-updated synthetic-data)
                })
                none
            )
        none
    )
)

;; Get raw synthetic score data (for debugging/advanced use)
(define-read-only (get-synthetic-score-raw (user principal))
    (map-get? user-synthetic-scores user)
)

;; Get total number of registered platforms
(define-read-only (get-platform-count)
    (ok (var-get platform-count))
)

;; Check if caller is contract owner
(define-read-only (is-contract-owner (caller principal))
    (is-eq caller contract-owner)
)
