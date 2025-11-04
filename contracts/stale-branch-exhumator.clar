;; stale-branch-exhumator
;; A smart contract for resurrecting and managing stale branches from old repositories
;; Tracks branch resurrection events, rebase operations, and maintains branch status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-branch-not-found (err u101))
(define-constant err-branch-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-branch-inactive (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var total-exhumations uint u0)
(define-data-var total-branches uint u0)
(define-data-var resurrection-enabled bool true)

;; Data Maps
(define-map branches
  { branch-id: uint }
  {
    branch-name: (string-ascii 64),
    repo-name: (string-ascii 128),
    owner: principal,
    resurrection-timestamp: uint,
    rebase-target: (string-ascii 40),
    original-commit: (string-ascii 40),
    status: (string-ascii 20),
    exhumation-count: uint,
    last-activity: uint,
    is-active: bool
  }
)

(define-map branch-name-to-id
  { branch-name: (string-ascii 64), repo-name: (string-ascii 128) }
  { branch-id: uint }
)

(define-map rebase-history
  { branch-id: uint, rebase-index: uint }
  {
    timestamp: uint,
    from-commit: (string-ascii 40),
    to-commit: (string-ascii 40),
    success: bool,
    notes: (string-ascii 256)
  }
)

(define-map user-branches
  { user: principal, index: uint }
  { branch-id: uint }
)

(define-map user-branch-count
  { user: principal }
  { count: uint }
)

;; Private Functions
(define-private (is-valid-commit-hash (hash (string-ascii 40)))
  (and 
    (>= (len hash) u7)
    (<= (len hash) u40)
  )
)

(define-private (is-valid-branch-name (name (string-ascii 64)))
  (and
    (> (len name) u0)
    (<= (len name) u64)
  )
)

(define-private (increment-user-branch-count (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-branch-count { user: user }))))
    )
    (map-set user-branch-count
      { user: user }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

;; Public Functions

;; Exhume a branch - resurrect an old stale branch
(define-public (exhume-branch 
  (branch-name (string-ascii 64))
  (repo-name (string-ascii 128))
  (original-commit (string-ascii 40))
  (rebase-target (string-ascii 40))
)
  (let
    (
      (branch-id (var-get total-branches))
      (user-index (unwrap! (increment-user-branch-count tx-sender) err-unauthorized))
    )
    ;; Validation
    (asserts! (var-get resurrection-enabled) (err u106))
    (asserts! (is-valid-branch-name branch-name) err-invalid-input)
    (asserts! (is-valid-commit-hash original-commit) err-invalid-input)
    (asserts! (is-valid-commit-hash rebase-target) err-invalid-input)
    (asserts! (is-none (map-get? branch-name-to-id { branch-name: branch-name, repo-name: repo-name })) 
              err-branch-already-exists)
    
    ;; Store branch data
    (map-set branches
      { branch-id: branch-id }
      {
        branch-name: branch-name,
        repo-name: repo-name,
        owner: tx-sender,
        resurrection-timestamp: stacks-block-height,
        rebase-target: rebase-target,
        original-commit: original-commit,
        status: "active",
        exhumation-count: u1,
        last-activity: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Map branch name to ID
    (map-set branch-name-to-id
      { branch-name: branch-name, repo-name: repo-name }
      { branch-id: branch-id }
    )
    
    ;; Track user's branches
    (map-set user-branches
      { user: tx-sender, index: user-index }
      { branch-id: branch-id }
    )
    
    ;; Update counters
    (var-set total-branches (+ branch-id u1))
    (var-set total-exhumations (+ (var-get total-exhumations) u1))
    
    (ok branch-id)
  )
)

;; Update rebase status for a branch
(define-public (update-rebase-status
  (branch-id uint)
  (new-target (string-ascii 40))
  (success bool)
  (notes (string-ascii 256))
)
  (let
    (
      (branch-data (unwrap! (map-get? branches { branch-id: branch-id }) err-branch-not-found))
      (rebase-index (get exhumation-count branch-data))
    )
    ;; Only branch owner can update
    (asserts! (is-eq tx-sender (get owner branch-data)) err-unauthorized)
    (asserts! (get is-active branch-data) err-branch-inactive)
    (asserts! (is-valid-commit-hash new-target) err-invalid-input)
    
    ;; Record rebase history
    (map-set rebase-history
      { branch-id: branch-id, rebase-index: rebase-index }
      {
        timestamp: stacks-block-height,
        from-commit: (get rebase-target branch-data),
        to-commit: new-target,
        success: success,
        notes: notes
      }
    )
    
    ;; Update branch with new rebase target
    (map-set branches
      { branch-id: branch-id }
      (merge branch-data {
        rebase-target: new-target,
        exhumation-count: (+ rebase-index u1),
        last-activity: stacks-block-height,
        status: (if success "active" "failed")
      })
    )
    
    (ok true)
  )
)

;; Retire a branch - mark as inactive
(define-public (retire-branch (branch-id uint))
  (let
    (
      (branch-data (unwrap! (map-get? branches { branch-id: branch-id }) err-branch-not-found))
    )
    (asserts! (is-eq tx-sender (get owner branch-data)) err-unauthorized)
    (asserts! (get is-active branch-data) err-branch-inactive)
    
    (map-set branches
      { branch-id: branch-id }
      (merge branch-data {
        is-active: false,
        status: "retired",
        last-activity: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Reactivate a retired branch
(define-public (reactivate-branch (branch-id uint))
  (let
    (
      (branch-data (unwrap! (map-get? branches { branch-id: branch-id }) err-branch-not-found))
    )
    (asserts! (is-eq tx-sender (get owner branch-data)) err-unauthorized)
    (asserts! (not (get is-active branch-data)) (err u107))
    
    (map-set branches
      { branch-id: branch-id }
      (merge branch-data {
        is-active: true,
        status: "active",
        last-activity: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Toggle resurrection feature (owner only)
(define-public (toggle-resurrection (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set resurrection-enabled enabled)
    (ok enabled)
  )
)

;; Read-only Functions

(define-read-only (get-branch-info (branch-id uint))
  (map-get? branches { branch-id: branch-id })
)

(define-read-only (get-branch-by-name (branch-name (string-ascii 64)) (repo-name (string-ascii 128)))
  (match (map-get? branch-name-to-id { branch-name: branch-name, repo-name: repo-name })
    branch-record (map-get? branches { branch-id: (get branch-id branch-record) })
    none
  )
)

(define-read-only (get-rebase-history (branch-id uint) (rebase-index uint))
  (map-get? rebase-history { branch-id: branch-id, rebase-index: rebase-index })
)

(define-read-only (get-exhumation-count)
  (ok (var-get total-exhumations))
)

(define-read-only (get-total-branches)
  (ok (var-get total-branches))
)

(define-read-only (is-branch-active (branch-id uint))
  (match (map-get? branches { branch-id: branch-id })
    branch-data (ok (get is-active branch-data))
    err-branch-not-found
  )
)

(define-read-only (get-user-branch-count (user principal))
  (ok (default-to u0 (get count (map-get? user-branch-count { user: user }))))
)

(define-read-only (get-user-branch-at-index (user principal) (index uint))
  (map-get? user-branches { user: user, index: index })
)

(define-read-only (is-resurrection-enabled)
  (ok (var-get resurrection-enabled))
)

;; title: stale-branch-exhumator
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

