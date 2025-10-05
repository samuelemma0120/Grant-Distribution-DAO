(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_PROPOSAL_NOT_EXECUTED (err u201))
(define-constant ERR_ALREADY_SCORED (err u202))
(define-constant ERR_INVALID_SCORE (err u203))
(define-constant ERR_NOT_MEMBER (err u204))
(define-constant ERR_SCORING_PERIOD_ENDED (err u205))

(define-data-var dao-contract principal .Grant-Distribution-DAO)

(define-map impact-scores
  { proposal-id: uint, evaluator: principal }
  { 
    impact-score: uint,
    implementation-quality: uint,
    community-benefit: uint,
    submitted-at: uint
  }
)

(define-map proposal-evaluation-summary
  uint
  {
    total-evaluations: uint,
    average-impact: uint,
    average-implementation: uint,
    average-community-benefit: uint,
    overall-rating: uint,
    evaluation-deadline: uint
  }
)

(define-map recipient-reputation
  principal
  {
    total-grants: uint,
    average-score: uint,
    success-rate: uint,
    last-updated: uint
  }
)

(define-public (submit-impact-score 
  (proposal-id uint)
  (impact-score uint)
  (implementation-quality uint)
  (community-benefit uint)
)
  (let
    (
      (score-key { proposal-id: proposal-id, evaluator: tx-sender })
      (proposal-status (contract-call? .Grant-Distribution-DAO get-proposal-status proposal-id))
    )
    (asserts! (is-eq proposal-status "executed") ERR_PROPOSAL_NOT_EXECUTED)
    (asserts! (<= impact-score u10) ERR_INVALID_SCORE)
    (asserts! (<= implementation-quality u10) ERR_INVALID_SCORE)
    (asserts! (<= community-benefit u10) ERR_INVALID_SCORE)
    (asserts! (>= impact-score u1) ERR_INVALID_SCORE)
    (asserts! (>= implementation-quality u1) ERR_INVALID_SCORE)
    (asserts! (>= community-benefit u1) ERR_INVALID_SCORE)
    (asserts! (is-none (map-get? impact-scores score-key)) ERR_ALREADY_SCORED)
    
    (let
      (
        (member-info (contract-call? .Grant-Distribution-DAO get-member-info tx-sender))
      )
      (asserts! (get is-member member-info) ERR_NOT_MEMBER)
    )
    
    (map-set impact-scores score-key
      {
        impact-score: impact-score,
        implementation-quality: implementation-quality,
        community-benefit: community-benefit,
        submitted-at: stacks-block-height
      }
    )
    
    (update-evaluation-summary proposal-id)
    (update-recipient-reputation proposal-id)
    (ok true)
  )
)

(define-private (update-evaluation-summary (proposal-id uint))
  (let
    (
      (current-summary (default-to 
        { total-evaluations: u0, average-impact: u0, average-implementation: u0, 
          average-community-benefit: u0, overall-rating: u0, evaluation-deadline: (+ stacks-block-height u1008) }
        (map-get? proposal-evaluation-summary proposal-id)
      ))
      (new-count (+ (get total-evaluations current-summary) u1))
    )
    (map-set proposal-evaluation-summary proposal-id
      (merge current-summary { total-evaluations: new-count })
    )
    proposal-id
  )
)

(define-private (update-recipient-reputation (proposal-id uint))
  (match (contract-call? .Grant-Distribution-DAO get-proposal proposal-id)
    proposal
      (let
        (
          (recipient (get recipient proposal))
          (current-rep (default-to 
            { total-grants: u0, average-score: u0, success-rate: u0, last-updated: u0 }
            (map-get? recipient-reputation recipient)
          ))
        )
        (map-set recipient-reputation recipient
          (merge current-rep 
            { 
              total-grants: (+ (get total-grants current-rep) u1),
              last-updated: stacks-block-height
            }
          )
        )
        recipient
      )
    'SP000000000000000000002Q6VF78
  )
)

(define-read-only (get-proposal-evaluation (proposal-id uint))
  (map-get? proposal-evaluation-summary proposal-id)
)

(define-read-only (get-recipient-reputation (recipient principal))
  (map-get? recipient-reputation recipient)
)

(define-read-only (get-impact-score (proposal-id uint) (evaluator principal))
  (map-get? impact-scores { proposal-id: proposal-id, evaluator: evaluator })
)

(define-read-only (calculate-reputation-score (recipient principal))
  (match (map-get? recipient-reputation recipient)
    reputation
      (if (> (get total-grants reputation) u0)
        (get average-score reputation)
        u0
      )
    u0
  )
)
