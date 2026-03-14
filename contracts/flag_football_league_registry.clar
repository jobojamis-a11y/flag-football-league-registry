;; title: flag_football_league_registry
;; version: 1.0.0
;; summary: Smart contract for Flag Football League Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var league-counter uint u0)
(define-data-var team-counter uint u0)

(define-map leagues
  { league-id: uint }
  { name: (string-ascii 50), commissioner: principal, created-at: uint, max-teams: uint, active: bool }
)

(define-map league-teams
  { league-id: uint, team-id: uint }
  { team-name: (string-ascii 50), owner: principal, players-count: uint, wins: uint, losses: uint }
)

(define-map team-rosters
  { league-id: uint, team-id: uint, player-index: uint }
  { player-address: principal, jersey-number: uint }
)

(define-map league-standings
  { league-id: uint }
  { total-teams: uint, games-played: uint, season-active: bool }
)

(define-read-only (get-league (league-id uint))
  (map-get? leagues { league-id: league-id })
)

(define-read-only (get-team (league-id uint) (team-id uint))
  (map-get? league-teams { league-id: league-id, team-id: team-id })
)

(define-read-only (get-league-standings (league-id uint))
  (map-get? league-standings { league-id: league-id })
)

(define-public (create-league (name (string-ascii 50)) (max-teams uint))
  (let ((new-league-id (+ (var-get league-counter) u1)))
    (if (> max-teams u0)
      (begin
        (map-set leagues
          { league-id: new-league-id }
          { name: name, commissioner: tx-sender, created-at: burn-block-height, max-teams: max-teams, active: true }
        )
        (map-set league-standings
          { league-id: new-league-id }
          { total-teams: u0, games-played: u0, season-active: true }
        )
        (var-set league-counter new-league-id)
        (ok new-league-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (register-team (league-id uint) (team-name (string-ascii 50)))
  (let ((league (map-get? leagues { league-id: league-id }))
        (new-team-id (+ (var-get team-counter) u1))
        (standings (map-get? league-standings { league-id: league-id })))
    (if (and (is-some league) (is-some standings))
      (if (< (unwrap-panic (get total-teams standings)) (unwrap-panic (get max-teams league)))
        (begin
          (map-set league-teams
            { league-id: league-id, team-id: new-team-id }
            { team-name: team-name, owner: tx-sender, players-count: u0, wins: u0, losses: u0 }
          )
          (map-set league-standings
            { league-id: league-id }
            { total-teams: (+ (unwrap-panic (get total-teams standings)) u1), games-played: (unwrap-panic (get games-played standings)), season-active: true }
          )
          (var-set team-counter new-team-id)
          (ok new-team-id)
        )
        (err ERR-INVALID-INPUT)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (add-player-to-roster (league-id uint) (team-id uint) (player-address principal) (jersey-number uint))
  (let ((team (map-get? league-teams { league-id: league-id, team-id: team-id })))
    (if (is-some team)
      (if (is-eq (unwrap-panic (get owner team)) tx-sender)
        (begin
          (map-set team-rosters
            { league-id: league-id, team-id: team-id, player-index: (unwrap-panic (get players-count team)) }
            { player-address: player-address, jersey-number: jersey-number }
          )
          (map-set league-teams
            { league-id: league-id, team-id: team-id }
            { team-name: (unwrap-panic (get team-name team)), owner: (unwrap-panic (get owner team)), players-count: (+ (unwrap-panic (get players-count team)) u1), wins: (unwrap-panic (get wins team)), losses: (unwrap-panic (get losses team)) }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (record-game-result (league-id uint) (winning-team-id uint) (losing-team-id uint))
  (let ((league (map-get? leagues { league-id: league-id })))
    (if (is-eq (unwrap-panic (get commissioner league)) tx-sender)
      (let ((winner (map-get? league-teams { league-id: league-id, team-id: winning-team-id }))
            (loser (map-get? league-teams { league-id: league-id, team-id: losing-team-id })))
        (if (and (is-some winner) (is-some loser))
          (begin
            (map-set league-teams
              { league-id: league-id, team-id: winning-team-id }
              { team-name: (unwrap-panic (get team-name winner)), owner: (unwrap-panic (get owner winner)), players-count: (unwrap-panic (get players-count winner)), wins: (+ (unwrap-panic (get wins winner)) u1), losses: (unwrap-panic (get losses winner)) }
            )
            (map-set league-teams
              { league-id: league-id, team-id: losing-team-id }
              { team-name: (unwrap-panic (get team-name loser)), owner: (unwrap-panic (get owner loser)), players-count: (unwrap-panic (get players-count loser)), wins: (unwrap-panic (get wins loser)), losses: (+ (unwrap-panic (get losses loser)) u1) }
            )
            (ok true)
          )
          (err ERR-NOT-FOUND)
        )
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)
