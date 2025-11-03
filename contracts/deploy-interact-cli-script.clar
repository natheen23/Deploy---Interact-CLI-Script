(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_USER_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_STATUS (err u105))
(define-constant ERR_INSUFFICIENT_POINTS (err u106))
(define-constant ERR_INVALID_TIER (err u107))
(define-constant ERR_INVALID_RANGE (err u108))
(define-constant ERR_NO_TRANSACTIONS (err u109))
(define-constant ERR_TIMELOCK_NOT_READY (err u110))
(define-constant ERR_TIMELOCK_NOT_FOUND (err u111))
(define-constant ERR_TIMELOCK_ALREADY_EXECUTED (err u112))
(define-constant ERR_TIMELOCK_ALREADY_CANCELLED (err u113))
(define-constant ERR_INSUFFICIENT_ALLOWANCE (err u114))
(define-constant ERR_ALLOWANCE_NOT_FOUND (err u115))
(define-constant ERR_CANNOT_DELEGATE_TO_SELF (err u116))

(define-data-var contract-name (string-ascii 50) "CLI-Demo-Contract")
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)
(define-data-var deployment-block uint stacks-block-height)
(define-data-var next-timelock-id uint u1)

(define-map users 
  { user: principal }
  { 
    balance: uint,
    status: (string-ascii 20),
    joined-at: uint,
    last-activity: uint,
    reward-points: uint,
    tier: (string-ascii 10)
  }
)

(define-map user-transactions
  { user: principal, tx-id: uint }
  {
    amount: uint,
    tx-type: (string-ascii 20),
    timestamp: uint,
    success: bool
  }
)

(define-map contract-stats
  { stat-type: (string-ascii 30) }
  { value: uint }
)

(define-map reward-tiers
  { tier: (string-ascii 10) }
  { 
    min-points: uint,
    multiplier: uint
  }
)

(define-map user-analytics
  { user: principal }
  {
    total-deposits: uint,
    total-withdrawals: uint,
    total-transfers-sent: uint,
    total-transfers-received: uint,
    transaction-count: uint,
    first-transaction: uint,
    last-transaction: uint
  }
)

(define-map daily-activity
  { date: uint }
  {
    unique-users: uint,
    total-transactions: uint,
    total-volume: uint
  }
)

(define-map timelocks
  { timelock-id: uint }
  {
    sender: principal,
    recipient: principal,
    amount: uint,
    unlock-block: uint,
    tx-type: (string-ascii 20),
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map allowances
  { owner: principal, spender: principal }
  {
    amount: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-public (initialize-contract (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-name name)
    (map-set contract-stats { stat-type: "total-deposits" } { value: u0 })
    (map-set contract-stats { stat-type: "total-withdrawals" } { value: u0 })
    (map-set contract-stats { stat-type: "total-transactions" } { value: u0 })
    (map-set reward-tiers { tier: "bronze" } { min-points: u0, multiplier: u1 })
    (map-set reward-tiers { tier: "silver" } { min-points: u100, multiplier: u2 })
    (map-set reward-tiers { tier: "gold" } { min-points: u500, multiplier: u3 })
    (map-set reward-tiers { tier: "platinum" } { min-points: u1000, multiplier: u5 })
    (ok true)
  )
)

(define-public (register-user)
  (let
    (
      (user tx-sender)
      (current-users (var-get total-users))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (is-none (map-get? users { user: user })) ERR_ALREADY_EXISTS)
    (map-set users 
      { user: user }
      {
        balance: u0,
        status: "active",
        joined-at: stacks-block-height,
        last-activity: stacks-block-height,
        reward-points: u10,
        tier: "bronze"
      }
    )
    (map-set user-analytics
      { user: user }
      {
        total-deposits: u0,
        total-withdrawals: u0,
        total-transfers-sent: u0,
        total-transfers-received: u0,
        transaction-count: u0,
        first-transaction: stacks-block-height,
        last-transaction: stacks-block-height
      }
    )
    (var-set total-users (+ current-users u1))
    (ok user)
  )
)

(define-public (deposit (amount uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users { user: user }) ERR_USER_NOT_FOUND))
      (current-balance (get balance user-data))
      (tx-count (default-to u0 (get value (map-get? contract-stats { stat-type: "total-transactions" }))))
      (total-deps (default-to u0 (get value (map-get? contract-stats { stat-type: "total-deposits" }))))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (map-set users
      { user: user }
      (merge user-data {
        balance: (+ current-balance amount),
        last-activity: stacks-block-height,
        reward-points: (+ (get reward-points user-data) u5)
      })
    )
    (map-set user-transactions
      { user: user, tx-id: tx-count }
      {
        amount: amount,
        tx-type: "deposit",
        timestamp: stacks-block-height,
        success: true
      }
    )
    (let
      (
        (analytics-data (default-to 
          { 
            total-deposits: u0, 
            total-withdrawals: u0, 
            total-transfers-sent: u0, 
            total-transfers-received: u0, 
            transaction-count: u0, 
            first-transaction: stacks-block-height, 
            last-transaction: stacks-block-height 
          } 
          (map-get? user-analytics { user: user })
        ))
      )
      (map-set user-analytics
        { user: user }
        (merge analytics-data {
          total-deposits: (+ (get total-deposits analytics-data) amount),
          transaction-count: (+ (get transaction-count analytics-data) u1),
          last-transaction: stacks-block-height
        })
      )
    )
    (map-set contract-stats { stat-type: "total-deposits" } { value: (+ total-deps amount) })
    (map-set contract-stats { stat-type: "total-transactions" } { value: (+ tx-count u1) })
    (ok amount)
  )
)

(define-public (withdraw (amount uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users { user: user }) ERR_USER_NOT_FOUND))
      (current-balance (get balance user-data))
      (tx-count (default-to u0 (get value (map-get? contract-stats { stat-type: "total-transactions" }))))
      (total-withdrawals (default-to u0 (get value (map-get? contract-stats { stat-type: "total-withdrawals" }))))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    (map-set users
      { user: user }
      (merge user-data {
        balance: (- current-balance amount),
        last-activity: stacks-block-height,
        reward-points: (+ (get reward-points user-data) u3)
      })
    )
    (map-set user-transactions
      { user: user, tx-id: tx-count }
      {
        amount: amount,
        tx-type: "withdrawal",
        timestamp: stacks-block-height,
        success: true
      }
    )
    (let
      (
        (analytics-data (unwrap-panic (map-get? user-analytics { user: user })))
      )
      (map-set user-analytics
        { user: user }
        (merge analytics-data {
          total-withdrawals: (+ (get total-withdrawals analytics-data) amount),
          transaction-count: (+ (get transaction-count analytics-data) u1),
          last-transaction: stacks-block-height
        })
      )
    )
    (map-set contract-stats { stat-type: "total-withdrawals" } { value: (+ total-withdrawals amount) })
    (map-set contract-stats { stat-type: "total-transactions" } { value: (+ tx-count u1) })
    (ok amount)
  )
)

(define-public (transfer (recipient principal) (amount uint))
  (let
    (
      (sender tx-sender)
      (sender-data (unwrap! (map-get? users { user: sender }) ERR_USER_NOT_FOUND))
      (recipient-data (unwrap! (map-get? users { user: recipient }) ERR_USER_NOT_FOUND))
      (sender-balance (get balance sender-data))
      (recipient-balance (get balance recipient-data))
      (tx-count (default-to u0 (get value (map-get? contract-stats { stat-type: "total-transactions" }))))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (map-set users
      { user: sender }
      (merge sender-data {
        balance: (- sender-balance amount),
        last-activity: stacks-block-height,
        reward-points: (+ (get reward-points sender-data) u7)
      })
    )
    (map-set users
      { user: recipient }
      (merge recipient-data {
        balance: (+ recipient-balance amount),
        last-activity: stacks-block-height,
        reward-points: (+ (get reward-points recipient-data) u2)
      })
    )
    (map-set user-transactions
      { user: sender, tx-id: tx-count }
      {
        amount: amount,
        tx-type: "transfer-out",
        timestamp: stacks-block-height,
        success: true
      }
    )
    (map-set user-transactions
      { user: recipient, tx-id: (+ tx-count u1) }
      {
        amount: amount,
        tx-type: "transfer-in",
        timestamp: stacks-block-height,
        success: true
      }
    )
    (let
      (
        (sender-analytics (unwrap-panic (map-get? user-analytics { user: sender })))
        (recipient-analytics (unwrap-panic (map-get? user-analytics { user: recipient })))
      )
      (map-set user-analytics
        { user: sender }
        (merge sender-analytics {
          total-transfers-sent: (+ (get total-transfers-sent sender-analytics) amount),
          transaction-count: (+ (get transaction-count sender-analytics) u1),
          last-transaction: stacks-block-height
        })
      )
      (map-set user-analytics
        { user: recipient }
        (merge recipient-analytics {
          total-transfers-received: (+ (get total-transfers-received recipient-analytics) amount),
          transaction-count: (+ (get transaction-count recipient-analytics) u1),
          last-transaction: stacks-block-height
        })
      )
    )
    (map-set contract-stats { stat-type: "total-transactions" } { value: (+ tx-count u2) })
    (ok amount)
  )
)

(define-public (update-user-status (user principal) (new-status (string-ascii 20)))
  (let
    (
      (user-data (unwrap! (map-get? users { user: user }) ERR_USER_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set users
      { user: user }
      (merge user-data {
        status: new-status,
        last-activity: stacks-block-height
      })
    )
    (ok new-status)
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

(define-private (calculate-tier (points uint))
  (if (>= points u1000)
    "platinum"
    (if (>= points u500)
      "gold"
      (if (>= points u100)
        "silver"
        "bronze"
      )
    )
  )
)

(define-public (update-user-tier (user principal))
  (let
    (
      (user-data (unwrap! (map-get? users { user: user }) ERR_USER_NOT_FOUND))
      (current-points (get reward-points user-data))
      (new-tier (calculate-tier current-points))
    )
    (map-set users
      { user: user }
      (merge user-data { tier: new-tier })
    )
    (ok new-tier)
  )
)

(define-public (redeem-rewards (points uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? users { user: user }) ERR_USER_NOT_FOUND))
      (current-points (get reward-points user-data))
      (tier-data (unwrap! (map-get? reward-tiers { tier: (get tier user-data) }) ERR_INVALID_TIER))
      (multiplier (get multiplier tier-data))
      (bonus-amount (* points multiplier))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> points u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-points points) ERR_INSUFFICIENT_POINTS)
    (map-set users
      { user: user }
      (merge user-data {
        balance: (+ (get balance user-data) bonus-amount),
        reward-points: (- current-points points),
        last-activity: stacks-block-height
      })
    )
    (ok bonus-amount)
  )
)

(define-public (create-timelock (recipient principal) (amount uint) (unlock-blocks uint) (tx-type (string-ascii 20)))
  (let
    (
      (sender tx-sender)
      (sender-data (unwrap! (map-get? users { user: sender }) ERR_USER_NOT_FOUND))
      (sender-balance (get balance sender-data))
      (timelock-id (var-get next-timelock-id))
      (unlock-block (+ stacks-block-height unlock-blocks))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> unlock-blocks u0) ERR_INVALID_RANGE)
    (asserts! (is-some (map-get? users { user: recipient })) ERR_USER_NOT_FOUND)
    (map-set users
      { user: sender }
      (merge sender-data {
        balance: (- sender-balance amount),
        last-activity: stacks-block-height
      })
    )
    (map-set timelocks
      { timelock-id: timelock-id }
      {
        sender: sender,
        recipient: recipient,
        amount: amount,
        unlock-block: unlock-block,
        tx-type: tx-type,
        status: "pending",
        created-at: stacks-block-height
      }
    )
    (var-set next-timelock-id (+ timelock-id u1))
    (ok timelock-id)
  )
)

(define-public (execute-timelock (timelock-id uint))
  (let
    (
      (timelock-data (unwrap! (map-get? timelocks { timelock-id: timelock-id }) ERR_TIMELOCK_NOT_FOUND))
      (sender (get sender timelock-data))
      (recipient (get recipient timelock-data))
      (amount (get amount timelock-data))
      (unlock-block (get unlock-block timelock-data))
      (status (get status timelock-data))
      (recipient-data (unwrap! (map-get? users { user: recipient }) ERR_USER_NOT_FOUND))
      (recipient-balance (get balance recipient-data))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (>= stacks-block-height unlock-block) ERR_TIMELOCK_NOT_READY)
    (asserts! (is-eq status "pending") ERR_TIMELOCK_ALREADY_EXECUTED)
    (map-set users
      { user: recipient }
      (merge recipient-data {
        balance: (+ recipient-balance amount),
        last-activity: stacks-block-height
      })
    )
    (map-set timelocks
      { timelock-id: timelock-id }
      (merge timelock-data {
        status: "executed"
      })
    )
    (ok amount)
  )
)

(define-public (cancel-timelock (timelock-id uint))
  (let
    (
      (timelock-data (unwrap! (map-get? timelocks { timelock-id: timelock-id }) ERR_TIMELOCK_NOT_FOUND))
      (sender (get sender timelock-data))
      (amount (get amount timelock-data))
      (status (get status timelock-data))
      (sender-data (unwrap! (map-get? users { user: sender }) ERR_USER_NOT_FOUND))
      (sender-balance (get balance sender-data))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq status "pending") ERR_TIMELOCK_ALREADY_CANCELLED)
    (map-set users
      { user: sender }
      (merge sender-data {
        balance: (+ sender-balance amount),
        last-activity: stacks-block-height
      })
    )
    (map-set timelocks
      { timelock-id: timelock-id }
      (merge timelock-data {
        status: "cancelled"
      })
    )
    (ok amount)
  )
)

(define-public (approve (spender principal) (amount uint))
  (let
    (
      (owner tx-sender)
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (not (is-eq owner spender)) ERR_CANNOT_DELEGATE_TO_SELF)
    (asserts! (is-some (map-get? users { user: owner })) ERR_USER_NOT_FOUND)
    (asserts! (is-some (map-get? users { user: spender })) ERR_USER_NOT_FOUND)
    (map-set allowances
      { owner: owner, spender: spender }
      {
        amount: amount,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    (ok amount)
  )
)

(define-public (increase-allowance (spender principal) (add-amount uint))
  (let
    (
      (owner tx-sender)
      (current-allowance (default-to 
        { amount: u0, created-at: stacks-block-height, last-updated: stacks-block-height }
        (map-get? allowances { owner: owner, spender: spender })
      ))
      (new-amount (+ (get amount current-allowance) add-amount))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (not (is-eq owner spender)) ERR_CANNOT_DELEGATE_TO_SELF)
    (asserts! (> add-amount u0) ERR_INVALID_AMOUNT)
    (map-set allowances
      { owner: owner, spender: spender }
      (merge current-allowance {
        amount: new-amount,
        last-updated: stacks-block-height
      })
    )
    (ok new-amount)
  )
)

(define-public (decrease-allowance (spender principal) (sub-amount uint))
  (let
    (
      (owner tx-sender)
      (current-allowance (unwrap! (map-get? allowances { owner: owner, spender: spender }) ERR_ALLOWANCE_NOT_FOUND))
      (current-amount (get amount current-allowance))
      (new-amount (if (>= current-amount sub-amount) (- current-amount sub-amount) u0))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> sub-amount u0) ERR_INVALID_AMOUNT)
    (map-set allowances
      { owner: owner, spender: spender }
      (merge current-allowance {
        amount: new-amount,
        last-updated: stacks-block-height
      })
    )
    (ok new-amount)
  )
)

(define-public (transfer-from (owner principal) (recipient principal) (amount uint))
  (let
    (
      (spender tx-sender)
      (allowance-data (unwrap! (map-get? allowances { owner: owner, spender: spender }) ERR_ALLOWANCE_NOT_FOUND))
      (current-allowance (get amount allowance-data))
      (owner-data (unwrap! (map-get? users { user: owner }) ERR_USER_NOT_FOUND))
      (recipient-data (unwrap! (map-get? users { user: recipient }) ERR_USER_NOT_FOUND))
      (owner-balance (get balance owner-data))
      (recipient-balance (get balance recipient-data))
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-allowance amount) ERR_INSUFFICIENT_ALLOWANCE)
    (asserts! (>= owner-balance amount) ERR_INSUFFICIENT_BALANCE)
    (map-set users
      { user: owner }
      (merge owner-data {
        balance: (- owner-balance amount),
        last-activity: stacks-block-height
      })
    )
    (map-set users
      { user: recipient }
      (merge recipient-data {
        balance: (+ recipient-balance amount),
        last-activity: stacks-block-height
      })
    )
    (map-set allowances
      { owner: owner, spender: spender }
      (merge allowance-data {
        amount: (- current-allowance amount),
        last-updated: stacks-block-height
      })
    )
    (ok amount)
  )
)

(define-public (revoke-allowance (spender principal))
  (let
    (
      (owner tx-sender)
    )
    (asserts! (var-get contract-active) ERR_INVALID_STATUS)
    (map-delete allowances { owner: owner, spender: spender })
    (ok true)
  )
)

(define-read-only (get-user-info (user principal))
  (map-get? users { user: user })
)

(define-read-only (get-user-balance (user principal))
  (match (map-get? users { user: user })
    user-data (ok (get balance user-data))
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-contract-info)
  {
    name: (var-get contract-name),
    total-users: (var-get total-users),
    active: (var-get contract-active),
    deployed-at: (var-get deployment-block),
    owner: CONTRACT_OWNER
  }
)

(define-read-only (get-contract-stats)
  {
    total-deposits: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-deposits" }))),
    total-withdrawals: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-withdrawals" }))),
    total-transactions: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-transactions" })))
  }
)

(define-read-only (get-transaction (user principal) (tx-id uint))
  (map-get? user-transactions { user: user, tx-id: tx-id })
)

(define-read-only (is-user-registered (user principal))
  (is-some (map-get? users { user: user }))
)

(define-read-only (get-user-rewards (user principal))
  (match (map-get? users { user: user })
    user-data (ok {
      points: (get reward-points user-data),
      tier: (get tier user-data)
    })
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-tier-info (tier (string-ascii 10)))
  (map-get? reward-tiers { tier: tier })
)

(define-read-only (get-all-tiers)
  {
    bronze: (unwrap-panic (map-get? reward-tiers { tier: "bronze" })),
    silver: (unwrap-panic (map-get? reward-tiers { tier: "silver" })),
    gold: (unwrap-panic (map-get? reward-tiers { tier: "gold" })),
    platinum: (unwrap-panic (map-get? reward-tiers { tier: "platinum" }))
  }
)

(define-read-only (calculate-redemption-value (user principal) (points uint))
  (match (map-get? users { user: user })
    user-data (match (map-get? reward-tiers { tier: (get tier user-data) })
      tier-data (ok (* points (get multiplier tier-data)))
      ERR_INVALID_TIER
    )
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-user-analytics (user principal))
  (map-get? user-analytics { user: user })
)

(define-read-only (get-user-transaction-history (user principal) (start uint) (limit uint))
  (let
    (
      (analytics-data (map-get? user-analytics { user: user }))
    )
    (asserts! (is-some analytics-data) ERR_USER_NOT_FOUND)
    (asserts! (and (> limit u0) (<= limit u50)) ERR_INVALID_RANGE)
    (ok {
      analytics: (unwrap-panic analytics-data),
      start: start,
      limit: limit
    })
  )
)

(define-read-only (get-user-activity-summary (user principal))
  (match (map-get? user-analytics { user: user })
    analytics-data (ok {
      total-activity: (+ 
        (+ (get total-deposits analytics-data) (get total-withdrawals analytics-data))
        (+ (get total-transfers-sent analytics-data) (get total-transfers-received analytics-data))
      ),
      transaction-count: (get transaction-count analytics-data),
      days-active: (if (> (get last-transaction analytics-data) (get first-transaction analytics-data))
        (- (get last-transaction analytics-data) (get first-transaction analytics-data))
        u1
      ),
      avg-activity-per-day: (if (> (get transaction-count analytics-data) u0)
        (/ (get transaction-count analytics-data) 
           (if (> (get last-transaction analytics-data) (get first-transaction analytics-data))
             (- (get last-transaction analytics-data) (get first-transaction analytics-data))
             u1
           )
        )
        u0
      )
    })
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-contract-activity-stats)
  {
    total-registered-users: (var-get total-users),
    total-deposits: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-deposits" }))),
    total-withdrawals: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-withdrawals" }))),
    total-transactions: (default-to u0 (get value (map-get? contract-stats { stat-type: "total-transactions" }))),
    contract-age: (- stacks-block-height (var-get deployment-block))
  }
)

(define-read-only (get-user-transaction-patterns (user principal))
  (match (map-get? user-analytics { user: user })
    analytics-data (ok {
      deposit-percentage: (if (> (get transaction-count analytics-data) u0)
        (/ (* (get total-deposits analytics-data) u100) 
           (+ (+ (get total-deposits analytics-data) (get total-withdrawals analytics-data))
              (+ (get total-transfers-sent analytics-data) (get total-transfers-received analytics-data))
           )
        )
        u0
      ),
      withdrawal-percentage: (if (> (get transaction-count analytics-data) u0)
        (/ (* (get total-withdrawals analytics-data) u100)
           (+ (+ (get total-deposits analytics-data) (get total-withdrawals analytics-data))
              (+ (get total-transfers-sent analytics-data) (get total-transfers-received analytics-data))
           )
        )
        u0
      ),
      transfer-ratio: (if (> (get total-transfers-received analytics-data) u0)
        (/ (get total-transfers-sent analytics-data) (get total-transfers-received analytics-data))
        (get total-transfers-sent analytics-data)
      )
    })
    ERR_USER_NOT_FOUND
  )
)

(define-read-only (get-timelock (timelock-id uint))
  (map-get? timelocks { timelock-id: timelock-id })
)

(define-read-only (get-timelock-status (timelock-id uint))
  (match (map-get? timelocks { timelock-id: timelock-id })
    timelock-data (ok {
      status: (get status timelock-data),
      blocks-remaining: (if (> (get unlock-block timelock-data) stacks-block-height)
        (- (get unlock-block timelock-data) stacks-block-height)
        u0
      ),
      is-ready: (>= stacks-block-height (get unlock-block timelock-data))
    })
    ERR_TIMELOCK_NOT_FOUND
  )
)

(define-read-only (get-user-timelocks-sent (user principal))
  (ok "Query individual timelock IDs for detailed information")
)

(define-read-only (get-user-timelocks-received (user principal))
  (ok "Query individual timelock IDs for detailed information")
)

(define-read-only (get-timelock-summary (timelock-id uint))
  (match (map-get? timelocks { timelock-id: timelock-id })
    timelock-data (ok {
      sender: (get sender timelock-data),
      recipient: (get recipient timelock-data),
      amount: (get amount timelock-data),
      unlock-block: (get unlock-block timelock-data),
      tx-type: (get tx-type timelock-data),
      status: (get status timelock-data),
      created-at: (get created-at timelock-data),
      blocks-until-unlock: (if (> (get unlock-block timelock-data) stacks-block-height)
        (- (get unlock-block timelock-data) stacks-block-height)
        u0
      )
    })
    ERR_TIMELOCK_NOT_FOUND
  )
)

(define-read-only (calculate-timelock-fee (amount uint))
  (ok u0)
)

(define-read-only (get-allowance (owner principal) (spender principal))
  (map-get? allowances { owner: owner, spender: spender })
)

(define-read-only (get-allowance-amount (owner principal) (spender principal))
  (match (map-get? allowances { owner: owner, spender: spender })
    allowance-data (ok (get amount allowance-data))
    (ok u0)
  )
)

(define-read-only (check-allowance (owner principal) (spender principal) (amount uint))
  (match (map-get? allowances { owner: owner, spender: spender })
    allowance-data (ok {
      has-allowance: (>= (get amount allowance-data) amount),
      current-allowance: (get amount allowance-data),
      required-amount: amount,
      shortfall: (if (>= (get amount allowance-data) amount)
        u0
        (- amount (get amount allowance-data))
      )
    })
    (ok {
      has-allowance: false,
      current-allowance: u0,
      required-amount: amount,
      shortfall: amount
    })
  )
)

(define-read-only (get-all-user-allowances-summary (user principal))
  (ok "Query specific owner-spender pairs for detailed allowance information")
)

(define-read-only (simulate-transaction (kind (string-ascii 20)) (sender principal) (recipient principal) (amount uint))
  (let
    (
      (active (var-get contract-active))
      (sender-data (map-get? users { user: sender }))
      (recipient-data (map-get? users { user: recipient }))
      (sender-exists (is-some sender-data))
      (recipient-exists (is-some recipient-data))
      (sender-balance (if sender-exists (get balance (unwrap-panic sender-data)) u0))
      (recipient-balance (if recipient-exists (get balance (unwrap-panic recipient-data)) u0))
      (valid-amount (> amount u0))
      (can-withdraw (and sender-exists (>= sender-balance amount)))
      (can-transfer (and sender-exists recipient-exists (>= sender-balance amount)))
      (ok-deposit (and active sender-exists valid-amount))
      (ok-withdraw (and active valid-amount can-withdraw))
      (ok-transfer (and active valid-amount can-transfer))
    )
    (if (is-eq kind "deposit")
      (ok {
        action: kind,
        ok: ok-deposit,
        sender: sender,
        recipient: recipient,
        sender-current: sender-balance,
        recipient-current: recipient-balance,
        sender-after: (+ sender-balance amount),
        recipient-after: recipient-balance,
        reason: (if ok-deposit "none" "failed")
      })
      (if (is-eq kind "withdraw")
        (ok {
          action: kind,
          ok: ok-withdraw,
          sender: sender,
          recipient: recipient,
          sender-current: sender-balance,
          recipient-current: recipient-balance,
          sender-after: (if ok-withdraw (- sender-balance amount) sender-balance),
          recipient-after: recipient-balance,
          reason: (if ok-withdraw "none" "failed")
        })
        (if (is-eq kind "transfer")
          (ok {
            action: kind,
            ok: ok-transfer,
            sender: sender,
            recipient: recipient,
            sender-current: sender-balance,
            recipient-current: recipient-balance,
            sender-after: (if ok-transfer (- sender-balance amount) sender-balance),
            recipient-after: (if ok-transfer (+ recipient-balance amount) recipient-balance),
            reason: (if ok-transfer "none" "failed")
          })
          (ok {
            action: kind,
            ok: false,
            sender: sender,
            recipient: recipient,
            sender-current: sender-balance,
            recipient-current: recipient-balance,
            sender-after: sender-balance,
            recipient-after: recipient-balance,
            reason: "invalid-kind"
          })
        )
      )
    )
  )
)
