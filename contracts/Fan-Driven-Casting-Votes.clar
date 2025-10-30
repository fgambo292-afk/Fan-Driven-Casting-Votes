(define-fungible-token fan-token)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-insufficient-tokens (err u104))
(define-constant err-invalid-choice (err u105))
(define-constant err-project-exists (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-cannot-delegate-to-self (err u108))
(define-constant err-delegation-active (err u109))
(define-constant voting-period u144)
(define-constant min-voting-tokens u100)

(define-data-var project-counter uint u0)
(define-data-var total-supply uint u1000000)

(define-map projects
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    choices: (list 10 (string-ascii 50)),
    votes: (list 10 uint),
    total-votes: uint,
    start-height: uint,
    end-height: uint,
    is-active: bool,
    winner: (optional uint)
  }
)

(define-map user-votes
  { project-id: uint, voter: principal }
  { choice: uint, tokens-used: uint }
)

(define-map user-token-balance
  principal
  uint
)

(define-map project-participants
  { project-id: uint, participant: principal }
  uint
)

(define-map delegations
  { delegator: principal, project-id: uint }
  { delegate: principal, tokens: uint }
)

(define-public (initialize-tokens (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-mint? fan-token amount tx-sender))
    (map-set user-token-balance tx-sender amount)
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok amount)
  )
)

(define-public (transfer-tokens (amount uint) (recipient principal))
  (let (
    (sender-balance (default-to u0 (map-get? user-token-balance tx-sender)))
  )
    (asserts! (>= sender-balance amount) err-insufficient-tokens)
    (try! (ft-transfer? fan-token amount tx-sender recipient))
    (map-set user-token-balance tx-sender (- sender-balance amount))
    (map-set user-token-balance recipient (+ (get-token-balance recipient) amount))
    (ok amount)
  )
)

(define-public (create-project (title (string-ascii 100)) (description (string-ascii 500)) (choices (list 10 (string-ascii 50))))
  (let (
    (project-id (+ (var-get project-counter) u1))
    (start-height stacks-block-height)
    (end-height (+ start-height voting-period))
    (initial-votes (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0))
  )
    (asserts! (> (len choices) u1) err-invalid-choice)
    (asserts! (<= (len choices) u10) err-invalid-choice)
    
    (map-set projects project-id
      {
        title: title,
        description: description,
        creator: tx-sender,
        choices: choices,
        votes: initial-votes,
        total-votes: u0,
        start-height: start-height,
        end-height: end-height,
        is-active: true,
        winner: none
      }
    )
    (var-set project-counter project-id)
    (ok project-id)
  )
)

(define-public (delegate-vote (project-id uint) (delegate principal) (tokens uint))
  (let (
    (project (unwrap! (map-get? projects project-id) err-not-found))
    (user-balance (get-token-balance tx-sender))
    (delegation-key { delegator: tx-sender, project-id: project-id })
    (vote-key { project-id: project-id, voter: tx-sender })
  )
    (asserts! (not (is-eq tx-sender delegate)) err-cannot-delegate-to-self)
    (asserts! (get is-active project) err-voting-closed)
    (asserts! (>= user-balance tokens) err-insufficient-tokens)
    (asserts! (>= tokens min-voting-tokens) err-insufficient-tokens)
    (asserts! (is-none (map-get? user-votes vote-key)) err-already-voted)
    (asserts! (is-none (map-get? delegations delegation-key)) err-delegation-active)
    
    (map-set delegations delegation-key { delegate: delegate, tokens: tokens })
    (ok true)
  )
)

(define-public (vote-as-delegate (project-id uint) (delegator principal) (choice uint))
  (let (
    (project (unwrap! (map-get? projects project-id) err-not-found))
    (delegation-key { delegator: delegator, project-id: project-id })
    (delegation (unwrap! (map-get? delegations delegation-key) err-not-found))
    (tokens (get tokens delegation))
    (vote-key { project-id: project-id, voter: delegator })
    (choices-count (len (get choices project)))
    (current-height stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get delegate delegation)) err-unauthorized)
    (asserts! (get is-active project) err-voting-closed)
    (asserts! (<= current-height (get end-height project)) err-voting-closed)
    (asserts! (>= current-height (get start-height project)) err-voting-closed)
    (asserts! (< choice choices-count) err-invalid-choice)
    (asserts! (is-none (map-get? user-votes vote-key)) err-already-voted)
    
    (map-set user-votes vote-key { choice: choice, tokens-used: tokens })
    (map-set project-participants { project-id: project-id, participant: delegator } tokens)
    (map-delete delegations delegation-key)
    
    (let (
      (current-votes (get votes project))
      (updated-votes (update-vote-count current-votes choice tokens))
    )
      (map-set projects project-id
        (merge project
          {
            votes: updated-votes,
            total-votes: (+ (get total-votes project) tokens)
          }
        )
      )
    )
    (ok true)
  )
)

(define-public (revoke-delegation (project-id uint))
  (let (
    (delegation-key { delegator: tx-sender, project-id: project-id })
    (delegation (unwrap! (map-get? delegations delegation-key) err-not-found))
  )
    (map-delete delegations delegation-key)
    (ok true)
  )
)

(define-public (cast-vote (project-id uint) (choice uint) (tokens uint))
  (let (
    (project (unwrap! (map-get? projects project-id) err-not-found))
    (user-balance (get-token-balance tx-sender))
    (current-height stacks-block-height)
    (vote-key { project-id: project-id, voter: tx-sender })
    (delegation-key { delegator: tx-sender, project-id: project-id })
    (choices-count (len (get choices project)))
  )
    (asserts! (get is-active project) err-voting-closed)
    (asserts! (<= current-height (get end-height project)) err-voting-closed)
    (asserts! (>= current-height (get start-height project)) err-voting-closed)
    (asserts! (>= user-balance tokens) err-insufficient-tokens)
    (asserts! (>= tokens min-voting-tokens) err-insufficient-tokens)
    (asserts! (< choice choices-count) err-invalid-choice)
    (asserts! (is-none (map-get? user-votes vote-key)) err-already-voted)
    (asserts! (is-none (map-get? delegations delegation-key)) err-delegation-active)
    
    (map-set user-votes vote-key { choice: choice, tokens-used: tokens })
    (map-set project-participants { project-id: project-id, participant: tx-sender } tokens)
    
    (let (
      (current-votes (get votes project))
      (updated-votes (update-vote-count current-votes choice tokens))
    )
      (map-set projects project-id
        (merge project
          {
            votes: updated-votes,
            total-votes: (+ (get total-votes project) tokens)
          }
        )
      )
    )
    (ok true)
  )
)

(define-public (finalize-project (project-id uint))
  (let (
    (project (unwrap! (map-get? projects project-id) err-not-found))
    (current-height stacks-block-height)
  )
    (asserts! (or (is-eq tx-sender (get creator project)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get is-active project) err-voting-closed)
    (asserts! (> current-height (get end-height project)) err-voting-closed)
    
    (let (
      (winner-choice (find-winner (get votes project)))
    )
      (map-set projects project-id
        (merge project
          {
            is-active: false,
            winner: winner-choice
          }
        )
      )
      (ok winner-choice)
    )
  )
)

(define-public (extend-voting-period (project-id uint) (additional-blocks uint))
  (let (
    (project (unwrap! (map-get? projects project-id) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator project)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get is-active project) err-voting-closed)
    
    (map-set projects project-id
      (merge project
        {
          end-height: (+ (get end-height project) additional-blocks)
        }
      )
    )
    (ok (+ (get end-height project) additional-blocks))
  )
)

(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-user-vote (project-id uint) (voter principal))
  (map-get? user-votes { project-id: project-id, voter: voter })
)

(define-read-only (get-token-balance (user principal))
  (default-to u0 (map-get? user-token-balance user))
)

(define-read-only (get-project-count)
  (var-get project-counter)
)

(define-read-only (get-voting-power (user principal) (project-id uint))
  (default-to u0 (map-get? project-participants { project-id: project-id, participant: user }))
)

(define-read-only (is-voting-active (project-id uint))
  (match (map-get? projects project-id)
    project (and 
              (get is-active project)
              (<= stacks-block-height (get end-height project))
              (>= stacks-block-height (get start-height project))
            )
    false
  )
)

(define-read-only (get-winner (project-id uint))
  (match (map-get? projects project-id)
    project (get winner project)
    none
  )
)

(define-read-only (get-vote-results (project-id uint))
  (match (map-get? projects project-id)
    project (some {
      choices: (get choices project),
      votes: (get votes project),
      total-votes: (get total-votes project),
      winner: (get winner project)
    })
    none
  )
)

(define-read-only (get-delegation (delegator principal) (project-id uint))
  (map-get? delegations { delegator: delegator, project-id: project-id })
)

(define-read-only (get-delegated-tokens (delegator principal) (project-id uint))
  (match (map-get? delegations { delegator: delegator, project-id: project-id })
    delegation (get tokens delegation)
    u0
  )
)

(define-private (update-vote-count (votes (list 10 uint)) (choice uint) (tokens uint))
  (let (
    (v0 (unwrap-panic (element-at votes u0)))
    (v1 (unwrap-panic (element-at votes u1)))
    (v2 (unwrap-panic (element-at votes u2)))
    (v3 (unwrap-panic (element-at votes u3)))
    (v4 (unwrap-panic (element-at votes u4)))
    (v5 (unwrap-panic (element-at votes u5)))
    (v6 (unwrap-panic (element-at votes u6)))
    (v7 (unwrap-panic (element-at votes u7)))
    (v8 (unwrap-panic (element-at votes u8)))
    (v9 (unwrap-panic (element-at votes u9)))
  )
    (if (is-eq choice u0) (list (+ v0 tokens) v1 v2 v3 v4 v5 v6 v7 v8 v9)
    (if (is-eq choice u1) (list v0 (+ v1 tokens) v2 v3 v4 v5 v6 v7 v8 v9)
    (if (is-eq choice u2) (list v0 v1 (+ v2 tokens) v3 v4 v5 v6 v7 v8 v9)
    (if (is-eq choice u3) (list v0 v1 v2 (+ v3 tokens) v4 v5 v6 v7 v8 v9)
    (if (is-eq choice u4) (list v0 v1 v2 v3 (+ v4 tokens) v5 v6 v7 v8 v9)
    (if (is-eq choice u5) (list v0 v1 v2 v3 v4 (+ v5 tokens) v6 v7 v8 v9)
    (if (is-eq choice u6) (list v0 v1 v2 v3 v4 v5 (+ v6 tokens) v7 v8 v9)
    (if (is-eq choice u7) (list v0 v1 v2 v3 v4 v5 v6 (+ v7 tokens) v8 v9)
    (if (is-eq choice u8) (list v0 v1 v2 v3 v4 v5 v6 v7 (+ v8 tokens) v9)
    (list v0 v1 v2 v3 v4 v5 v6 v7 v8 (+ v9 tokens)))))))))))
  )
)

(define-private (find-winner (votes (list 10 uint)))
  (let (
    (indexed-votes (zip-votes votes (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9)))
    (max-entry (fold find-max-vote indexed-votes { index: u0, votes: u0 }))
  )
    (if (> (get votes max-entry) u0)
      (some (get index max-entry))
      none
    )
  )
)

(define-private (zip-votes (votes (list 10 uint)) (indices (list 10 uint)))
  (map create-vote-entry votes indices)
)

(define-private (create-vote-entry (vote uint) (index uint))
  { index: index, votes: vote }
)

(define-private (find-max-vote (entry { index: uint, votes: uint }) (current-max { index: uint, votes: uint }))
  (if (> (get votes entry) (get votes current-max))
    entry
    current-max
  )
)
