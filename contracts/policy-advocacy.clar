;; Policy Advocacy Contract
;; Facilitates policy advocacy, economic impact measurement, and solidarity economy coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-data (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-invalid-status (err u205))
(define-constant err-invalid-vote (err u206))

;; Data Variables
(define-data-var policy-proposal-count uint u0)
(define-data-var campaign-count uint u0)
(define-data-var impact-report-count uint u0)
(define-data-var research-document-count uint u0)
(define-data-var initiative-count uint u0)

;; Data Maps
(define-map policy-proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    proposer: principal,
    target-legislation: (string-ascii 100),
    status: (string-ascii 20),
    support-count: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map proposal-supporters
  { proposal-id: uint, supporter: principal }
  {
    supported-at: uint,
    contribution: uint
  }
)

(define-map advocacy-campaigns
  uint
  {
    name: (string-ascii 100),
    organizer: principal,
    policy-proposal-id: uint,
    goal: (string-ascii 200),
    participant-count: uint,
    status: (string-ascii 20),
    start-date: uint,
    end-date: (optional uint)
  }
)

(define-map campaign-participants
  { campaign-id: uint, participant: principal }
  {
    joined-at: uint,
    role: (string-ascii 50),
    activities-completed: uint
  }
)

(define-map impact-reports
  uint
  {
    initiative-id: uint,
    reporter: principal,
    report-period: (string-ascii 50),
    jobs-created: uint,
    economic-value: uint,
    participants-served: uint,
    community-benefit: (string-ascii 200),
    created-at: uint
  }
)

(define-map research-documents
  uint
  {
    title: (string-ascii 100),
    document-type: (string-ascii 50),
    researcher: principal,
    topic: (string-ascii 100),
    findings: (string-ascii 300),
    replication-potential: (string-ascii 100),
    published-at: uint,
    citations: uint
  }
)

(define-map solidarity-initiatives
  uint
  {
    name: (string-ascii 100),
    coordinator: principal,
    initiative-type: (string-ascii 50),
    description: (string-ascii 200),
    member-count: uint,
    partner-initiatives: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map initiative-partnerships
  { initiative-id-1: uint, initiative-id-2: uint }
  {
    established-at: uint,
    partnership-type: (string-ascii 50),
    active: bool
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voted-at: uint
  }
)

;; Private Functions
(define-private (is-campaign-participant (campaign-id uint) (participant principal))
  (is-some (map-get? campaign-participants { campaign-id: campaign-id, participant: participant }))
)

(define-private (is-proposal-supporter (proposal-id uint) (supporter principal))
  (is-some (map-get? proposal-supporters { proposal-id: proposal-id, supporter: supporter }))
)

;; Public Functions

;; Create policy proposal
(define-public (create-policy-proposal
    (title (string-ascii 100))
    (description (string-ascii 300))
    (target-legislation (string-ascii 100))
  )
  (let
    (
      (new-id (+ (var-get policy-proposal-count) u1))
    )
    (map-set policy-proposals new-id
      {
        title: title,
        description: description,
        proposer: tx-sender,
        target-legislation: target-legislation,
        status: "draft",
        support-count: u0,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    (var-set policy-proposal-count new-id)
    (ok new-id)
  )
)

;; Support policy proposal
(define-public (support-proposal (proposal-id uint) (contribution uint))
  (let
    (
      (proposal (unwrap! (map-get? policy-proposals proposal-id) err-not-found))
    )
    (asserts! (not (is-proposal-supporter proposal-id tx-sender)) err-already-exists)
    (map-set proposal-supporters { proposal-id: proposal-id, supporter: tx-sender }
      {
        supported-at: stacks-block-height,
        contribution: contribution
      }
    )
    (map-set policy-proposals proposal-id
      (merge proposal
        {
          support-count: (+ (get support-count proposal) u1),
          updated-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-value bool))
  (let
    (
      (proposal (unwrap! (map-get? policy-proposals proposal-id) err-not-found))
    )
    (asserts! (is-proposal-supporter proposal-id tx-sender) err-unauthorized)
    (map-set proposal-votes { proposal-id: proposal-id, voter: tx-sender }
      {
        vote: vote-value,
        voted-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Create advocacy campaign
(define-public (create-advocacy-campaign
    (name (string-ascii 100))
    (policy-proposal-id uint)
    (goal (string-ascii 200))
  )
  (let
    (
      (new-id (+ (var-get campaign-count) u1))
    )
    (asserts! (is-some (map-get? policy-proposals policy-proposal-id)) err-not-found)
    (map-set advocacy-campaigns new-id
      {
        name: name,
        organizer: tx-sender,
        policy-proposal-id: policy-proposal-id,
        goal: goal,
        participant-count: u1,
        status: "active",
        start-date: stacks-block-height,
        end-date: none
      }
    )
    (map-set campaign-participants { campaign-id: new-id, participant: tx-sender }
      {
        joined-at: stacks-block-height,
        role: "organizer",
        activities-completed: u0
      }
    )
    (var-set campaign-count new-id)
    (ok new-id)
  )
)

;; Join advocacy campaign
(define-public (join-campaign (campaign-id uint) (role (string-ascii 50)))
  (let
    (
      (campaign (unwrap! (map-get? advocacy-campaigns campaign-id) err-not-found))
    )
    (asserts! (not (is-campaign-participant campaign-id tx-sender)) err-already-exists)
    (asserts! (is-eq (get status campaign) "active") err-invalid-status)
    (map-set campaign-participants { campaign-id: campaign-id, participant: tx-sender }
      {
        joined-at: stacks-block-height,
        role: role,
        activities-completed: u0
      }
    )
    (map-set advocacy-campaigns campaign-id
      (merge campaign { participant-count: (+ (get participant-count campaign) u1) })
    )
    (ok true)
  )
)

;; Submit impact report
(define-public (submit-impact-report
    (initiative-id uint)
    (report-period (string-ascii 50))
    (jobs-created uint)
    (economic-value uint)
    (participants-served uint)
    (community-benefit (string-ascii 200))
  )
  (let
    (
      (new-report-id (+ (var-get impact-report-count) u1))
    )
    (asserts! (is-some (map-get? solidarity-initiatives initiative-id)) err-not-found)
    (map-set impact-reports new-report-id
      {
        initiative-id: initiative-id,
        reporter: tx-sender,
        report-period: report-period,
        jobs-created: jobs-created,
        economic-value: economic-value,
        participants-served: participants-served,
        community-benefit: community-benefit,
        created-at: stacks-block-height
      }
    )
    (var-set impact-report-count new-report-id)
    (ok new-report-id)
  )
)

;; Publish research document
(define-public (publish-research
    (title (string-ascii 100))
    (document-type (string-ascii 50))
    (topic (string-ascii 100))
    (findings (string-ascii 300))
    (replication-potential (string-ascii 100))
  )
  (let
    (
      (new-doc-id (+ (var-get research-document-count) u1))
    )
    (map-set research-documents new-doc-id
      {
        title: title,
        document-type: document-type,
        researcher: tx-sender,
        topic: topic,
        findings: findings,
        replication-potential: replication-potential,
        published-at: stacks-block-height,
        citations: u0
      }
    )
    (var-set research-document-count new-doc-id)
    (ok new-doc-id)
  )
)

;; Register solidarity initiative
(define-public (register-initiative
    (name (string-ascii 100))
    (initiative-type (string-ascii 50))
    (description (string-ascii 200))
  )
  (let
    (
      (new-id (+ (var-get initiative-count) u1))
    )
    (map-set solidarity-initiatives new-id
      {
        name: name,
        coordinator: tx-sender,
        initiative-type: initiative-type,
        description: description,
        member-count: u1,
        partner-initiatives: u0,
        status: "active",
        created-at: stacks-block-height
      }
    )
    (var-set initiative-count new-id)
    (ok new-id)
  )
)

;; Establish initiative partnership
(define-public (establish-partnership
    (initiative-id-1 uint)
    (initiative-id-2 uint)
    (partnership-type (string-ascii 50))
  )
  (let
    (
      (init1 (unwrap! (map-get? solidarity-initiatives initiative-id-1) err-not-found))
      (init2 (unwrap! (map-get? solidarity-initiatives initiative-id-2) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get coordinator init1)) (is-eq tx-sender (get coordinator init2))) err-unauthorized)
    (map-set initiative-partnerships { initiative-id-1: initiative-id-1, initiative-id-2: initiative-id-2 }
      {
        established-at: stacks-block-height,
        partnership-type: partnership-type,
        active: true
      }
    )
    (map-set solidarity-initiatives initiative-id-1
      (merge init1 { partner-initiatives: (+ (get partner-initiatives init1) u1) })
    )
    (map-set solidarity-initiatives initiative-id-2
      (merge init2 { partner-initiatives: (+ (get partner-initiatives init2) u1) })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-policy-proposal (proposal-id uint))
  (map-get? policy-proposals proposal-id)
)

(define-read-only (get-advocacy-campaign (campaign-id uint))
  (map-get? advocacy-campaigns campaign-id)
)

(define-read-only (get-impact-report (report-id uint))
  (map-get? impact-reports report-id)
)

(define-read-only (get-research-document (doc-id uint))
  (map-get? research-documents doc-id)
)

(define-read-only (get-solidarity-initiative (initiative-id uint))
  (map-get? solidarity-initiatives initiative-id)
)

(define-read-only (get-partnership (initiative-id-1 uint) (initiative-id-2 uint))
  (map-get? initiative-partnerships { initiative-id-1: initiative-id-1, initiative-id-2: initiative-id-2 })
)

(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-policy-proposal-count)
  (ok (var-get policy-proposal-count))
)

(define-read-only (get-campaign-count)
  (ok (var-get campaign-count))
)

(define-read-only (get-initiative-count)
  (ok (var-get initiative-count))
)

;; title: policy-advocacy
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

