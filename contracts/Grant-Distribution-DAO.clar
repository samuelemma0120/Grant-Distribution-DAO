(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_VOTED (err u102))
(define-constant ERR_VOTING_ENDED (err u103))
(define-constant ERR_VOTING_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_NOT_MEMBER (err u107))
(define-constant ERR_ALREADY_EXECUTED (err u108))
(define-constant ERR_MILESTONE_NOT_FOUND (err u109))
(define-constant ERR_MILESTONE_ALREADY_APPROVED (err u110))
(define-constant ERR_MILESTONES_NOT_SET (err u111))
(define-constant ERR_MILESTONE_VOTING_ENDED (err u112))

(define-data-var milestone-counter uint u0)

(define-data-var proposal-counter uint u0)
(define-data-var member-counter uint u0)
(define-data-var treasury-balance uint u0)

(define-map members principal bool)
(define-map member-voting-power principal uint)

(define-map proposals
  uint
  {
    id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    recipient: principal,
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    voting-end-height: uint,
    executed: bool,
    created-at: uint
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

(define-public (add-member (member principal) (voting-power uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> voting-power u0) ERR_INVALID_AMOUNT)
    (map-set members member true)
    (map-set member-voting-power member voting-power)
    (var-set member-counter (+ (var-get member-counter) u1))
    (ok true)
  )
)

(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-delete members member)
    (map-delete member-voting-power member)
    (var-set member-counter (- (var-get member-counter) u1))
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount uint)
  (recipient principal)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (voting-end-height (+ stacks-block-height u144))
    )
    (asserts! (default-to false (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get treasury-balance)) ERR_INSUFFICIENT_FUNDS)
    
    (map-set proposals proposal-id
      {
        id: proposal-id,
        title: title,
        description: description,
        amount: amount,
        recipient: recipient,
        proposer: tx-sender,
        votes-for: u0,
        votes-against: u0,
        voting-end-height: voting-end-height,
        executed: false,
        created-at: stacks-block-height
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (voter-power (default-to u0 (map-get? member-voting-power tx-sender)))
      (vote-key { proposal-id: proposal-id, voter: tx-sender })
    )
    (asserts! (default-to false (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (is-none (map-get? proposal-votes vote-key)) ERR_ALREADY_VOTED)
    (asserts! (< stacks-block-height (get voting-end-height proposal)) ERR_VOTING_ENDED)
    
    (map-set proposal-votes vote-key
      { vote: vote-for, voting-power: voter-power }
    )
    
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
      )
    )
    
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (>= stacks-block-height (get voting-end-height proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (>= (var-get treasury-balance) (get amount proposal)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    
    (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))
    
    (map-set proposals proposal-id
      (merge proposal { executed: true })
    )
    
    (ok true)
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-member-info (member principal))
  {
    is-member: (default-to false (map-get? members member)),
    voting-power: (default-to u0 (map-get? member-voting-power member))
  }
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

(define-read-only (get-member-count)
  (var-get member-counter)
)

(define-read-only (is-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and 
      (>= stacks-block-height (get voting-end-height proposal))
      (> (get votes-for proposal) (get votes-against proposal))
    )
    false
  )
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal 
      (if (< stacks-block-height (get voting-end-height proposal))
        "voting"
        (if (get executed proposal)
          "executed"
          (if (> (get votes-for proposal) (get votes-against proposal))
            "passed"
            "rejected"
          )
        )
      )
    "not-found"
  )
)

(map-set members CONTRACT_OWNER true)
(map-set member-voting-power CONTRACT_OWNER u100)
(var-set member-counter u1)


(define-map proposal-milestones
  uint
  {
    proposal-id: uint,
    milestone-count: uint,
    milestones-set: bool
  }
)

(define-map milestones
  { proposal-id: uint, milestone-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 200),
    amount: uint,
    approved: bool,
    votes-for: uint,
    votes-against: uint,
    voting-end-height: uint,
    released: bool
  }
)

(define-map milestone-votes
  { proposal-id: uint, milestone-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

(define-public (setup-milestones (proposal-id uint) (milestone-data (list 5 { title: (string-ascii 100), description: (string-ascii 200), amount: uint })))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (milestone-count (len milestone-data))
      (total-amount (fold + (map get-amount milestone-data) u0))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq total-amount (get amount proposal)) ERR_INVALID_AMOUNT)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    
    (map-set proposal-milestones proposal-id
      {
        proposal-id: proposal-id,
        milestone-count: milestone-count,
        milestones-set: true
      }
    )
    
    (map setup-milestone-entry milestone-data (generate-sequence milestone-count))
    (ok true)
  )
)

(define-private (setup-milestone-entry (milestone-data { title: (string-ascii 100), description: (string-ascii 200), amount: uint }) (milestone-id uint))
  (let
    (
      (proposal-id (var-get milestone-counter))
    )
    (map-set milestones { proposal-id: proposal-id, milestone-id: milestone-id }
      {
        title: (get title milestone-data),
        description: (get description milestone-data),
        amount: (get amount milestone-data),
        approved: false,
        votes-for: u0,
        votes-against: u0,
        voting-end-height: (+ stacks-block-height u144),
        released: false
      }
    )
    milestone-id
  )
)

(define-public (vote-on-milestone (proposal-id uint) (milestone-id uint) (vote-for bool))
  (let
    (
      (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
      (voter-power (default-to u0 (map-get? member-voting-power tx-sender)))
      (vote-key { proposal-id: proposal-id, milestone-id: milestone-id, voter: tx-sender })
    )
    (asserts! (default-to false (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (is-none (map-get? milestone-votes vote-key)) ERR_ALREADY_VOTED)
    (asserts! (< stacks-block-height (get voting-end-height milestone)) ERR_MILESTONE_VOTING_ENDED)
    (asserts! (not (get approved milestone)) ERR_MILESTONE_ALREADY_APPROVED)
    
    (map-set milestone-votes vote-key
      { vote: vote-for, voting-power: voter-power }
    )
    
    (if vote-for
      (map-set milestones { proposal-id: proposal-id, milestone-id: milestone-id }
        (merge milestone { votes-for: (+ (get votes-for milestone) voter-power) })
      )
      (map-set milestones { proposal-id: proposal-id, milestone-id: milestone-id }
        (merge milestone { votes-against: (+ (get votes-against milestone) voter-power) })
      )
    )
    
    (ok true)
  )
)

(define-public (release-milestone-funds (proposal-id uint) (milestone-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    )
    (asserts! (>= stacks-block-height (get voting-end-height milestone)) ERR_VOTING_ACTIVE)
    (asserts! (> (get votes-for milestone) (get votes-against milestone)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get released milestone)) ERR_ALREADY_EXECUTED)
    (asserts! (>= (var-get treasury-balance) (get amount milestone)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount milestone) tx-sender (get recipient proposal))))
    
    (var-set treasury-balance (- (var-get treasury-balance) (get amount milestone)))
    
    (map-set milestones { proposal-id: proposal-id, milestone-id: milestone-id }
      (merge milestone { approved: true, released: true })
    )
    
    (ok true)
  )
)

(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
  (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

(define-read-only (get-proposal-milestones (proposal-id uint))
  (map-get? proposal-milestones proposal-id)
)

(define-private (get-amount (milestone-data { title: (string-ascii 100), description: (string-ascii 200), amount: uint }))
  (get amount milestone-data)
)

(define-private (generate-sequence (max-val uint))
  (list u1 u2 u3 u4 u5)
)