;; title: ArtDAO
;; version: 1.0.0
;; summary: Community-driven visual arts governance platform
;; description: A DAO for design selection and creative project awards featuring
;;              portfolio-based evaluation and reputation weighting

;; =========================================
;; TRAITS
;; =========================================

;; =========================================
;; CONSTANTS
;; =========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INVALID-PORTFOLIO (err u103))
(define-constant ERR-PROJECT-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-VOTING-CLOSED (err u106))
(define-constant ERR-VOTING-ACTIVE (err u107))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u108))
(define-constant ERR-SUBMISSION-NOT-FOUND (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))
(define-constant ERR-PROJECT-NOT-ACTIVE (err u111))
(define-constant ERR-SUBMISSION-PERIOD-CLOSED (err u112))
(define-constant ERR-ALREADY-SUBMITTED (err u113))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Governance parameters
(define-constant MIN-REPUTATION-TO-VOTE u10)
(define-constant MIN-REPUTATION-TO-PROPOSE u50)
(define-constant REPUTATION-DECAY-BLOCKS u52560) ;; ~1 year in blocks
(define-constant BASE-VOTE-WEIGHT u1)
(define-constant REPUTATION-PER-WIN u25)
(define-constant REPUTATION-PER-SUBMISSION u5)
(define-constant REPUTATION-PER-VOTE u1)

;; Project status constants
(define-constant STATUS-SUBMISSION u1)
(define-constant STATUS-VOTING u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; =========================================
;; DATA VARIABLES
;; =========================================

(define-data-var next-project-id uint u1)
(define-data-var next-submission-id uint u1)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var dao-active bool true)

;; =========================================
;; DATA MAPS
;; =========================================

;; Member profiles with portfolio and reputation
(define-map members
    principal
    {
        reputation: uint,
        portfolio-uri: (string-utf8 256),
        joined-block: uint,
        total-submissions: uint,
        total-wins: uint,
        total-votes-cast: uint,
        active: bool
    }
)

;; Creative projects/awards
(define-map projects
    uint
    {
        creator: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        award-amount: uint,
        submission-deadline: uint,
        voting-deadline: uint,
        status: uint,
        total-submissions: uint,
        winning-submission: uint,
        created-at: uint
    }
)

;; Project submissions
(define-map submissions
    uint
    {
        project-id: uint,
        artist: principal,
        artwork-uri: (string-utf8 256),
        description: (string-utf8 500),
        votes-received: uint,
        weighted-votes: uint,
        submitted-at: uint
    }
)

;; Track submissions per project per artist
(define-map project-submissions
    { project-id: uint, artist: principal }
    uint
)

;; Track votes: who voted for what submission
(define-map votes
    { voter: principal, submission-id: uint }
    { weight: uint, voted-at: uint }
)

;; Track if member voted in a project
(define-map project-votes
    { voter: principal, project-id: uint }
    bool
)

;; =========================================
;; PRIVATE FUNCTIONS
;; =========================================

;; Calculate vote weight based on reputation
(define-private (calculate-vote-weight (reputation uint))
    (+ BASE-VOTE-WEIGHT (/ reputation u100))
)

;; Check if caller is a member
(define-private (is-member (account principal))
    (match (map-get? members account)
        member (get active member)
        false
    )
)

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; =========================================
;; PUBLIC FUNCTIONS - MEMBERSHIP
;; =========================================

;; Register as a new DAO member with portfolio
(define-public (register-member (portfolio-uri (string-utf8 256)))
    (let
        (
            (caller tx-sender)
        )
        ;; Check not already a member
        (asserts! (is-none (map-get? members caller)) ERR-ALREADY-MEMBER)
        ;; Validate portfolio URI is not empty
        (asserts! (> (len portfolio-uri) u0) ERR-INVALID-PORTFOLIO)

        ;; Create member profile
        (map-set members caller {
            reputation: u10,
            portfolio-uri: portfolio-uri,
            joined-block: stacks-block-height,
            total-submissions: u0,
            total-wins: u0,
            total-votes-cast: u0,
            active: true
        })

        ;; Increment total members
        (var-set total-members (+ (var-get total-members) u1))

        (ok true)
    )
)

;; Update member portfolio
(define-public (update-portfolio (new-portfolio-uri (string-utf8 256)))
    (let
        (
            (caller tx-sender)
            (member (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
        )
        (asserts! (get active member) ERR-NOT-MEMBER)
        (asserts! (> (len new-portfolio-uri) u0) ERR-INVALID-PORTFOLIO)

        (map-set members caller (merge member { portfolio-uri: new-portfolio-uri }))
        (ok true)
    )
)

;; Deactivate membership
(define-public (deactivate-membership)
    (let
        (
            (caller tx-sender)
            (member (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
        )
        (map-set members caller (merge member { active: false }))
        (var-set total-members (- (var-get total-members) u1))
        (ok true)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - PROJECTS
;; =========================================

;; Create a new creative project/award
(define-public (create-project
    (title (string-utf8 100))
    (description (string-utf8 500))
    (award-amount uint)
    (submission-blocks uint)
    (voting-blocks uint))
    (let
        (
            (caller tx-sender)
            (member (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
            (project-id (var-get next-project-id))
            (current-block stacks-block-height)
        )
        ;; Verify member is active with sufficient reputation
        (asserts! (get active member) ERR-NOT-MEMBER)
        (asserts! (>= (get reputation member) MIN-REPUTATION-TO-PROPOSE) ERR-INSUFFICIENT-REPUTATION)

        ;; Create the project
        (map-set projects project-id {
            creator: caller,
            title: title,
            description: description,
            award-amount: award-amount,
            submission-deadline: (+ current-block submission-blocks),
            voting-deadline: (+ current-block submission-blocks voting-blocks),
            status: STATUS-SUBMISSION,
            total-submissions: u0,
            winning-submission: u0,
            created-at: current-block
        })

        ;; Increment project counter
        (var-set next-project-id (+ project-id u1))

        (ok project-id)
    )
)

;; Fund a project award from treasury
(define-public (fund-project (project-id uint) (amount uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Verify project exists and is in submission phase
        (asserts! (is-eq (get status project) STATUS-SUBMISSION) ERR-PROJECT-NOT-ACTIVE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update treasury balance
        (var-set treasury-balance (+ (var-get treasury-balance) amount))

        ;; Update project award amount
        (map-set projects project-id
            (merge project { award-amount: (+ (get award-amount project) amount) }))

        (ok true)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - SUBMISSIONS
;; =========================================

;; Submit artwork to a project
(define-public (submit-artwork
    (project-id uint)
    (artwork-uri (string-utf8 256))
    (description (string-utf8 500)))
    (let
        (
            (caller tx-sender)
            (member (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (submission-id (var-get next-submission-id))
        )
        ;; Verify member is active
        (asserts! (get active member) ERR-NOT-MEMBER)
        ;; Verify project is in submission phase
        (asserts! (is-eq (get status project) STATUS-SUBMISSION) ERR-PROJECT-NOT-ACTIVE)
        ;; Verify submission deadline not passed
        (asserts! (<= stacks-block-height (get submission-deadline project)) ERR-SUBMISSION-PERIOD-CLOSED)
        ;; Verify artist hasn't already submitted
        (asserts! (is-none (map-get? project-submissions { project-id: project-id, artist: caller })) ERR-ALREADY-SUBMITTED)

        ;; Create submission
        (map-set submissions submission-id {
            project-id: project-id,
            artist: caller,
            artwork-uri: artwork-uri,
            description: description,
            votes-received: u0,
            weighted-votes: u0,
            submitted-at: stacks-block-height
        })

        ;; Track submission for this project/artist
        (map-set project-submissions { project-id: project-id, artist: caller } submission-id)

        ;; Update project submission count
        (map-set projects project-id
            (merge project { total-submissions: (+ (get total-submissions project) u1) }))

        ;; Update member stats and add submission reputation
        (map-set members caller (merge member {
            total-submissions: (+ (get total-submissions member) u1),
            reputation: (+ (get reputation member) REPUTATION-PER-SUBMISSION)
        }))

        ;; Increment submission counter
        (var-set next-submission-id (+ submission-id u1))

        (ok submission-id)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - VOTING
;; =========================================

;; Advance project to voting phase (anyone can call after deadline)
(define-public (start-voting (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Verify project is in submission phase
        (asserts! (is-eq (get status project) STATUS-SUBMISSION) ERR-PROJECT-NOT-ACTIVE)
        ;; Verify submission deadline has passed
        (asserts! (> stacks-block-height (get submission-deadline project)) ERR-VOTING-ACTIVE)

        ;; Update project status to voting
        (map-set projects project-id (merge project { status: STATUS-VOTING }))

        (ok true)
    )
)

;; Vote for a submission with reputation-weighted voting
(define-public (vote-for-submission (submission-id uint))
    (let
        (
            (caller tx-sender)
            (member (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
            (submission (unwrap! (map-get? submissions submission-id) ERR-SUBMISSION-NOT-FOUND))
            (project-id (get project-id submission))
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (vote-weight (calculate-vote-weight (get reputation member)))
        )
        ;; Verify member is active with minimum reputation
        (asserts! (get active member) ERR-NOT-MEMBER)
        (asserts! (>= (get reputation member) MIN-REPUTATION-TO-VOTE) ERR-INSUFFICIENT-REPUTATION)

        ;; Verify project is in voting phase
        (asserts! (is-eq (get status project) STATUS-VOTING) ERR-VOTING-CLOSED)
        ;; Verify voting deadline not passed
        (asserts! (<= stacks-block-height (get voting-deadline project)) ERR-VOTING-CLOSED)

        ;; Verify member hasn't voted in this project
        (asserts! (is-none (map-get? project-votes { voter: caller, project-id: project-id })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes { voter: caller, submission-id: submission-id } {
            weight: vote-weight,
            voted-at: stacks-block-height
        })

        ;; Mark that user voted in this project
        (map-set project-votes { voter: caller, project-id: project-id } true)

        ;; Update submission vote counts
        (map-set submissions submission-id (merge submission {
            votes-received: (+ (get votes-received submission) u1),
            weighted-votes: (+ (get weighted-votes submission) vote-weight)
        }))

        ;; Update member vote count and add voting reputation
        (map-set members caller (merge member {
            total-votes-cast: (+ (get total-votes-cast member) u1),
            reputation: (+ (get reputation member) REPUTATION-PER-VOTE)
        }))

        (ok vote-weight)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - AWARDS
;; =========================================

;; Finalize project and award winner
(define-public (finalize-project (project-id uint) (winning-submission-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (submission (unwrap! (map-get? submissions winning-submission-id) ERR-SUBMISSION-NOT-FOUND))
            (winner (get artist submission))
            (winner-member (unwrap! (map-get? members winner) ERR-NOT-MEMBER))
            (award (get award-amount project))
        )
        ;; Verify project is in voting phase
        (asserts! (is-eq (get status project) STATUS-VOTING) ERR-VOTING-CLOSED)
        ;; Verify voting deadline has passed
        (asserts! (> stacks-block-height (get voting-deadline project)) ERR-VOTING-ACTIVE)
        ;; Verify submission belongs to this project
        (asserts! (is-eq (get project-id submission) project-id) ERR-SUBMISSION-NOT-FOUND)

        ;; Update project with winner
        (map-set projects project-id (merge project {
            status: STATUS-COMPLETED,
            winning-submission: winning-submission-id
        }))

        ;; Update winner's stats and reputation
        (map-set members winner (merge winner-member {
            total-wins: (+ (get total-wins winner-member) u1),
            reputation: (+ (get reputation winner-member) REPUTATION-PER-WIN)
        }))

        ;; Transfer award if any
        (if (> award u0)
            (begin
                (try! (as-contract (stx-transfer? award tx-sender winner)))
                (var-set treasury-balance (- (var-get treasury-balance) award))
                (ok true)
            )
            (ok true)
        )
    )
)

;; =========================================
;; PUBLIC FUNCTIONS - ADMIN
;; =========================================

;; Cancel a project (owner or creator only)
(define-public (cancel-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Only owner or project creator can cancel
        (asserts! (or (is-owner) (is-eq tx-sender (get creator project))) ERR-NOT-AUTHORIZED)
        ;; Can only cancel projects that aren't completed
        (asserts! (not (is-eq (get status project) STATUS-COMPLETED)) ERR-PROJECT-NOT-ACTIVE)

        ;; Update status to cancelled
        (map-set projects project-id (merge project { status: STATUS-CANCELLED }))

        (ok true)
    )
)

;; Grant reputation to a member (owner only)
(define-public (grant-reputation (account principal) (amount uint))
    (let
        (
            (member (unwrap! (map-get? members account) ERR-NOT-MEMBER))
        )
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)

        (map-set members account (merge member {
            reputation: (+ (get reputation member) amount)
        }))

        (ok true)
    )
)

;; Toggle DAO active status (owner only)
(define-public (set-dao-active (active bool))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set dao-active active)
        (ok true)
    )
)

;; =========================================
;; READ-ONLY FUNCTIONS
;; =========================================

;; Get member profile
(define-read-only (get-member (account principal))
    (map-get? members account)
)

;; Get member reputation
(define-read-only (get-reputation (account principal))
    (match (map-get? members account)
        member (ok (get reputation member))
        ERR-NOT-MEMBER
    )
)

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

;; Get submission details
(define-read-only (get-submission (submission-id uint))
    (map-get? submissions submission-id)
)

;; Get submission for a project by artist
(define-read-only (get-artist-submission (project-id uint) (artist principal))
    (map-get? project-submissions { project-id: project-id, artist: artist })
)

;; Check if member voted in project
(define-read-only (has-voted-in-project (voter principal) (project-id uint))
    (is-some (map-get? project-votes { voter: voter, project-id: project-id }))
)

;; Get vote details
(define-read-only (get-vote (voter principal) (submission-id uint))
    (map-get? votes { voter: voter, submission-id: submission-id })
)

;; Calculate vote weight for a member
(define-read-only (get-vote-weight (account principal))
    (match (map-get? members account)
        member (ok (calculate-vote-weight (get reputation member)))
        ERR-NOT-MEMBER
    )
)

;; Get total members count
(define-read-only (get-total-members)
    (var-get total-members)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get next project ID
(define-read-only (get-next-project-id)
    (var-get next-project-id)
)

;; Get next submission ID
(define-read-only (get-next-submission-id)
    (var-get next-submission-id)
)

;; Check if DAO is active
(define-read-only (is-dao-active)
    (var-get dao-active)
)

;; Check if address is member
(define-read-only (check-is-member (account principal))
    (is-member account)
)

;; Get project status as string equivalent
(define-read-only (get-project-status-name (status uint))
    (if (is-eq status STATUS-SUBMISSION)
        "submission"
        (if (is-eq status STATUS-VOTING)
            "voting"
            (if (is-eq status STATUS-COMPLETED)
                "completed"
                (if (is-eq status STATUS-CANCELLED)
                    "cancelled"
                    "unknown"
                )
            )
        )
    )
)
