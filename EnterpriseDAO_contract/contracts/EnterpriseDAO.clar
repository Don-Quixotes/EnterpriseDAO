;; title: EnterpriseDAO
;; version: 1.0.0
;; summary: Enterprise governance protocol for organizational policy adoption
;; description: Enables stakeholder voting on proposals with execution timelocks for strategic planning and policy decisions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-not-passed (err u105))
(define-constant err-timelock-active (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-threshold (err u108))
(define-constant err-no-voting-power (err u109))

;; Proposal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-EXPIRED u5)

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-data-var timelock-period uint u144) ;; ~1 day in blocks
(define-data-var quorum-threshold uint u5000) ;; 50% in basis points (10000 = 100%)
(define-data-var approval-threshold uint u6000) ;; 60% approval required

;; Data Maps

;; Stakeholder voting power
(define-map stakeholders principal uint)

;; Proposal data structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    start-block: uint,
    end-block: uint,
    timelock-end: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    executed: bool
  }
)

;; Track individual votes
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, power: uint}
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-voting-power (stakeholder principal))
  (default-to u0 (map-get? stakeholders stakeholder))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

(define-read-only (get-timelock-period)
  (ok (var-get timelock-period))
)

(define-read-only (get-quorum-threshold)
  (ok (var-get quorum-threshold))
)

(define-read-only (get-approval-threshold)
  (ok (var-get approval-threshold))
)

(define-read-only (calculate-total-votes (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (+ (get votes-for proposal) (get votes-against proposal)))
    (err err-not-found)
  )
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (get status proposal))
    (err err-not-found)
  )
)

(define-read-only (is-proposal-active (proposal-id uint) (current-height uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and
      (>= current-height (get start-block proposal))
      (<= current-height (get end-block proposal))
      (is-eq (get status proposal) STATUS-ACTIVE)
    ))
    (err err-not-found)
  )
)

;; Private functions

(define-private (calculate-quorum-met (votes-for uint) (votes-against uint))
  (let
    (
      (total-votes (+ votes-for votes-against))
      (total-power (fold + (map get-stakeholder-power (get-all-stakeholders)) u0))
    )
    (>= (* total-votes u10000) (* total-power (var-get quorum-threshold)))
  )
)

(define-private (calculate-approval-met (votes-for uint) (votes-against uint))
  (let
    ((total-votes (+ votes-for votes-against)))
    (and
      (> total-votes u0)
      (>= (* votes-for u10000) (* total-votes (var-get approval-threshold)))
    )
  )
)

(define-private (get-stakeholder-power (stakeholder principal))
  (default-to u0 (map-get? stakeholders stakeholder))
)

(define-private (get-all-stakeholders)
  ;; This is a simplified version - in production you'd maintain a list
  (list tx-sender contract-owner)
)

;; Public functions

;; Grant or update voting power to stakeholders (owner only)
(define-public (set-voting-power (stakeholder principal) (power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set stakeholders stakeholder power))
  )
)

;; Update governance parameters (owner only)
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set voting-period new-period))
  )
)

(define-public (set-timelock-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set timelock-period new-period))
  )
)

(define-public (set-quorum-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u10000) err-invalid-threshold)
    (ok (var-set quorum-threshold new-threshold))
  )
)

(define-public (set-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u10000) err-invalid-threshold)
    (ok (var-set approval-threshold new-threshold))
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
)
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (voting-power (get-voting-power tx-sender))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height (var-get voting-period)))
    )
    (asserts! (> voting-power u0) err-no-voting-power)
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      start-block: start-block,
      end-block: end-block,
      timelock-end: u0,
      votes-for: u0,
      votes-against: u0,
      status: STATUS-ACTIVE,
      executed: false
    })
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voting-power (get-voting-power tx-sender))
      (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
    )
    (asserts! (> voting-power u0) err-no-voting-power)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (>= stacks-block-height (get start-block proposal)) err-not-found)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) err-unauthorized)

    ;; Record the vote
    (map-set votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote-for, power: voting-power}
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id (merge proposal {
        votes-for: (+ (get votes-for proposal) voting-power)
      }))
      (map-set proposals proposal-id (merge proposal {
        votes-against: (+ (get votes-against proposal) voting-power)
      }))
    )
    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) err-unauthorized)

    (if (and
          (calculate-quorum-met votes-for votes-against)
          (calculate-approval-met votes-for votes-against))
      ;; Proposal passed - activate timelock
      (ok (map-set proposals proposal-id (merge proposal {
        status: STATUS-PASSED,
        timelock-end: (+ stacks-block-height (var-get timelock-period))
      })))
      ;; Proposal rejected
      (ok (map-set proposals proposal-id (merge proposal {
        status: STATUS-REJECTED
      })))
    )
  )
)

;; Execute a passed proposal after timelock expires
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-eq (get status proposal) STATUS-PASSED) err-proposal-not-passed)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (> stacks-block-height (get timelock-end proposal)) err-timelock-active)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal {
      status: STATUS-EXECUTED,
      executed: true
    }))

    ;; In a real implementation, this would trigger specific actions
    ;; based on the proposal type (policy changes, fund transfers, etc.)
    (ok true)
  )
)

;; Cancel a proposal (proposer or owner only)
(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (or
      (is-eq tx-sender (get proposer proposal))
      (is-eq tx-sender contract-owner)
    ) err-unauthorized)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) err-unauthorized)

    (ok (map-set proposals proposal-id (merge proposal {
      status: STATUS-EXPIRED
    })))
  )
)
