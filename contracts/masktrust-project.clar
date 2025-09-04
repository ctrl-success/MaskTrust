;; MaskTrust - Pseudonymous Reputation System
;; A decentralized reputation system that preserves privacy while building trust

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INVALID_MASK_ID (err u402))
(define-constant ERR_MASK_ID_TAKEN (err u403))
(define-constant ERR_INVALID_RATING (err u404))
(define-constant ERR_SELF_RATING (err u405))
(define-constant ERR_ALREADY_RATED (err u406))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u407))
(define-constant ERR_INVALID_BURN_AMOUNT (err u408))

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Constants
(define-constant MAX_MASK_ID_LENGTH u32)
(define-constant MIN_REPUTATION_FOR_RATING u10)
(define-constant REPUTATION_DECAY_FACTOR u95) ;; 5% decay per epoch
(define-constant RATING_WEIGHT_MULTIPLIER u100)

;; Data variables
(define-data-var next-mask-nonce uint u1)
(define-data-var current-epoch uint u1)

;; Data maps
;; Maps mask ID to user principal
(define-map mask-registry
  { mask-id: (string-ascii 32) }
  { owner: principal, created-at: uint, is-active: bool }
)

;; Maps user principal to their mask ID
(define-map user-to-mask
  { user: principal }
  { mask-id: (string-ascii 32) }
)

;; Reputation scores for each mask
(define-map reputation-scores
  { mask-id: (string-ascii 32) }
  { 
    total-score: uint,
    rating-count: uint,
    last-updated-epoch: uint,
    weighted-score: uint
  }
)

;; Rating relationships (prevents double rating)
(define-map ratings-given
  { rater-mask: (string-ascii 32), rated-mask: (string-ascii 32) }
  { rating: uint, timestamp: uint, epoch: uint }
)

;; Mask activity tracking
(define-map mask-activity
  { mask-id: (string-ascii 32) }
  { 
    total-interactions: uint,
    last-activity: uint,
    trust-level: uint
  }
)

;; Endorsements system
(define-map endorsements
  { endorser-mask: (string-ascii 32), endorsed-mask: (string-ascii 32) }
  { weight: uint, timestamp: uint }
)

;; Private functions

;; Validate mask ID format
(define-private (is-valid-mask-id (mask-id (string-ascii 32)))
  (and 
    (> (len mask-id) u0)
    (<= (len mask-id) MAX_MASK_ID_LENGTH)
  )
)

;; Calculate weighted reputation score
(define-private (calculate-weighted-score (total-score uint) (rating-count uint))
  (if (> rating-count u0)
    (/ (* total-score RATING_WEIGHT_MULTIPLIER) rating-count)
    u0
  )
)

;; Apply reputation decay for inactive masks
(define-private (apply-reputation-decay (current-score uint) (epochs-passed uint))
  (if (> epochs-passed u0)
    (/ (* current-score (pow REPUTATION_DECAY_FACTOR epochs-passed)) (pow u100 epochs-passed))
    current-score
  )
)

;; Update mask activity
(define-private (update-mask-activity (mask-id (string-ascii 32)))
  (let (
    (current-activity (default-to 
      { total-interactions: u0, last-activity: u0, trust-level: u0 }
      (map-get? mask-activity { mask-id: mask-id })
    ))
  )
    (map-set mask-activity 
      { mask-id: mask-id }
      {
        total-interactions: (+ (get total-interactions current-activity) u1),
        last-activity: block-height,
        trust-level: (get trust-level current-activity)
      }
    )
  )
)

;; Public functions

;; Generate a short mask ID from nonce
(define-private (generate-mask-id (nonce uint))
  (if (<= nonce u9999)
    (concat "mask" (int-to-ascii nonce))
    (concat "m" (int-to-ascii nonce))
  )
)

;; Register a new masked identity
(define-public (register-mask (desired-mask-id (string-ascii 32)))
  (let (
    (mask-id (if (is-eq desired-mask-id "") 
               (unwrap-panic (as-max-len? (generate-mask-id (var-get next-mask-nonce)) u32))
               desired-mask-id))
  )
    (asserts! (is-valid-mask-id mask-id) ERR_INVALID_MASK_ID)
    (asserts! (is-none (map-get? mask-registry { mask-id: mask-id })) ERR_MASK_ID_TAKEN)
    (asserts! (is-none (map-get? user-to-mask { user: tx-sender })) ERR_MASK_ID_TAKEN)
    
    ;; Register the mask
    (map-set mask-registry 
      { mask-id: mask-id }
      { owner: tx-sender, created-at: block-height, is-active: true }
    )
    
    ;; Map user to mask
    (map-set user-to-mask 
      { user: tx-sender }
      { mask-id: mask-id }
    )
    
    ;; Initialize reputation
    (map-set reputation-scores
      { mask-id: mask-id }
      { 
        total-score: u0,
        rating-count: u0,
        last-updated-epoch: (var-get current-epoch),
        weighted-score: u0
      }
    )
    
    ;; Initialize activity
    (map-set mask-activity
      { mask-id: mask-id }
      { total-interactions: u0, last-activity: block-height, trust-level: u1 }
    )
    
    ;; Increment nonce
    (var-set next-mask-nonce (+ (var-get next-mask-nonce) u1))
    
    (ok mask-id)
  )
)

;; Rate another mask (1-100 scale)
(define-public (rate-mask (rated-mask-id (string-ascii 32)) (rating uint))
  (let (
    (rater-mask-data (map-get? user-to-mask { user: tx-sender }))
    (rated-mask-data (map-get? mask-registry { mask-id: rated-mask-id }))
    (rater-mask-id (get mask-id (unwrap! rater-mask-data ERR_UNAUTHORIZED)))
    (current-reputation (default-to
      { total-score: u0, rating-count: u0, last-updated-epoch: u0, weighted-score: u0 }
      (map-get? reputation-scores { mask-id: rated-mask-id })
    ))
  )
    ;; Validations
    (asserts! (is-some rated-mask-data) ERR_INVALID_MASK_ID)
    (asserts! (and (>= rating u1) (<= rating u100)) ERR_INVALID_RATING)
    (asserts! (not (is-eq rater-mask-id rated-mask-id)) ERR_SELF_RATING)
    (asserts! (is-none (map-get? ratings-given 
      { rater-mask: rater-mask-id, rated-mask: rated-mask-id })) ERR_ALREADY_RATED)
    
    ;; Record the rating
    (map-set ratings-given
      { rater-mask: rater-mask-id, rated-mask: rated-mask-id }
      { rating: rating, timestamp: block-height, epoch: (var-get current-epoch) }
    )
    
    ;; Update reputation score
    (let (
      (new-total-score (+ (get total-score current-reputation) rating))
      (new-rating-count (+ (get rating-count current-reputation) u1))
      (new-weighted-score (calculate-weighted-score new-total-score new-rating-count))
    )
      (map-set reputation-scores
        { mask-id: rated-mask-id }
        {
          total-score: new-total-score,
          rating-count: new-rating-count,
          last-updated-epoch: (var-get current-epoch),
          weighted-score: new-weighted-score
        }
      )
    )
    
    ;; Update activities
    (update-mask-activity rater-mask-id)
    (update-mask-activity rated-mask-id)
    
    (ok true)
  )
)

;; Endorse another mask (requires good reputation)
(define-public (endorse-mask (endorsed-mask-id (string-ascii 32)) (weight uint))
  (let (
    (endorser-mask-data (map-get? user-to-mask { user: tx-sender }))
    (endorser-mask-id (get mask-id (unwrap! endorser-mask-data ERR_UNAUTHORIZED)))
    (endorser-reputation (default-to
      { total-score: u0, rating-count: u0, last-updated-epoch: u0, weighted-score: u0 }
      (map-get? reputation-scores { mask-id: endorser-mask-id })
    ))
  )
    ;; Validations
    (asserts! (is-some (map-get? mask-registry { mask-id: endorsed-mask-id })) ERR_INVALID_MASK_ID)
    (asserts! (not (is-eq endorser-mask-id endorsed-mask-id)) ERR_SELF_RATING)
    (asserts! (>= (get weighted-score endorser-reputation) MIN_REPUTATION_FOR_RATING) ERR_INSUFFICIENT_REPUTATION)
    (asserts! (and (>= weight u1) (<= weight u10)) ERR_INVALID_RATING)
    
    ;; Record endorsement
    (map-set endorsements
      { endorser-mask: endorser-mask-id, endorsed-mask: endorsed-mask-id }
      { weight: weight, timestamp: block-height }
    )
    
    (update-mask-activity endorser-mask-id)
    (update-mask-activity endorsed-mask-id)
    
    (ok true)
  )
)

;; Deactivate mask (burn reputation for privacy)
(define-public (deactivate-mask)
  (let (
    (mask-data (map-get? user-to-mask { user: tx-sender }))
    (mask-id (get mask-id (unwrap! mask-data ERR_UNAUTHORIZED)))
  )
    ;; Mark mask as inactive
    (map-set mask-registry
      { mask-id: mask-id }
      (merge 
        (unwrap-panic (map-get? mask-registry { mask-id: mask-id }))
        { is-active: false }
      )
    )
    
    ;; Clear reputation (privacy burn)
    (map-delete reputation-scores { mask-id: mask-id })
    (map-delete mask-activity { mask-id: mask-id })
    
    (ok true)
  )
)

;; Admin function to advance epoch
(define-public (advance-epoch)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set current-epoch (+ (var-get current-epoch) u1))
    (ok (var-get current-epoch))
  )
)

;; Read-only functions

;; Get mask information by mask ID
(define-read-only (get-mask-info (mask-id (string-ascii 32)))
  (map-get? mask-registry { mask-id: mask-id })
)

;; Get user's mask ID
(define-read-only (get-user-mask (user principal))
  (map-get? user-to-mask { user: user })
)

;; Get reputation score
(define-read-only (get-reputation (mask-id (string-ascii 32)))
  (let (
    (reputation-data (map-get? reputation-scores { mask-id: mask-id }))
  )
    (match reputation-data
      score (let (
        (epochs-passed (- (var-get current-epoch) (get last-updated-epoch score)))
        (decayed-score (apply-reputation-decay (get weighted-score score) epochs-passed))
      )
        (some {
          total-score: (get total-score score),
          rating-count: (get rating-count score),
          weighted-score: decayed-score,
          last-updated-epoch: (get last-updated-epoch score)
        })
      )
      none
    )
  )
)

;; Get mask activity
(define-read-only (get-mask-activity (mask-id (string-ascii 32)))
  (map-get? mask-activity { mask-id: mask-id })
)

;; Get rating between two masks
(define-read-only (get-rating (rater-mask (string-ascii 32)) (rated-mask (string-ascii 32)))
  (map-get? ratings-given { rater-mask: rater-mask, rated-mask: rated-mask })
)

;; Get endorsement
(define-read-only (get-endorsement (endorser-mask (string-ascii 32)) (endorsed-mask (string-ascii 32)))
  (map-get? endorsements { endorser-mask: endorser-mask, endorsed-mask: endorsed-mask })
)

;; Get current epoch
(define-read-only (get-current-epoch)
  (var-get current-epoch)
)

;; Check if mask is active and has minimum reputation for certain actions
(define-read-only (can-perform-rating (mask-id (string-ascii 32)))
  (match (get-reputation mask-id)
    reputation-data (>= (get weighted-score reputation-data) MIN_REPUTATION_FOR_RATING)
    false
  )
)