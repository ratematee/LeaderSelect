;; title: LeaderSelect
;; version: 1.0.0
;; summary: Executive appointment protocol with stakeholder consensus
;; description: A smart contract that enables stakeholders to propose, vote on,
;;              and appoint executives through a consensus-based voting mechanism.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))
(define-constant ERR-NOT-STAKEHOLDER (err u106))
(define-constant ERR-ALREADY-EXECUTIVE (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant QUORUM-THRESHOLD u51) ;; 51% quorum required

;; Data variables
(define-data-var proposal-count uint u0)
(define-data-var stakeholder-count uint u0)
(define-data-var current-executive (optional principal) none)

;; Data maps

;; Stakeholders registry - tracks registered stakeholders who can vote
(define-map stakeholders principal bool)

;; Proposals for executive appointments
(define-map proposals
  uint
  {
    candidate: principal,
    proposer: principal,
    created-at: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    description: (string-ascii 256)
  }
)

;; Track who has voted on which proposal
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool}
)

;; Track executive history
(define-map executive-history
  principal
  {
    appointed-at: uint,
    appointed-by-proposal: uint
  }
)

;; Private functions

;; Calculate if quorum is reached
(define-private (has-quorum (yes-votes uint) (no-votes uint))
  (let
    (
      (total-votes (+ yes-votes no-votes))
      (total-stakeholders (var-get stakeholder-count))
    )
    (and
      (> total-stakeholders u0)
      (>= (* total-votes u100) (* total-stakeholders QUORUM-THRESHOLD))
    )
  )
)

;; Check if proposal voting period is active
(define-private (is-proposal-active (created-at uint))
  (<= stacks-block-height (+ created-at VOTING-PERIOD))
)

;; Read-only functions

;; Get current executive
(define-read-only (get-current-executive)
  (var-get current-executive)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (var-get proposal-count)
)

;; Get stakeholder count
(define-read-only (get-stakeholder-count)
  (var-get stakeholder-count)
)

;; Check if address is stakeholder
(define-read-only (is-stakeholder (address principal))
  (default-to false (map-get? stakeholders address))
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get executive history
(define-read-only (get-executive-history (executive principal))
  (map-get? executive-history executive)
)

;; Check if proposal passed
(define-read-only (has-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (has-quorum (get yes-votes proposal) (get no-votes proposal))
        (> (get yes-votes proposal) (get no-votes proposal))
      )
    false
  )
)

;; Public functions

;; Register as a stakeholder (initially open, can be restricted by owner)
(define-public (register-stakeholder)
  (let
    (
      (sender tx-sender)
    )
    (asserts! (not (is-stakeholder sender)) ERR-NOT-AUTHORIZED)
    (map-set stakeholders sender true)
    (var-set stakeholder-count (+ (var-get stakeholder-count) u1))
    (ok true)
  )
)

;; Remove stakeholder (only contract owner)
(define-public (remove-stakeholder (stakeholder principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-stakeholder stakeholder) ERR-NOT-STAKEHOLDER)
    (map-delete stakeholders stakeholder)
    (var-set stakeholder-count (- (var-get stakeholder-count) u1))
    (ok true)
  )
)

;; Create a proposal to appoint an executive
(define-public (propose-executive (candidate principal) (description (string-ascii 256)))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
    )
    (asserts! (is-stakeholder tx-sender) ERR-NOT-STAKEHOLDER)

    (map-set proposals proposal-id {
      candidate: candidate,
      proposer: tx-sender,
      created-at: stacks-block-height,
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      description: description
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter tx-sender)
    )
    ;; Validations
    (asserts! (is-stakeholder voter) ERR-NOT-STAKEHOLDER)
    (asserts! (not (has-voted proposal-id voter)) ERR-ALREADY-VOTED)
    (asserts! (is-proposal-active (get created-at proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

    ;; Record vote
    (map-set votes {proposal-id: proposal-id, voter: voter} {vote: support})

    ;; Update vote counts
    (map-set proposals proposal-id
      (merge proposal {
        yes-votes: (if support (+ (get yes-votes proposal) u1) (get yes-votes proposal)),
        no-votes: (if support (get no-votes proposal) (+ (get no-votes proposal) u1))
      })
    )

    (ok true)
  )
)

;; Execute a passed proposal to appoint the executive
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Validations
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    (asserts! (not (is-proposal-active (get created-at proposal))) ERR-PROPOSAL-EXPIRED)
    (asserts! (has-quorum (get yes-votes proposal) (get no-votes proposal)) ERR-INSUFFICIENT-VOTES)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR-INSUFFICIENT-VOTES)

    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal {executed: true}))

    ;; Appoint new executive
    (var-set current-executive (some (get candidate proposal)))

    ;; Record in history
    (map-set executive-history (get candidate proposal) {
      appointed-at: stacks-block-height,
      appointed-by-proposal: proposal-id
    })

    (ok (get candidate proposal))
  )
)

;; Remove current executive (only by contract owner or through consensus)
(define-public (remove-executive)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set current-executive none)
    (ok true)
  )
)
