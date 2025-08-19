(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-claimed (err u102))
(define-constant err-hunt-not-active (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-solved (err u105))
(define-constant err-wrong-answer (err u106))

(define-data-var hunt-counter uint u0)

(define-map treasure-hunts
  uint
  {
    creator: principal,
    title: (string-ascii 64),
    clue: (string-ascii 256),
    answer-hash: (buff 32),
    prize-amount: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    solved: bool,
    solver: (optional principal)
  }
)

(define-map player-attempts
  { hunt-id: uint, player: principal }
  { attempts: uint, last-attempt-block: uint }
)

(define-map hunt-participants
  uint
  (list 50 principal)
)

(define-public (create-hunt (title (string-ascii 64)) (clue (string-ascii 256)) (answer-hash (buff 32)) (duration-blocks uint))
  (let
    (
      (hunt-id (+ (var-get hunt-counter) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (try! (stx-transfer? u1000000 tx-sender (as-contract tx-sender)))
    (map-set treasure-hunts hunt-id {
      creator: tx-sender,
      title: title,
      clue: clue,
      answer-hash: answer-hash,
      prize-amount: u1000000,
      start-block: start-block,
      end-block: end-block,
      is-active: true,
      solved: false,
      solver: none
    })
    (var-set hunt-counter hunt-id)
    (ok hunt-id)
  )
)

(define-public (solve-hunt (hunt-id uint) (answer (string-ascii 64)))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
      (answer-hash (sha256 (unwrap-panic (to-consensus-buff? answer))))
      (current-attempts (default-to { attempts: u0, last-attempt-block: u0 } 
                                   (map-get? player-attempts { hunt-id: hunt-id, player: tx-sender })))
    )
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    (asserts! (<= stacks-block-height (get end-block hunt)) err-hunt-not-active)
    (asserts! (>= stacks-block-height (get start-block hunt)) err-hunt-not-active)
    (asserts! (is-eq answer-hash (get answer-hash hunt)) err-wrong-answer)
    
    (map-set player-attempts { hunt-id: hunt-id, player: tx-sender } {
      attempts: (+ (get attempts current-attempts) u1),
      last-attempt-block: stacks-block-height
    })
    
    (map-set treasure-hunts hunt-id (merge hunt {
      solved: true,
      solver: (some tx-sender)
    }))
    
    (try! (as-contract (stx-transfer? (get prize-amount hunt) tx-sender tx-sender)))
    (ok true)
  )
)

(define-public (add-prize-to-hunt (hunt-id uint) (amount uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator hunt)) err-owner-only)
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set treasure-hunts hunt-id (merge hunt {
      prize-amount: (+ (get prize-amount hunt) amount)
    }))
    (ok true)
  )
)

(define-public (deactivate-hunt (hunt-id uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator hunt)) err-owner-only)
    (asserts! (get is-active hunt) err-hunt-not-active)
    
    (map-set treasure-hunts hunt-id (merge hunt { is-active: false }))
    
    (if (not (get solved hunt))
      (begin
        (try! (as-contract (stx-transfer? (get prize-amount hunt) (get creator hunt) tx-sender)))
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (extend-hunt (hunt-id uint) (additional-blocks uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator hunt)) err-owner-only)
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    
    (map-set treasure-hunts hunt-id (merge hunt {
      end-block: (+ (get end-block hunt) additional-blocks)
    }))
    (ok true)
  )
)

(define-read-only (get-hunt-info (hunt-id uint))
  (map-get? treasure-hunts hunt-id)
)

(define-read-only (get-active-hunts)
  (let
    (
      (total-hunts (var-get hunt-counter))
    )
    (filter is-hunt-active (map create-hunt-list (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10)))
  )
)

(define-read-only (get-player-stats (hunt-id uint) (player principal))
  (map-get? player-attempts { hunt-id: hunt-id, player: player })
)

(define-read-only (get-total-hunts)
  (var-get hunt-counter)
)

(define-read-only (hash-answer (answer (string-ascii 64)))
  (sha256 (unwrap-panic (to-consensus-buff? answer)))
)

(define-private (is-hunt-active (hunt-id uint))
  (match (map-get? treasure-hunts hunt-id)
    hunt (and (get is-active hunt) 
              (not (get solved hunt))
              (<= stacks-block-height (get end-block hunt))
              (>= stacks-block-height (get start-block hunt)))
    false
  )
)

(define-private (create-hunt-list (index uint))
  index
)
