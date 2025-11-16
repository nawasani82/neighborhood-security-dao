;; Neighborhood Security DAO Smart Contract
;; A decentralized autonomous organization for collective neighborhood security funding

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-period-active (err u106))
(define-constant err-proposal-not-passed (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-invalid-recipient (err u110))
(define-constant err-proposal-expired (err u111))
(define-constant err-minimum-contribution (err u112))

;; Minimum contribution to join DAO (1 STX)
(define-constant min-contribution u1000000)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var total-funds uint u0)
(define-data-var voting-period uint u144) ;; approximately 1 day in blocks

;; Data Maps
;; Member information
(define-map members
    principal
    {
        contribution: uint,
        joined-at: uint,
        voting-power: uint,
        is-active: bool
    }
)

;; Proposal information
(define-map proposals
    uint
    {
        proposer: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        deadline: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes per proposal per member
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote-for: bool, voting-power: uint}
)

;; Private Functions

;; Check if caller is a member
(define-private (is-member (caller principal))
    (match (map-get? members caller)
        member (get is-active member)
        false
    )
)

;; Calculate voting power based on contribution
(define-private (calculate-voting-power (contribution uint))
    contribution
)

;; Check if proposal has passed
(define-private (has-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (and
                (> (get votes-for proposal) (get votes-against proposal))
                (>= stacks-block-height (get deadline proposal))
            )
        false
    )
)

;; Public Functions

;; Join the DAO with a contribution
(define-public (join-dao (contribution uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Validate contribution amount
        (asserts! (>= contribution min-contribution) err-minimum-contribution)
        
        ;; Check if already a member
        (asserts! (not (is-member caller)) err-already-member)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? contribution caller (as-contract tx-sender)))
        
        ;; Calculate voting power
        (let
            (
                (v-power (calculate-voting-power contribution))
            )
            ;; Add member to map
            (map-set members caller {
                contribution: contribution,
                joined-at: stacks-block-height,
                voting-power: v-power,
                is-active: true
            })
            
            ;; Update total members and funds
            (var-set total-members (+ (var-get total-members) u1))
            (var-set total-funds (+ (var-get total-funds) contribution))
            
            (ok true)
        )
    )
)

;; Contribute additional funds to increase voting power
(define-public (contribute-more (additional-amount uint))
    (let
        (
            (caller tx-sender)
            (current-member (unwrap! (map-get? members caller) err-not-member))
        )
        ;; Validate amount
        (asserts! (> additional-amount u0) err-invalid-amount)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? additional-amount caller (as-contract tx-sender)))
        
        ;; Update member information
        (let
            (
                (new-contribution (+ (get contribution current-member) additional-amount))
                (new-voting-power (calculate-voting-power new-contribution))
            )
            (map-set members caller {
                contribution: new-contribution,
                joined-at: (get joined-at current-member),
                voting-power: new-voting-power,
                is-active: true
            })
            
            ;; Update total funds
            (var-set total-funds (+ (var-get total-funds) additional-amount))
            
            (ok new-voting-power)
        )
    )
)

;; Create a new spending proposal
(define-public (create-proposal (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (caller tx-sender)
            (proposal-id (+ (var-get proposal-counter) u1))
            (deadline (+ stacks-block-height (var-get voting-period)))
        )
        ;; Check if caller is a member
        (asserts! (is-member caller) err-not-member)
        
        ;; Validate amount
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get total-funds)) err-insufficient-funds)
        
        ;; Validate recipient
        (asserts! (not (is-eq recipient (as-contract tx-sender))) err-invalid-recipient)
        
        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: caller,
            recipient: recipient,
            amount: amount,
            description: description,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            deadline: deadline,
            executed: false,
            passed: false
        })
        
        ;; Increment proposal counter
        (var-set proposal-counter proposal-id)
        
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        ;; Check if member is active
        (asserts! (get is-active member-data) err-not-member)
        
        ;; Check if voting period is still active
        (asserts! (< stacks-block-height (get deadline proposal)) err-proposal-expired)
        
        ;; Check if already voted
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) err-already-voted)
        
        ;; Record vote
        (let
            (
                (voting-power (get voting-power member-data))
            )
            (map-set votes {proposal-id: proposal-id, voter: caller} {
                vote-for: vote-for,
                voting-power: voting-power
            })
            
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
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        ;; Check if voting period has ended
        (asserts! (>= stacks-block-height (get deadline proposal)) err-voting-period-active)
        
        ;; Check if already executed
        (asserts! (not (get executed proposal)) err-proposal-already-executed)
        
        ;; Check if proposal passed
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-proposal-not-passed)
        
        ;; Transfer funds to recipient
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
        
        ;; Mark proposal as executed and passed
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            passed: true
        }))
        
        ;; Update total funds
        (var-set total-funds (- (var-get total-funds) (get amount proposal)))
        
        (ok true)
    )
)

;; Admin function to update voting period
(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
        (asserts! (> new-period u0) err-invalid-amount)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; Read-Only Functions

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
    {
        total-members: (var-get total-members),
        total-funds: (var-get total-funds),
        total-proposals: (var-get proposal-counter),
        voting-period: (var-get voting-period)
    }
)

;; Get voting power of a member
(define-read-only (get-voting-power (member principal))
    (match (map-get? members member)
        member-data (ok (get voting-power member-data))
        err-not-member
    )
)

;; Check if a proposal has passed
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok (and
                (> (get votes-for proposal) (get votes-against proposal))
                (>= stacks-block-height (get deadline proposal))
                (not (get executed proposal))
            ))
        err-proposal-not-found
    )
)

;; Get vote information for a specific voter on a proposal
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Check if member has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get contract balance
(define-read-only (get-contract-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (ok (var-get proposal-counter))
)

;; Check if address is a member
(define-read-only (check-membership (address principal))
    (ok (is-member address))
)

;; Get minimum contribution amount
(define-read-only (get-min-contribution)
    (ok min-contribution)
)

