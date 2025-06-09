(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_USER_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_STATUS (err u105))

(define-data-var contract-name (string-ascii 50) "CLI-Demo-Contract")
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)
(define-data-var deployment-block uint stacks-block-height)

(define-map users 
  { user: principal }
  { 
    balance: uint,
    status: (string-ascii 20),
    joined-at: uint,
    last-activity: uint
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

(define-public (initialize-contract (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-name name)
    (map-set contract-stats { stat-type: "total-deposits" } { value: u0 })
    (map-set contract-stats { stat-type: "total-withdrawals" } { value: u0 })
    (map-set contract-stats { stat-type: "total-transactions" } { value: u0 })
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
        last-activity: stacks-block-height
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
        last-activity: stacks-block-height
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
        last-activity: stacks-block-height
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
