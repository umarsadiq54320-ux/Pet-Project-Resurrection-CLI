;; readme-time-traveler
;; A smart contract for tracking README updates and badge modifications
;; Updates badges while ignoring the code - documentation management on-chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-version-locked (err u205))

;; Data Variables
(define-data-var total-updates uint u0)
(define-data-var total-repos uint u0)
(define-data-var updates-enabled bool true)
(define-data-var max-badges-per-repo uint u50)

;; Data Maps
(define-map readme-versions
  { repo-id: uint, version: uint }
  {
    repo-name: (string-ascii 128),
    owner: principal,
    timestamp: uint,
    version-number: uint,
    description: (string-ascii 256),
    badge-count: uint,
    is-locked: bool,
    update-type: (string-ascii 32)
  }
)

(define-map repo-registry
  { repo-name: (string-ascii 128) }
  {
    repo-id: uint,
    creator: principal,
    created-at: uint,
    current-version: uint,
    total-versions: uint,
    is-active: bool
  }
)

(define-map badge-updates
  { repo-id: uint, badge-id: uint }
  {
    badge-type: (string-ascii 32),
    badge-url: (string-ascii 256),
    added-at: uint,
    added-by: principal,
    is-active: bool,
    display-order: uint
  }
)

(define-map user-repos
  { user: principal, index: uint }
  { repo-id: uint }
)

(define-map user-repo-count
  { user: principal }
  { count: uint }
)

(define-map version-contributors
  { repo-id: uint, contributor: principal }
  { contribution-count: uint }
)

;; Private Functions
(define-private (is-valid-repo-name (name (string-ascii 128)))
  (and
    (> (len name) u0)
    (<= (len name) u128)
  )
)

(define-private (is-valid-url (url (string-ascii 256)))
  (and
    (> (len url) u0)
    (<= (len url) u256)
  )
)

(define-private (increment-user-repo-count (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-repo-count { user: user }))))
    )
    (map-set user-repo-count
      { user: user }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

(define-private (increment-contributor-count (repo-id uint) (contributor principal))
  (let
    (
      (current-count (default-to u0 
        (get contribution-count (map-get? version-contributors { repo-id: repo-id, contributor: contributor }))))
    )
    (map-set version-contributors
      { repo-id: repo-id, contributor: contributor }
      { contribution-count: (+ current-count u1) }
    )
    (ok true)
  )
)

;; Public Functions

;; Register a new repository for tracking
(define-public (register-repo (repo-name (string-ascii 128)) (description (string-ascii 256)))
  (let
    (
      (repo-id (var-get total-repos))
      (user-index (unwrap! (increment-user-repo-count tx-sender) err-unauthorized))
    )
    (asserts! (var-get updates-enabled) (err u206))
    (asserts! (is-valid-repo-name repo-name) err-invalid-input)
    (asserts! (is-none (map-get? repo-registry { repo-name: repo-name })) err-already-exists)
    
    ;; Register repository
    (map-set repo-registry
      { repo-name: repo-name }
      {
        repo-id: repo-id,
        creator: tx-sender,
        created-at: stacks-block-height,
        current-version: u0,
        total-versions: u1,
        is-active: true
      }
    )
    
    ;; Create initial version
    (map-set readme-versions
      { repo-id: repo-id, version: u0 }
      {
        repo-name: repo-name,
        owner: tx-sender,
        timestamp: stacks-block-height,
        version-number: u0,
        description: description,
        badge-count: u0,
        is-locked: false,
        update-type: "initial"
      }
    )
    
    ;; Track user repos
    (map-set user-repos
      { user: tx-sender, index: user-index }
      { repo-id: repo-id }
    )
    
    ;; Update counters
    (var-set total-repos (+ repo-id u1))
    (var-set total-updates (+ (var-get total-updates) u1))
    
    (ok repo-id)
  )
)

;; Create a new README version
(define-public (create-version 
  (repo-name (string-ascii 128))
  (description (string-ascii 256))
  (update-type (string-ascii 32))
)
  (let
    (
      (repo-data (unwrap! (map-get? repo-registry { repo-name: repo-name }) err-not-found))
      (repo-id (get repo-id repo-data))
      (new-version (get total-versions repo-data))
      (prev-version-data (unwrap! 
        (map-get? readme-versions { repo-id: repo-id, version: (get current-version repo-data) })
        err-not-found))
    )
    (asserts! (get is-active repo-data) (err u207))
    (asserts! (not (get is-locked prev-version-data)) err-version-locked)
    (asserts! (> (len description) u0) err-invalid-input)
    
    ;; Create new version
    (map-set readme-versions
      { repo-id: repo-id, version: new-version }
      {
        repo-name: repo-name,
        owner: tx-sender,
        timestamp: stacks-block-height,
        version-number: new-version,
        description: description,
        badge-count: u0,
        is-locked: false,
        update-type: update-type
      }
    )
    
    ;; Update repo registry
    (map-set repo-registry
      { repo-name: repo-name }
      (merge repo-data {
        current-version: new-version,
        total-versions: (+ new-version u1)
      })
    )
    
    ;; Track contributor
    (unwrap! (increment-contributor-count repo-id tx-sender) err-unauthorized)
    
    ;; Update counter
    (var-set total-updates (+ (var-get total-updates) u1))
    
    (ok new-version)
  )
)

;; Add a badge to current version
(define-public (add-badge
  (repo-name (string-ascii 128))
  (badge-type (string-ascii 32))
  (badge-url (string-ascii 256))
)
  (let
    (
      (repo-data (unwrap! (map-get? repo-registry { repo-name: repo-name }) err-not-found))
      (repo-id (get repo-id repo-data))
      (current-version (get current-version repo-data))
      (version-data (unwrap! 
        (map-get? readme-versions { repo-id: repo-id, version: current-version })
        err-not-found))
      (badge-id (get badge-count version-data))
    )
    (asserts! (get is-active repo-data) (err u207))
    (asserts! (not (get is-locked version-data)) err-version-locked)
    (asserts! (is-valid-url badge-url) err-invalid-input)
    (asserts! (< badge-id (var-get max-badges-per-repo)) (err u208))
    
    ;; Add badge
    (map-set badge-updates
      { repo-id: repo-id, badge-id: badge-id }
      {
        badge-type: badge-type,
        badge-url: badge-url,
        added-at: stacks-block-height,
        added-by: tx-sender,
        is-active: true,
        display-order: badge-id
      }
    )
    
    ;; Update version badge count
    (map-set readme-versions
      { repo-id: repo-id, version: current-version }
      (merge version-data {
        badge-count: (+ badge-id u1)
      })
    )
    
    (ok badge-id)
  )
)

;; Lock a version (prevent further changes)
(define-public (lock-version (repo-name (string-ascii 128)) (version uint))
  (let
    (
      (repo-data (unwrap! (map-get? repo-registry { repo-name: repo-name }) err-not-found))
      (repo-id (get repo-id repo-data))
      (version-data (unwrap! 
        (map-get? readme-versions { repo-id: repo-id, version: version })
        err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator repo-data)) err-unauthorized)
    
    (map-set readme-versions
      { repo-id: repo-id, version: version }
      (merge version-data { is-locked: true })
    )
    
    (ok true)
  )
)

;; Deactivate a repository
(define-public (deactivate-repo (repo-name (string-ascii 128)))
  (let
    (
      (repo-data (unwrap! (map-get? repo-registry { repo-name: repo-name }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator repo-data)) err-unauthorized)
    
    (map-set repo-registry
      { repo-name: repo-name }
      (merge repo-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Toggle updates feature (owner only)
(define-public (toggle-updates (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set updates-enabled enabled)
    (ok enabled)
  )
)

;; Read-only Functions

(define-read-only (get-repo-info (repo-name (string-ascii 128)))
  (map-get? repo-registry { repo-name: repo-name })
)

(define-read-only (get-version-info (repo-name (string-ascii 128)) (version uint))
  (match (map-get? repo-registry { repo-name: repo-name })
    repo-data (map-get? readme-versions { repo-id: (get repo-id repo-data), version: version })
    none
  )
)

(define-read-only (get-latest-version (repo-name (string-ascii 128)))
  (match (map-get? repo-registry { repo-name: repo-name })
    repo-data (map-get? readme-versions 
      { repo-id: (get repo-id repo-data), version: (get current-version repo-data) })
    none
  )
)

(define-read-only (get-badge-info (repo-name (string-ascii 128)) (badge-id uint))
  (match (map-get? repo-registry { repo-name: repo-name })
    repo-data (map-get? badge-updates { repo-id: (get repo-id repo-data), badge-id: badge-id })
    none
  )
)

(define-read-only (get-update-count)
  (ok (var-get total-updates))
)

(define-read-only (get-total-repos)
  (ok (var-get total-repos))
)

(define-read-only (get-user-repo-count (user principal))
  (ok (default-to u0 (get count (map-get? user-repo-count { user: user }))))
)

(define-read-only (get-user-repo-at-index (user principal) (index uint))
  (map-get? user-repos { user: user, index: index })
)

(define-read-only (get-contributor-count (repo-name (string-ascii 128)) (contributor principal))
  (match (map-get? repo-registry { repo-name: repo-name })
    repo-data (ok (default-to u0 
      (get contribution-count 
        (map-get? version-contributors { repo-id: (get repo-id repo-data), contributor: contributor }))))
    err-not-found
  )
)

(define-read-only (is-updates-enabled)
  (ok (var-get updates-enabled))
)

;; title: readme-time-traveler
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

