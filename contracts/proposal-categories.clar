(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u300))
(define-constant ERR_INVALID_CATEGORY (err u301))
(define-constant ERR_ALREADY_COMMITTEE_MEMBER (err u302))
(define-constant ERR_NOT_COMMITTEE_MEMBER (err u303))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u304))
(define-constant ERR_ALREADY_REVIEWED (err u305))
(define-constant ERR_INVALID_RECOMMENDATION (err u306))

(define-constant CATEGORY_RESEARCH u1)
(define-constant CATEGORY_ARTS u2)
(define-constant CATEGORY_SOCIAL_IMPACT u3)
(define-constant CATEGORY_TECHNOLOGY u4)
(define-constant CATEGORY_EDUCATION u5)

(define-map categories
  uint
  { 
    name: (string-ascii 50),
    description: (string-ascii 200),
    active: bool,
    committee-size: uint
  }
)

(define-map committee-members
  { category: uint, member: principal }
  { expertise-level: uint, appointed-at: uint }
)

(define-map proposal-categories
  uint
  {
    category: uint,
    committee-reviews: uint,
    committee-recommendation: uint,
    review-deadline: uint,
    categorized-at: uint
  }
)

(define-map committee-reviews
  { proposal-id: uint, reviewer: principal }
  {
    recommendation: uint,
    expertise-weight: uint,
    review-notes: (string-ascii 200),
    submitted-at: uint
  }
)

(define-public (initialize-categories)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set categories CATEGORY_RESEARCH { name: "Research", description: "Scientific research and academic studies", active: true, committee-size: u0 })
    (map-set categories CATEGORY_ARTS { name: "Arts", description: "Creative projects and cultural initiatives", active: true, committee-size: u0 })
    (map-set categories CATEGORY_SOCIAL_IMPACT { name: "Social Impact", description: "Community development and social programs", active: true, committee-size: u0 })
    (map-set categories CATEGORY_TECHNOLOGY { name: "Technology", description: "Innovation and technological advancement", active: true, committee-size: u0 })
    (map-set categories CATEGORY_EDUCATION { name: "Education", description: "Educational programs and learning initiatives", active: true, committee-size: u0 })
    (ok true)
  )
)

(define-public (assign-committee-member (category uint) (member principal) (expertise-level uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? categories category)) ERR_INVALID_CATEGORY)
    (asserts! (<= expertise-level u10) ERR_INVALID_RECOMMENDATION)
    (asserts! (>= expertise-level u1) ERR_INVALID_RECOMMENDATION)
    (asserts! (is-none (map-get? committee-members { category: category, member: member })) ERR_ALREADY_COMMITTEE_MEMBER)
    
    (map-set committee-members { category: category, member: member }
      { expertise-level: expertise-level, appointed-at: stacks-block-height }
    )
    
    (match (map-get? categories category)
      cat-info
        (map-set categories category
          (merge cat-info { committee-size: (+ (get committee-size cat-info) u1) })
        )
      true
    )
    (ok true)
  )
)

(define-public (categorize-proposal (proposal-id uint) (category uint))
  (begin
    (asserts! (is-some (map-get? categories category)) ERR_INVALID_CATEGORY)
    (asserts! (is-some (contract-call? .Grant-Distribution-DAO get-proposal proposal-id)) ERR_PROPOSAL_NOT_FOUND)
    
    (map-set proposal-categories proposal-id
      {
        category: category,
        committee-reviews: u0,
        committee-recommendation: u0,
        review-deadline: (+ stacks-block-height u72),
        categorized-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (submit-committee-review 
  (proposal-id uint) 
  (recommendation uint) 
  (review-notes (string-ascii 200))
)
  (let
    (
      (proposal-cat (unwrap! (map-get? proposal-categories proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (member-info (unwrap! (map-get? committee-members { category: (get category proposal-cat), member: tx-sender }) ERR_NOT_COMMITTEE_MEMBER))
      (review-key { proposal-id: proposal-id, reviewer: tx-sender })
    )
    (asserts! (<= recommendation u10) ERR_INVALID_RECOMMENDATION)
    (asserts! (>= recommendation u1) ERR_INVALID_RECOMMENDATION)
    (asserts! (is-none (map-get? committee-reviews review-key)) ERR_ALREADY_REVIEWED)
    
    (map-set committee-reviews review-key
      {
        recommendation: recommendation,
        expertise-weight: (get expertise-level member-info),
        review-notes: review-notes,
        submitted-at: stacks-block-height
      }
    )
    
    (map-set proposal-categories proposal-id
      (merge proposal-cat { committee-reviews: (+ (get committee-reviews proposal-cat) u1) })
    )
    (ok true)
  )
)

(define-read-only (get-category-info (category uint))
  (map-get? categories category)
)

(define-read-only (get-proposal-category (proposal-id uint))
  (map-get? proposal-categories proposal-id)
)

(define-read-only (get-committee-member (category uint) (member principal))
  (map-get? committee-members { category: category, member: member })
)

(define-read-only (get-committee-review (proposal-id uint) (reviewer principal))
  (map-get? committee-reviews { proposal-id: proposal-id, reviewer: reviewer })
)

(define-read-only (is-committee-member (category uint) (member principal))
  (is-some (map-get? committee-members { category: category, member: member }))
)
