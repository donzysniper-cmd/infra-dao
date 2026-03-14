;; Infrastructure DAO - City Infrastructure Maintenance Tracking & Funding
;; A decentralized system for managing city infrastructure maintenance projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-voting-ended (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-not-active (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-project-not-found (err u107))
(define-constant err-unauthorized (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-proposal-not-approved (err u110))

;; Proposal status constants
(define-constant status-active "active")
(define-constant status-approved "approved")
(define-constant status-rejected "rejected")
(define-constant status-executed "executed")
(define-constant status-completed "completed")

;; Data structures
(define-data-var proposal-counter uint u0)
(define-data-var project-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var dao-treasury uint u0)
(define-data-var min-quorum-percentage uint u20) ;; 20% minimum participation
(define-data-var approval-threshold uint u60)     ;; 60% approval required

;; Member data
(define-map members principal {
  voting-power: uint,
  reputation: uint,
  joined-at: uint,
  is-active: bool
})

;; Proposal data structure
(define-map proposals uint {
  id: uint,
  title: (string-ascii 100),
  description: (string-ascii 500),
  proposer: principal,
  amount-requested: uint,
  voting-ends-at: uint,
  yes-votes: uint,
  no-votes: uint,
  total-voters: uint,
  status: (string-ascii 20),
  created-at: uint,
  category: (string-ascii 50),
  priority: uint,
  location: (string-ascii 200)
})

;; Project tracking
(define-map projects uint {
  proposal-id: uint,
  contractor: (optional principal),
  start-date: (optional uint),
  completion-date: (optional uint),
  actual-cost: uint,
  progress-percentage: uint,
  milestone-count: uint,
  current-milestone: uint,
  quality-score: uint
})

;; Voting records
(define-map votes {proposal-id: uint, voter: principal} {
  vote: bool,
  voting-power: uint,
  timestamp: uint
})

;; Member voting history
(define-map member-voting-history principal {
  total-votes: uint,
  proposals-created: uint,
  projects-completed: uint
})

;; Emergency proposals (fast-track for critical infrastructure)
(define-map emergency-proposals uint {
  proposal-id: uint,
  severity-level: uint,
  approved-by-emergency-committee: bool,
  expedited-voting-period: uint
})

;; Funding allocations
(define-map funding-allocations uint {
  proposal-id: uint,
  allocated-amount: uint,
  released-amount: uint,
  remaining-amount: uint,
  milestone-payments: (list 10 uint)
})

;; Read-only functions
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-dao-stats)
  {
    total-proposals: (var-get proposal-counter),
    total-projects: (var-get project-counter),
    total-members: (var-get total-members),
    treasury-balance: (var-get dao-treasury),
    min-quorum: (var-get min-quorum-percentage),
    approval-threshold: (var-get approval-threshold)
  }
)

(define-read-only (calculate-quorum)
  (/ (* (var-get total-members) (var-get min-quorum-percentage)) u100)
)

(define-read-only (is-proposal-approved (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data 
      (let ((total-votes (+ (get yes-votes proposal-data) (get no-votes proposal-data)))
            (approval-rate (if (> total-votes u0) 
                            (/ (* (get yes-votes proposal-data) u100) total-votes) 
                            u0)))
        (and 
          (>= total-votes (calculate-quorum))
          (>= approval-rate (var-get approval-threshold))))
    false
  )
)

;; Private functions
(define-private (is-member (address principal))
  (match (map-get? members address)
    member-data (get is-active member-data)
    false
  )
)

(define-private (get-voting-power (member principal))
  (match (map-get? members member)
    member-data (get voting-power member-data)
    u0
  )
)

(define-private (update-member-reputation (member principal) (points uint))
  (match (map-get? members member)
    member-data 
      (map-set members member 
        (merge member-data {reputation: (+ (get reputation member-data) points)}))
    false
  )
)

;; Public functions

;; Initialize DAO membership
(define-public (join-dao)
  (let ((current-member (map-get? members tx-sender)))
    (if (is-none current-member)
      (begin
        (map-set members tx-sender {
          voting-power: u1,
          reputation: u100,
          joined-at: stacks-block-height,
          is-active: true
        })
        (map-set member-voting-history tx-sender {
          total-votes: u0,
          proposals-created: u0,
          projects-completed: u0
        })
        (var-set total-members (+ (var-get total-members) u1))
        (ok true))
      (err u200) ;; Already a member
    )
  )
)

;; Create a new proposal
(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount-requested uint)
  (voting-period uint)
  (category (string-ascii 50))
  (priority uint)
  (location (string-ascii 200))
)
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> amount-requested u0) err-invalid-amount)
    (let ((proposal-id (+ (var-get proposal-counter) u1)))
      (map-set proposals proposal-id {
        id: proposal-id,
        title: title,
        description: description,
        proposer: tx-sender,
        amount-requested: amount-requested,
        voting-ends-at: (+ stacks-block-height voting-period),
        yes-votes: u0,
        no-votes: u0,
        total-voters: u0,
        status: status-active,
        created-at: stacks-block-height,
        category: category,
        priority: priority,
        location: location
      })
      ;; Update member history
      (match (map-get? member-voting-history tx-sender)
        history-data
          (map-set member-voting-history tx-sender
            (merge history-data {proposals-created: (+ (get proposals-created history-data) u1)}))
        true ;; Default if no history exists
      )
      (update-member-reputation tx-sender u10)
      (var-set proposal-counter proposal-id)
      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        (voter-power (get-voting-power tx-sender))
        (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender})))
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (< stacks-block-height (get voting-ends-at proposal-data)) err-voting-ended)
    (asserts! (is-eq (get status proposal-data) status-active) err-proposal-not-active)
    (asserts! (is-none existing-vote) err-already-voted)
    
    ;; Record the vote
    (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
      vote: vote-yes,
      voting-power: voter-power,
      timestamp: stacks-block-height
    })
    
    ;; Update proposal vote counts
    (let ((updated-proposal 
            (if vote-yes
              (merge proposal-data {
                yes-votes: (+ (get yes-votes proposal-data) voter-power),
                total-voters: (+ (get total-voters proposal-data) u1)
              })
              (merge proposal-data {
                no-votes: (+ (get no-votes proposal-data) voter-power),
                total-voters: (+ (get total-voters proposal-data) u1)
              })
            )))
      (map-set proposals proposal-id updated-proposal)
      
      ;; Update member voting history
      (match (map-get? member-voting-history tx-sender)
        history-data
          (map-set member-voting-history tx-sender
            (merge history-data {total-votes: (+ (get total-votes history-data) u1)}))
        true
      )
      (update-member-reputation tx-sender u5)
      (ok true)
    )
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (> stacks-block-height (get voting-ends-at proposal-data)) err-voting-ended)
    (asserts! (is-eq (get status proposal-data) status-active) err-proposal-not-active)
    (asserts! (is-proposal-approved proposal-id) err-proposal-not-approved)
    
    ;; Update proposal status
    (map-set proposals proposal-id 
      (merge proposal-data {status: status-approved}))
    
    ;; Create project entry
    (let ((project-id (+ (var-get project-counter) u1)))
      (map-set projects project-id {
        proposal-id: proposal-id,
        contractor: none,
        start-date: none,
        completion-date: none,
        actual-cost: u0,
        progress-percentage: u0,
        milestone-count: u0,
        current-milestone: u0,
        quality-score: u0
      })
      (var-set project-counter project-id)
      (ok project-id)
    )
  )
)

;; Fund an approved project
(define-public (fund-project (proposal-id uint))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal-data) status-approved) err-proposal-not-approved)
    (asserts! (>= (var-get dao-treasury) (get amount-requested proposal-data)) err-insufficient-funds)
    
    ;; Set up funding allocation
    (map-set funding-allocations proposal-id {
      proposal-id: proposal-id,
      allocated-amount: (get amount-requested proposal-data),
      released-amount: u0,
      remaining-amount: (get amount-requested proposal-data),
      milestone-payments: (list)
    })
    
    ;; Update treasury
    (var-set dao-treasury (- (var-get dao-treasury) (get amount-requested proposal-data)))
    
    ;; Update proposal status
    (map-set proposals proposal-id 
      (merge proposal-data {status: status-executed}))
    
    (ok true)
  )
)

;; Assign contractor to project
(define-public (assign-contractor (project-id uint) (contractor principal))
  (let ((project-data (unwrap! (map-get? projects project-id) err-project-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (get contractor project-data)) err-unauthorized)
    
    (map-set projects project-id 
      (merge project-data {
        contractor: (some contractor),
        start-date: (some stacks-block-height)
      }))
    (ok true)
  )
)

;; Update project progress
(define-public (update-project-progress (project-id uint) (progress uint) (milestone uint))
  (let ((project-data (unwrap! (map-get? projects project-id) err-project-not-found)))
    (asserts! (is-some (get contractor project-data)) err-unauthorized)
    (asserts! (is-eq tx-sender (unwrap-panic (get contractor project-data))) err-unauthorized)
    (asserts! (<= progress u100) err-invalid-amount)
    
    (map-set projects project-id 
      (merge project-data {
        progress-percentage: progress,
        current-milestone: milestone
      }))
    (ok true)
  )
)

;; Complete project
(define-public (complete-project (project-id uint) (quality-score uint))
  (let ((project-data (unwrap! (map-get? projects project-id) err-project-not-found))
        (proposal-data (unwrap! (map-get? proposals (get proposal-id project-data)) err-proposal-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (get progress-percentage project-data) u100) err-unauthorized)
    (asserts! (<= quality-score u100) err-invalid-amount)
    
    ;; Update project completion
    (map-set projects project-id 
      (merge project-data {
        completion-date: (some stacks-block-height),
        quality-score: quality-score
      }))
    
    ;; Update proposal status
    (map-set proposals (get proposal-id project-data)
      (merge proposal-data {status: status-completed}))
    
    ;; Update contractor reputation if exists
    (match (get contractor project-data)
      contractor-address
        (update-member-reputation contractor-address (+ u50 (/ quality-score u2)))
      true
    )
    
    (ok true)
  )
)

;; Add funds to DAO treasury
(define-public (add-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set dao-treasury (+ (var-get dao-treasury) amount))
    (ok true)
  )
)

;; Administrative functions
(define-public (set-quorum-percentage (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (<= new-percentage u100) (>= new-percentage u1)) err-invalid-amount)
    (var-set min-quorum-percentage new-percentage)
    (ok true)
  )
)

(define-public (set-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (<= new-threshold u100) (>= new-threshold u51)) err-invalid-amount)
    (var-set approval-threshold new-threshold)
    (ok true)
  )
)

;; Emergency proposal system
(define-public (create-emergency-proposal (proposal-id uint) (severity uint))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= severity u1) (<= severity u5)) err-invalid-amount)
    
    (map-set emergency-proposals proposal-id {
      proposal-id: proposal-id,
      severity-level: severity,
      approved-by-emergency-committee: false,
      expedited-voting-period: (/ u1440 severity) ;; Shorter period for higher severity
    })
    (ok true)
  )
)

;; Initialize contract
(begin
  (var-set dao-treasury u0)
  (var-set total-members u0)
  (var-set proposal-counter u0)
  (var-set project-counter u0)
)

;; title: infra-dao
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

