(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-claimed (err u102))
(define-constant err-hunt-not-active (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-solved (err u105))
(define-constant err-wrong-answer (err u106))

(define-constant err-invalid-sponsor-amount (err u110))
(define-constant err-max-sponsors-reached (err u111))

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


(define-map player-leaderboard
  principal
  {
    total-hunts-solved: uint,
    total-hunts-attempted: uint,
    fastest-solve-time: uint,
    total-prize-earned: uint,
    average-solve-time: uint,
    last-activity-block: uint
  }
)

(define-map leaderboard-rankings
  uint
  {
    rank: uint,
    player: principal,
    score: uint
  }
)

(define-data-var leaderboard-size uint u0)

(define-public (update-player-leaderboard (hunt-id uint) (solve-time uint) (prize-amount uint))
  (let
    (
      (current-stats (default-to {
        total-hunts-solved: u0,
        total-hunts-attempted: u0,
        fastest-solve-time: u999999,
        total-prize-earned: u0,
        average-solve-time: u0,
        last-activity-block: u0
      } (map-get? player-leaderboard tx-sender)))
      (new-solved (+ (get total-hunts-solved current-stats) u1))
      (new-attempted (+ (get total-hunts-attempted current-stats) u1))
      (new-fastest (if (< solve-time (get fastest-solve-time current-stats))
                       solve-time
                       (get fastest-solve-time current-stats)))
      (new-total-earned (+ (get total-prize-earned current-stats) prize-amount))
      (new-avg-time (/ (+ (* (get average-solve-time current-stats) (get total-hunts-solved current-stats)) solve-time) new-solved))
    )
    (let
      (
        (updated-stats (map-set player-leaderboard tx-sender {
          total-hunts-solved: new-solved,
          total-hunts-attempted: new-attempted,
          fastest-solve-time: new-fastest,
          total-prize-earned: new-total-earned,
          average-solve-time: new-avg-time,
          last-activity-block: stacks-block-height
        }))
        (ranking-updated (map-set leaderboard-rankings (var-get leaderboard-size) {
          rank: (+ (var-get leaderboard-size) u1),
          player: tx-sender,
          score: (calculate-player-score tx-sender)
        }))
        (size-updated (var-set leaderboard-size (+ (var-get leaderboard-size) u1)))
      )
      (ok true)
    )
  )
)


(define-private (calculate-player-score (player principal))
  (match (map-get? player-leaderboard player)
    stats (+ (* (get total-hunts-solved stats) u100)
             (/ u1000000 (get fastest-solve-time stats))
             (/ (get total-prize-earned stats) u1000))
    u0
  )
)

(define-read-only (get-player-profile (player principal))
  (map-get? player-leaderboard player)
)

(define-read-only (get-top-players (limit uint))
  (map get-player-from-ranking (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9))
)

(define-private (get-player-from-ranking (rank uint))
  (map-get? leaderboard-rankings rank)
)


(define-map hunt-hints
  uint
  {
    hint-1: (string-ascii 128),
    hint-1-unlock-block: uint,
    hint-1-cost: uint,
    hint-2: (string-ascii 128),
    hint-2-unlock-block: uint,
    hint-2-cost: uint,
    hint-3: (string-ascii 128),
    hint-3-unlock-block: uint,
    hint-3-cost: uint
  }
)

(define-map player-hint-usage
  { hunt-id: uint, player: principal }
  { hints-used: (list 3 uint), total-cost: uint }
)

(define-constant err-hint-not-unlocked (err u107))
(define-constant err-invalid-hint (err u108))
(define-constant err-hint-already-used (err u109))

(define-public (set-hunt-hints 
    (hunt-id uint)
    (hint-1 (string-ascii 128)) (hint-1-unlock uint) (hint-1-cost uint)
    (hint-2 (string-ascii 128)) (hint-2-unlock uint) (hint-2-cost uint)
    (hint-3 (string-ascii 128)) (hint-3-unlock uint) (hint-3-cost uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator hunt)) err-owner-only)
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    (map-set hunt-hints hunt-id {
      hint-1: hint-1,
      hint-1-unlock-block: (+ (get start-block hunt) hint-1-unlock),
      hint-1-cost: hint-1-cost,
      hint-2: hint-2,
      hint-2-unlock-block: (+ (get start-block hunt) hint-2-unlock),
      hint-2-cost: hint-2-cost,
      hint-3: hint-3,
      hint-3-unlock-block: (+ (get start-block hunt) hint-3-unlock),
      hint-3-cost: hint-3-cost
    })
    (ok true)
  )
)

(define-public (reveal-hint (hunt-id uint) (hint-number uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
      (hints (unwrap! (map-get? hunt-hints hunt-id) err-not-found))
      (usage (default-to { hints-used: (list), total-cost: u0 }
                         (map-get? player-hint-usage { hunt-id: hunt-id, player: tx-sender })))
    )
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    (asserts! (and (>= hint-number u1) (<= hint-number u3)) err-invalid-hint)
    (asserts! (is-none (index-of? (get hints-used usage) hint-number)) err-hint-already-used)
    (if (is-eq hint-number u1)
      (asserts! (>= stacks-block-height (get hint-1-unlock-block hints)) err-hint-not-unlocked)
      (if (is-eq hint-number u2)
        (asserts! (>= stacks-block-height (get hint-2-unlock-block hints)) err-hint-not-unlocked)
        (asserts! (>= stacks-block-height (get hint-3-unlock-block hints)) err-hint-not-unlocked)))
    (map-set player-hint-usage { hunt-id: hunt-id, player: tx-sender }
      (merge usage {
        hints-used: (unwrap-panic (as-max-len? (append (get hints-used usage) hint-number) u3)),
        total-cost: (+ (get total-cost usage) (get-hint-cost hints hint-number))
      }))
    (ok (get-hint-text hints hint-number))
  )
)

(define-read-only (get-available-hints (hunt-id uint))
  (match (map-get? hunt-hints hunt-id)
    hints (ok {
      hint-1-available: (>= stacks-block-height (get hint-1-unlock-block hints)),
      hint-2-available: (>= stacks-block-height (get hint-2-unlock-block hints)),
      hint-3-available: (>= stacks-block-height (get hint-3-unlock-block hints))
    })
    err-not-found
  )
)

(define-private (get-hint-cost (hints {hint-1: (string-ascii 128), hint-1-unlock-block: uint, hint-1-cost: uint, hint-2: (string-ascii 128), hint-2-unlock-block: uint, hint-2-cost: uint, hint-3: (string-ascii 128), hint-3-unlock-block: uint, hint-3-cost: uint}) (hint-num uint))
  (if (is-eq hint-num u1)
    (get hint-1-cost hints)
    (if (is-eq hint-num u2)
      (get hint-2-cost hints)
      (get hint-3-cost hints)))
)

(define-private (get-hint-text (hints {hint-1: (string-ascii 128), hint-1-unlock-block: uint, hint-1-cost: uint, hint-2: (string-ascii 128), hint-2-unlock-block: uint, hint-2-cost: uint, hint-3: (string-ascii 128), hint-3-unlock-block: uint, hint-3-cost: uint}) (hint-num uint))
  (if (is-eq hint-num u1)
    (get hint-1 hints)
    (if (is-eq hint-num u2)
      (get hint-2 hints)
      (get hint-3 hints)))
)

(define-map hunt-sponsors
  { hunt-id: uint, sponsor: principal }
  { amount-contributed: uint, contribution-count: uint, first-contribution-block: uint }
)

(define-map hunt-community-pool
  uint
  { 
    total-community-contribution: uint,
    sponsor-count: uint,
    sponsors: (list 100 principal),
    largest-contribution: uint,
    largest-contributor: (optional principal)
  }
)

(define-public (sponsor-hunt (hunt-id uint) (amount uint))
  (let
    (
      (hunt (unwrap! (map-get? treasure-hunts hunt-id) err-not-found))
      (community-pool (default-to { 
        total-community-contribution: u0, 
        sponsor-count: u0, 
        sponsors: (list), 
        largest-contribution: u0,
        largest-contributor: none 
      } (map-get? hunt-community-pool hunt-id)))
      (sponsor-record (default-to { 
        amount-contributed: u0, 
        contribution-count: u0, 
        first-contribution-block: stacks-block-height 
      } (map-get? hunt-sponsors { hunt-id: hunt-id, sponsor: tx-sender })))
      (is-new-sponsor (is-eq (get contribution-count sponsor-record) u0))
      (new-total-contribution (+ (get total-community-contribution community-pool) amount))
      (new-sponsor-count (if is-new-sponsor (+ (get sponsor-count community-pool) u1) (get sponsor-count community-pool)))
      (updated-sponsors (if is-new-sponsor 
                           (unwrap! (as-max-len? (append (get sponsors community-pool) tx-sender) u100) err-max-sponsors-reached)
                           (get sponsors community-pool)))
      (is-largest (> amount (get largest-contribution community-pool)))
    )
    (asserts! (get is-active hunt) err-hunt-not-active)
    (asserts! (not (get solved hunt)) err-already-solved)
    (asserts! (> amount u0) err-invalid-sponsor-amount)
    (asserts! (<= stacks-block-height (get end-block hunt)) err-hunt-not-active)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set hunt-sponsors { hunt-id: hunt-id, sponsor: tx-sender } {
      amount-contributed: (+ (get amount-contributed sponsor-record) amount),
      contribution-count: (+ (get contribution-count sponsor-record) u1),
      first-contribution-block: (get first-contribution-block sponsor-record)
    })
    (map-set hunt-community-pool hunt-id {
      total-community-contribution: new-total-contribution,
      sponsor-count: new-sponsor-count,
      sponsors: updated-sponsors,
      largest-contribution: (if is-largest amount (get largest-contribution community-pool)),
      largest-contributor: (if is-largest (some tx-sender) (get largest-contributor community-pool))
    })
    (map-set treasure-hunts hunt-id (merge hunt {
      prize-amount: (+ (get prize-amount hunt) amount)
    }))
    (ok true)
  )
)

(define-read-only (get-community-pool (hunt-id uint))
  (map-get? hunt-community-pool hunt-id)
)

(define-read-only (get-sponsor-contribution (hunt-id uint) (sponsor principal))
  (map-get? hunt-sponsors { hunt-id: hunt-id, sponsor: sponsor })
)