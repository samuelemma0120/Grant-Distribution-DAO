(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u400))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u401))
(define-constant ERR_VOTING_ENDED (err u402))
(define-constant ERR_AMENDMENT_NOT_FOUND (err u403))
(define-constant ERR_ALREADY_APPLIED (err u404))
(define-constant ERR_NOT_PROPOSER (err u405))
(define-constant ERR_NOT_MEMBER (err u406))

(define-data-var amendment-counter uint u0)

(define-map amendments
  uint
  {
    proposal-id: uint,
    suggester: principal,
    field-to-amend: (string-ascii 20),
    new-value: (string-ascii 500),
    reason: (string-ascii 200),
    applied: bool,
    applied-at: (optional uint),
    suggested-at: uint
  }
)

(define-map proposal-amendments
  uint
  {
    total-suggestions: uint,
    applied-amendments: uint,
    last-amendment: uint
  }
)

(define-public (suggest-amendment
  (proposal-id uint)
  (field-to-amend (string-ascii 20))
  (new-value (string-ascii 500))
  (reason (string-ascii 200))
)
  (let
    (
      (amendment-id (+ (var-get amendment-counter) u1))
      (proposal (unwrap! (contract-call? .Grant-Distribution-DAO get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (member-info (contract-call? .Grant-Distribution-DAO get-member-info tx-sender))
    )
    (asserts! (get is-member member-info) ERR_NOT_MEMBER)
    (asserts! (< stacks-block-height (get voting-end-height proposal)) ERR_VOTING_ENDED)

    (map-set amendments amendment-id
      {
        proposal-id: proposal-id,
        suggester: tx-sender,
        field-to-amend: field-to-amend,
        new-value: new-value,
        reason: reason,
        applied: false,
        applied-at: none,
        suggested-at: stacks-block-height
      }
    )

    (var-set amendment-counter amendment-id)
    (update-proposal-amendment-count proposal-id)
    (ok amendment-id)
  )
)

(define-private (update-proposal-amendment-count (proposal-id uint))
  (let
    (
      (current-data (default-to 
        { total-suggestions: u0, applied-amendments: u0, last-amendment: u0 }
        (map-get? proposal-amendments proposal-id)
      ))
    )
    (map-set proposal-amendments proposal-id
      (merge current-data 
        { 
          total-suggestions: (+ (get total-suggestions current-data) u1),
          last-amendment: (var-get amendment-counter)
        }
      )
    )
    proposal-id
  )
)

(define-public (apply-amendment (amendment-id uint))
  (let
    (
      (amendment (unwrap! (map-get? amendments amendment-id) ERR_AMENDMENT_NOT_FOUND))
      (proposal (unwrap! (contract-call? .Grant-Distribution-DAO get-proposal (get proposal-id amendment)) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_NOT_PROPOSER)
    (asserts! (< stacks-block-height (get voting-end-height proposal)) ERR_VOTING_ENDED)
    (asserts! (not (get applied amendment)) ERR_ALREADY_APPLIED)

    (map-set amendments amendment-id
      (merge amendment 
        { 
          applied: true,
          applied-at: (some stacks-block-height)
        }
      )
    )

    (match (map-get? proposal-amendments (get proposal-id amendment))
      current-data
        (map-set proposal-amendments (get proposal-id amendment)
          (merge current-data { applied-amendments: (+ (get applied-amendments current-data) u1) })
        )
      true
    )
    (ok true)
  )
)

(define-read-only (get-amendment (amendment-id uint))
  (map-get? amendments amendment-id)
)

(define-read-only (get-proposal-amendment-summary (proposal-id uint))
  (map-get? proposal-amendments proposal-id)
)

(define-read-only (get-amendment-status (amendment-id uint))
  (match (map-get? amendments amendment-id)
    amendment
      (if (get applied amendment)
        "applied"
        "pending"
      )
    "not-found"
  )
)
