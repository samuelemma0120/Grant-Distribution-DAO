(define-constant ERR_NOT_MEMBER (err u500))
(define-constant ERR_INVALID_DELEGATE (err u501))
(define-constant ERR_SELF_DELEGATION (err u502))
(define-constant ERR_NO_DELEGATION (err u503))
(define-constant ERR_ALREADY_VOTED (err u504))
(define-constant ERR_DELEGATION_EXPIRED (err u505))

(define-map delegations
  { delegator: principal, proposal-id: uint }
  {
    delegate: principal,
    expires-at: uint,
    active: bool,
    delegated-at: uint
  }
)

(define-map global-delegations
  principal
  {
    delegate: principal,
    expires-at: uint,
    active: bool,
    delegated-at: uint
  }
)

(define-map delegation-usage
  { proposal-id: uint, delegate: principal }
  {
    delegated-votes: uint,
    total-delegators: uint
  }
)

(define-public (delegate-for-proposal 
  (proposal-id uint) 
  (delegate principal) 
  (duration uint)
)
  (let
    (
      (member-info (contract-call? .Grant-Distribution-DAO get-member-info tx-sender))
      (expires-at (+ stacks-block-height duration))
    )
    (asserts! (get is-member member-info) ERR_NOT_MEMBER)
    (asserts! (not (is-eq tx-sender delegate)) ERR_SELF_DELEGATION)
    (asserts! (get is-member (contract-call? .Grant-Distribution-DAO get-member-info delegate)) ERR_INVALID_DELEGATE)
    
    (map-set delegations { delegator: tx-sender, proposal-id: proposal-id }
      {
        delegate: delegate,
        expires-at: expires-at,
        active: true,
        delegated-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (delegate-globally 
  (delegate principal) 
  (duration uint)
)
  (let
    (
      (member-info (contract-call? .Grant-Distribution-DAO get-member-info tx-sender))
      (expires-at (+ stacks-block-height duration))
    )
    (asserts! (get is-member member-info) ERR_NOT_MEMBER)
    (asserts! (not (is-eq tx-sender delegate)) ERR_SELF_DELEGATION)
    (asserts! (get is-member (contract-call? .Grant-Distribution-DAO get-member-info delegate)) ERR_INVALID_DELEGATE)
    
    (map-set global-delegations tx-sender
      {
        delegate: delegate,
        expires-at: expires-at,
        active: true,
        delegated-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (revoke-delegation (proposal-id uint))
  (let
    (
      (delegation (unwrap! (map-get? delegations { delegator: tx-sender, proposal-id: proposal-id }) ERR_NO_DELEGATION))
    )
    (map-set delegations { delegator: tx-sender, proposal-id: proposal-id }
      (merge delegation { active: false })
    )
    (ok true)
  )
)

(define-public (revoke-global-delegation)
  (let
    (
      (delegation (unwrap! (map-get? global-delegations tx-sender) ERR_NO_DELEGATION))
    )
    (map-set global-delegations tx-sender
      (merge delegation { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-delegation (delegator principal) (proposal-id uint))
  (map-get? delegations { delegator: delegator, proposal-id: proposal-id })
)

(define-read-only (get-global-delegation (delegator principal))
  (map-get? global-delegations delegator)
)

(define-read-only (get-active-delegate (delegator principal) (proposal-id uint))
  (match (map-get? delegations { delegator: delegator, proposal-id: proposal-id })
    specific-delegation
      (if (and (get active specific-delegation) (< stacks-block-height (get expires-at specific-delegation)))
        (some (get delegate specific-delegation))
        (match (map-get? global-delegations delegator)
          global-delegation
            (if (and (get active global-delegation) (< stacks-block-height (get expires-at global-delegation)))
              (some (get delegate global-delegation))
              none
            )
          none
        )
      )
    (match (map-get? global-delegations delegator)
      global-delegation
        (if (and (get active global-delegation) (< stacks-block-height (get expires-at global-delegation)))
          (some (get delegate global-delegation))
          none
        )
      none
    )
  )
)

(define-read-only (get-delegation-stats (proposal-id uint) (delegate principal))
  (map-get? delegation-usage { proposal-id: proposal-id, delegate: delegate })
)
